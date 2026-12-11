package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"io"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func testAPI(t *testing.T, cfg config) (*api, func()) {
	t.Helper()
	database, err := openStore(filepath.Join(t.TempDir(), "test.sqlite"))
	if err != nil {
		t.Fatal(err)
	}
	if err := database.ensureAdminAccount(context.Background(), "admin", "example-secure-password"); err != nil {
		t.Fatal(err)
	}
	logger := slog.New(slog.NewTextHandler(io.Discard, nil))
	return newAPI(database, cfg, logger), func() {
		if err := database.close(); err != nil {
			t.Error(err)
		}
	}
}

func serveJSON(handler http.Handler, method, path, body, token string) *httptest.ResponseRecorder {
	request := httptest.NewRequest(method, path, strings.NewReader(body))
	request.Header.Set("Content-Type", "application/json")
	if token != "" {
		request.Header.Set("Authorization", "Bearer "+token)
	}
	response := httptest.NewRecorder()
	handler.ServeHTTP(response, request)
	return response
}

func loginToken(t *testing.T, handler http.Handler) string {
	t.Helper()
	response := serveJSON(handler, http.MethodPost, "/api/v1/admin/login",
		`{"username":"admin","password":"example-secure-password"}`, "")
	if response.Code != http.StatusOK {
		t.Fatalf("login returned %d: %s", response.Code, response.Body)
	}
	var result struct {
		Token     string    `json:"token"`
		ExpiresAt time.Time `json:"expiresAt"`
	}
	if err := json.Unmarshal(response.Body.Bytes(), &result); err != nil {
		t.Fatal(err)
	}
	if result.Token == "" || !result.ExpiresAt.After(time.Now()) {
		t.Fatalf("invalid session response: %#v", result)
	}
	return result.Token
}

func TestAdminLoginPutScheduleAndLogout(t *testing.T) {
	server, closeStore := testAPI(t, config{})
	defer closeStore()
	handler := server.handler()
	token := loginToken(t, handler)

	body := `{"filiere":"Sciences","semestre":"S1","groupe":"G1","seances":[{"jour":0,"type":"CM","matiere":"IA","enseignant":"Professeur","horaire":"08:00 - 10:00","salle":"Amphi A"}]}`
	response := serveJSON(handler, http.MethodPut, "/api/v1/schedules", body, token)
	if response.Code != http.StatusOK {
		t.Fatalf("PUT returned %d: %s", response.Code, response.Body)
	}
	var saved schedule
	if err := json.Unmarshal(response.Body.Bytes(), &saved); err != nil {
		t.Fatal(err)
	}
	if saved.UpdatedAt == nil || len(saved.Sessions) != 1 {
		t.Fatalf("PUT response did not contain persisted schedule data: %#v", saved)
	}

	logout := serveJSON(handler, http.MethodPost, "/api/v1/admin/logout", `{}`, token)
	if logout.Code != http.StatusNoContent {
		t.Fatalf("logout returned %d: %s", logout.Code, logout.Body)
	}
	response = serveJSON(handler, http.MethodPut, "/api/v1/schedules", body, token)
	if response.Code != http.StatusUnauthorized {
		t.Fatalf("revoked token returned %d, want 401", response.Code)
	}

	var auditEntries int
	if err := server.store.db.QueryRow(`
		SELECT count(*) FROM admin_audit
		WHERE username = 'admin' AND action IN ('admin.login', 'admin.logout', 'schedule.updated')
	`).Scan(&auditEntries); err != nil {
		t.Fatal(err)
	}
	if auditEntries != 3 {
		t.Fatalf("got %d audit entries, want login, update and logout", auditEntries)
	}
}

func TestScheduleWritesRequireAuthenticationAndRejectInvalidData(t *testing.T) {
	server, closeStore := testAPI(t, config{})
	defer closeStore()
	handler := server.handler()
	validBody := `{"filiere":"Sciences","semestre":"S1","groupe":"G1","seances":[]}`
	if response := serveJSON(handler, http.MethodPut, "/api/v1/schedules", validBody, ""); response.Code != http.StatusUnauthorized {
		t.Fatalf("unauthenticated PUT returned %d, want 401", response.Code)
	}
	token := loginToken(t, handler)

	invalid := `{"filiere":"Sciences","semestre":"S1","groupe":"G1","seances":[{"jour":1,"type":"CM","matiere":"IA","enseignant":"Professeur","horaire":"8:00 - 10:00","salle":"Amphi A"}]}`
	if response := serveJSON(handler, http.MethodPut, "/api/v1/schedules", invalid, token); response.Code != http.StatusBadRequest {
		t.Fatalf("invalid schedule returned %d: %s", response.Code, response.Body)
	}

	conflict := `{"filiere":"Sciences","semestre":"S1","groupe":"G1","seances":[{"jour":1,"type":"CM","matiere":"IA","enseignant":"Professeur","horaire":"08:00 - 10:00","salle":"Amphi A"},{"jour":1,"type":"TD","matiere":"Maths","enseignant":"Professeur 2","horaire":"09:30 - 11:00","salle":"Salle 2"}]}`
	response := serveJSON(handler, http.MethodPut, "/api/v1/schedules", conflict, token)
	if response.Code != http.StatusConflict || !strings.Contains(response.Body.String(), "firstIndex") {
		t.Fatalf("overlapping schedule returned %d: %s", response.Code, response.Body)
	}

	unknownField := `{"filiere":"Sciences","semestre":"S1","groupe":"G1","unexpected":true,"seances":[]}`
	if response := serveJSON(handler, http.MethodPut, "/api/v1/schedules", unknownField, token); response.Code != http.StatusBadRequest {
		t.Fatalf("unknown field returned %d, want 400", response.Code)
	}
}

func TestLoginRateLimitReturnsRetryAfter(t *testing.T) {
	server, closeStore := testAPI(t, config{})
	defer closeStore()
	handler := server.handler()
	for attempt := 0; attempt < 5; attempt++ {
		response := serveJSON(handler, http.MethodPost, "/api/v1/admin/login",
			`{"username":"admin","password":"wrong"}`, "")
		if response.Code != http.StatusUnauthorized {
			t.Fatalf("failed login %d returned %d", attempt+1, response.Code)
		}
	}
	response := serveJSON(handler, http.MethodPost, "/api/v1/admin/login",
		`{"username":"admin","password":"wrong"}`, "")
	if response.Code != http.StatusTooManyRequests || response.Header().Get("Retry-After") == "" {
		t.Fatalf("sixth attempt returned %d with Retry-After %q", response.Code, response.Header().Get("Retry-After"))
	}
}

func TestLegacyAdminSessionIsConfigurableAndHashedAccountsDoNotStorePasswords(t *testing.T) {
	server, closeStore := testAPI(t, config{legacyAdminCode: "transitional-code"})
	defer closeStore()
	response := serveJSON(server.handler(), http.MethodPost, "/api/v1/admin/session",
		`{"code":"transitional-code"}`, "")
	if response.Code != http.StatusOK {
		t.Fatalf("legacy session returned %d: %s", response.Code, response.Body)
	}

	var stored string
	if err := server.store.db.QueryRow(`SELECT password_hash FROM admin_accounts WHERE username = 'admin'`).Scan(&stored); err != nil {
		t.Fatal(err)
	}
	if stored == "example-secure-password" || !strings.HasPrefix(stored, "$2") {
		t.Fatal("admin password was not stored as a bcrypt hash")
	}
	if err := server.store.db.QueryRow(`SELECT password_hash FROM admin_accounts WHERE username = 'missing'`).Scan(&stored); err != sql.ErrNoRows {
		t.Fatalf("unexpected missing account result: %v", err)
	}
}

func TestCORSAllowsOnlyConfiguredOrigins(t *testing.T) {
	server, closeStore := testAPI(t, config{corsAllowedOrigin: []string{"https://example.test"}})
	defer closeStore()
	handler := server.handler()

	request := httptest.NewRequest(http.MethodGet, "/healthz", nil)
	request.Header.Set("Origin", "https://example.test")
	response := httptest.NewRecorder()
	handler.ServeHTTP(response, request)
	if response.Code != http.StatusOK || response.Header().Get("Access-Control-Allow-Origin") != "https://example.test" {
		t.Fatalf("configured origin not allowed: %d %#v", response.Code, response.Header())
	}

	request = httptest.NewRequest(http.MethodGet, "/healthz", nil)
	request.Header.Set("Origin", "https://attacker.test")
	response = httptest.NewRecorder()
	handler.ServeHTTP(response, request)
	if response.Code != http.StatusForbidden {
		t.Fatalf("unconfigured origin returned %d, want 403", response.Code)
	}
}
