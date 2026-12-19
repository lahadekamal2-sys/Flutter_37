package main

import (
	"net/http"
	"strconv"
	"sync"
	"time"
)

// windowLimiter limite à limit requêtes par fenêtre glissante et par clé.
type windowLimiter struct {
	mu     sync.Mutex
	hits   map[string][]time.Time
	limit  int
	window time.Duration
	now    func() time.Time
}

const maxLimiterKeys = 8192

func newWindowLimiter(limit int, window time.Duration) *windowLimiter {
	return &windowLimiter{
		hits: make(map[string][]time.Time), limit: limit, window: window, now: time.Now,
	}
}

func (l *windowLimiter) allow(key string) (bool, time.Duration) {
	l.mu.Lock()
	defer l.mu.Unlock()
	now := l.now()
	cutoff := now.Add(-l.window)
	for address, hits := range l.hits {
		kept := hits[:0]
		for _, hit := range hits {
			if hit.After(cutoff) {
				kept = append(kept, hit)
			}
		}
		if len(kept) == 0 {
			delete(l.hits, address)
		} else {
			l.hits[address] = kept
		}
	}
	hits := l.hits[key]
	if len(hits) >= l.limit {
		retryAfter := hits[0].Add(l.window).Sub(now)
		if retryAfter <= 0 {
			retryAfter = time.Second
		}
		return false, retryAfter
	}
	if _, known := l.hits[key]; !known && len(l.hits) >= maxLimiterKeys {
		return false, l.window
	}
	l.hits[key] = append(hits, now)
	return true, 0
}

// rateLimit répond 429 avec Retry-After quand une adresse IP dépasse sa limite.
// /healthz et les pré-requêtes CORS ne sont pas comptés.
func (a *api) rateLimit(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/healthz" && r.Method != http.MethodOptions {
			if allowed, retryAfter := a.requests.allow(clientIP(r)); !allowed {
				seconds := int((retryAfter + time.Second - 1) / time.Second)
				if seconds < 1 {
					seconds = 1
				}
				w.Header().Set("Retry-After", strconv.Itoa(seconds))
				writeError(w, http.StatusTooManyRequests, "rate_limited",
					"Trop de requêtes. Réessayez dans quelques instants.", nil)
				return
			}
		}
		next.ServeHTTP(w, r)
	})
}
