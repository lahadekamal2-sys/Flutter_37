package main

import (
	"encoding/json"
	"log/slog"
	"net/http"
	"strings"
)

type api struct {
	store  *store
	config config
	logger *slog.Logger
}

func newAPI(database *store, cfg config, logger *slog.Logger) *api {
	return &api{store: database, config: cfg, logger: logger}
}

func (a *api) handler() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /healthz", a.health)
	mux.HandleFunc("GET /api/v1/catalog", a.getCatalog)
	mux.HandleFunc("GET /api/v1/schedules", a.getSchedule)
	return a.cors(mux)
}

func (a *api) health(w http.ResponseWriter, _ *http.Request) {
	writeJSON(w, http.StatusOK, map[string]string{"status": "ok"})
}

func (a *api) getCatalog(w http.ResponseWriter, r *http.Request) {
	catalog, err := a.store.catalog(r.Context())
	if err != nil {
		a.internalError(w, "read catalogue", err)
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"items": catalog})
}

func (a *api) getSchedule(w http.ResponseWriter, r *http.Request) {
	selected := selection{
		Filiere:  r.URL.Query().Get("filiere"),
		Semestre: r.URL.Query().Get("semestre"),
		Groupe:   r.URL.Query().Get("groupe"),
	}
	if err := validateSelection(selected); err != nil {
		writeError(w, http.StatusBadRequest, "invalid_selection", err.Error(), nil)
		return
	}
	result, err := a.store.getSchedule(r.Context(), selected)
	if err != nil {
		a.internalError(w, "read schedule", err)
		return
	}
	writeJSON(w, http.StatusOK, result)
}

func (a *api) cors(next http.Handler) http.Handler {
	allowed := make(map[string]struct{}, len(a.config.corsAllowedOrigin))
	for _, origin := range a.config.corsAllowedOrigin {
		allowed[origin] = struct{}{}
	}
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		origin := r.Header.Get("Origin")
		if origin != "" {
			if _, ok := allowed[origin]; !ok {
				http.Error(w, "origin not allowed", http.StatusForbidden)
				return
			}
			w.Header().Set("Access-Control-Allow-Origin", origin)
			w.Header().Set("Access-Control-Allow-Methods", "GET, PUT, POST, OPTIONS")
			w.Header().Set("Access-Control-Allow-Headers", "Authorization, Content-Type")
			w.Header().Add("Vary", "Origin")
		}
		if r.Method == http.MethodOptions {
			w.WriteHeader(http.StatusNoContent)
			return
		}
		next.ServeHTTP(w, r)
	})
}

func (a *api) internalError(w http.ResponseWriter, operation string, err error) {
	a.logger.Error(operation, "error", err)
	writeError(w, http.StatusInternalServerError, "internal_error", "Une erreur interne est survenue.", nil)
}

type apiError struct {
	Code    string `json:"code"`
	Message string `json:"message"`
	Details any    `json:"details,omitempty"`
}

func writeError(w http.ResponseWriter, status int, code, message string, details any) {
	writeJSON(w, status, map[string]apiError{
		"error": {Code: code, Message: message, Details: details},
	})
}

func writeJSON(w http.ResponseWriter, status int, value any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	if err := json.NewEncoder(w).Encode(value); err != nil {
		slog.Error("write JSON response", "error", err)
	}
}

func validateSelection(selected selection) error {
	values := []struct {
		name  string
		value string
		limit int
	}{
		{"filiere", selected.Filiere, 120},
		{"semestre", selected.Semestre, 64},
		{"groupe", selected.Groupe, 64},
	}
	for _, field := range values {
		value := strings.TrimSpace(field.value)
		if value == "" {
			return fieldError(field.name, "ne peut pas être vide")
		}
		if len([]rune(value)) > field.limit {
			return fieldError(field.name, "est trop long")
		}
	}
	return nil
}

type validationError struct {
	field  string
	reason string
}

func (e validationError) Error() string {
	return e.field + " " + e.reason
}

func fieldError(field, reason string) error {
	return validationError{field: field, reason: reason}
}
