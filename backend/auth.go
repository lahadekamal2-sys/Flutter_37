package main

import (
	"crypto/rand"
	"crypto/subtle"
	"database/sql"
	"encoding/base64"
	"errors"
	"net"
	"net/http"
	"strconv"
	"strings"
	"sync"
	"time"

	"golang.org/x/crypto/bcrypt"
)

const adminSessionLifetime = 8 * time.Hour

var dummyPasswordHash = func() []byte {
	hash, err := bcrypt.GenerateFromPassword([]byte("not-a-real-password"), bcrypt.DefaultCost)
	if err != nil {
		panic("initialize password verifier")
	}
	return hash
}()

type adminSession struct {
	username  string
	expiresAt time.Time
}

type loginLimiter struct {
	mu       sync.Mutex
	attempts map[string][]time.Time
	now      func() time.Time
}

func newLoginLimiter() *loginLimiter {
	return &loginLimiter{attempts: make(map[string][]time.Time), now: time.Now}
}

func (l *loginLimiter) allow(ip string) (bool, time.Duration) {
	l.mu.Lock()
	defer l.mu.Unlock()
	now := l.now()
	cutoff := now.Add(-time.Minute)
	for address, attempts := range l.attempts {
		kept := attempts[:0]
		for _, attempt := range attempts {
			if attempt.After(cutoff) {
				kept = append(kept, attempt)
			}
		}
		if len(kept) == 0 {
			delete(l.attempts, address)
		} else {
			l.attempts[address] = kept
		}
	}

	attempts := l.attempts[ip]
	if len(attempts) >= 5 {
		retryAfter := time.Until(attempts[0].Add(time.Minute))
		if retryAfter <= 0 {
			retryAfter = time.Second
		}
		return false, retryAfter
	}
	if _, exists := l.attempts[ip]; !exists && len(l.attempts) >= 4096 {
		return false, time.Minute
	}
	l.attempts[ip] = append(attempts, now)
	return true, 0
}

func (l *loginLimiter) clear(ip string) {
	l.mu.Lock()
	defer l.mu.Unlock()
	delete(l.attempts, ip)
}

func clientIP(r *http.Request) string {
	host, _, err := net.SplitHostPort(r.RemoteAddr)
	if err == nil {
		return host
	}
	return r.RemoteAddr
}

func hashPassword(password string) ([]byte, error) {
	return bcrypt.GenerateFromPassword([]byte(password), bcrypt.DefaultCost)
}

type credentials struct {
	Username string `json:"username"`
	Password string `json:"password"`
}

func (a *api) login(w http.ResponseWriter, r *http.Request) {
	ip := clientIP(r)
	if !a.allowLoginAttempt(w, ip) {
		return
	}

	var request credentials
	if err := decodeJSON(w, r, &request); err != nil {
		writeError(w, http.StatusBadRequest, "invalid_json", "Le corps JSON est invalide.", nil)
		return
	}
	hash, err := a.store.adminPasswordHash(r.Context(), request.Username)
	if err != nil && !errors.Is(err, sql.ErrNoRows) {
		a.internalError(w, "read admin account", err)
		return
	}
	validHash := dummyPasswordHash
	accountFound := err == nil
	if accountFound {
		validHash = []byte(hash)
	}
	passwordValid := len(request.Password) <= 72 &&
		bcrypt.CompareHashAndPassword(validHash, []byte(request.Password)) == nil
	if request.Username == "" || len([]rune(request.Username)) > 64 ||
		!accountFound || !passwordValid {
		writeError(w, http.StatusUnauthorized, "invalid_credentials", "Identifiants invalides.", nil)
		return
	}

	a.limiter.clear(ip)
	if err := a.store.recordAudit(r.Context(), request.Username, "admin.login"); err != nil {
		a.internalError(w, "audit admin login", err)
		return
	}
	token, expiresAt, err := a.createSession(request.Username)
	if err != nil {
		a.internalError(w, "create admin session", err)
		return
	}
	writeJSON(w, http.StatusOK, map[string]string{
		"token": token, "expiresAt": expiresAt.Format(time.RFC3339),
	})
}

func (a *api) legacySession(w http.ResponseWriter, r *http.Request) {
	if a.config.legacyAdminCode == "" {
		writeError(w, http.StatusServiceUnavailable, "legacy_auth_disabled", "L'authentification de transition est désactivée.", nil)
		return
	}
	ip := clientIP(r)
	if !a.allowLoginAttempt(w, ip) {
		return
	}
	var request struct {
		Code string `json:"code"`
	}
	if err := decodeJSON(w, r, &request); err != nil {
		writeError(w, http.StatusBadRequest, "invalid_json", "Le corps JSON est invalide.", nil)
		return
	}
	provided, expected := []byte(request.Code), []byte(a.config.legacyAdminCode)
	if len(provided) != len(expected) || subtle.ConstantTimeCompare(provided, expected) != 1 {
		writeError(w, http.StatusUnauthorized, "invalid_credentials", "Identifiants invalides.", nil)
		return
	}
	a.limiter.clear(ip)
	if err := a.store.recordAudit(r.Context(), "legacy-admin", "admin.legacy_login"); err != nil {
		a.internalError(w, "audit legacy admin login", err)
		return
	}
	token, expiresAt, err := a.createSession("legacy-admin")
	if err != nil {
		a.internalError(w, "create legacy admin session", err)
		return
	}
	writeJSON(w, http.StatusOK, map[string]string{
		"token": token, "expiresAt": expiresAt.Format(time.RFC3339),
	})
}

func (a *api) logout(w http.ResponseWriter, r *http.Request) {
	username, ok := a.revokeSession(r)
	if !ok {
		writeError(w, http.StatusUnauthorized, "unauthorized", "Authentification requise.", nil)
		return
	}
	if err := a.store.recordAudit(r.Context(), username, "admin.logout"); err != nil {
		a.internalError(w, "audit admin logout", err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

func (a *api) authenticate(r *http.Request) (string, bool) {
	parts := strings.SplitN(r.Header.Get("Authorization"), " ", 2)
	if len(parts) != 2 || !strings.EqualFold(parts[0], "Bearer") || parts[1] == "" {
		return "", false
	}
	now := time.Now()
	a.mu.RLock()
	session, ok := a.tokens[parts[1]]
	a.mu.RUnlock()
	if !ok {
		return "", false
	}
	if !session.expiresAt.After(now) {
		a.mu.Lock()
		delete(a.tokens, parts[1])
		a.mu.Unlock()
		return "", false
	}
	return session.username, true
}

func (a *api) createSession(username string) (string, time.Time, error) {
	raw := make([]byte, 32)
	if _, err := rand.Read(raw); err != nil {
		return "", time.Time{}, err
	}
	token := base64.RawURLEncoding.EncodeToString(raw)
	expiresAt := time.Now().Add(adminSessionLifetime)
	a.mu.Lock()
	defer a.mu.Unlock()
	now := time.Now()
	for value, session := range a.tokens {
		if !session.expiresAt.After(now) {
			delete(a.tokens, value)
		}
	}
	if len(a.tokens) >= 10000 {
		return "", time.Time{}, errors.New("active administrator session limit reached")
	}
	a.tokens[token] = adminSession{username: username, expiresAt: expiresAt}
	return token, expiresAt, nil
}

func (a *api) revokeSession(r *http.Request) (string, bool) {
	parts := strings.SplitN(r.Header.Get("Authorization"), " ", 2)
	if len(parts) != 2 || !strings.EqualFold(parts[0], "Bearer") || parts[1] == "" {
		return "", false
	}
	a.mu.Lock()
	defer a.mu.Unlock()
	session, ok := a.tokens[parts[1]]
	if ok {
		delete(a.tokens, parts[1])
	}
	return session.username, ok && session.expiresAt.After(time.Now())
}

func stringInt(value int) string {
	return strconv.Itoa(value)
}

func (a *api) allowLoginAttempt(w http.ResponseWriter, ip string) bool {
	allowed, retryAfter := a.limiter.allow(ip)
	if allowed {
		return true
	}
	seconds := int((retryAfter + time.Second - 1) / time.Second)
	if seconds < 1 {
		seconds = 1
	}
	w.Header().Set("Retry-After", stringInt(seconds))
	writeError(w, http.StatusTooManyRequests, "rate_limited", "Trop de tentatives. Réessayez plus tard.", nil)
	return false
}
