package main

import (
	"encoding/json"
	"errors"
	"io"
	"log/slog"
	"net/http"
	"strings"
	"sync"
	"time"
)

type api struct {
	store   *store
	config  config
	logger  *slog.Logger
	mu      sync.RWMutex
	tokens  map[string]adminSession
	limiter *loginLimiter
}

func newAPI(database *store, cfg config, logger *slog.Logger) *api {
	return &api{
		store: database, config: cfg, logger: logger,
		tokens: make(map[string]adminSession), limiter: newLoginLimiter(),
	}
}

func (a *api) handler() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /healthz", a.health)
	mux.HandleFunc("GET /api/v1/catalog", a.getCatalog)
	mux.HandleFunc("GET /api/v1/schedules", a.getSchedule)
	mux.HandleFunc("PUT /api/v1/schedules", a.putSchedule)
	mux.HandleFunc("POST /api/v1/admin/login", a.login)
	mux.HandleFunc("POST /api/v1/admin/logout", a.logout)
	mux.HandleFunc("POST /api/v1/admin/session", a.legacySession)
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

func (a *api) putSchedule(w http.ResponseWriter, r *http.Request) {
	username, ok := a.authenticate(r)
	if !ok {
		writeError(w, http.StatusUnauthorized, "unauthorized", "Authentification requise.", nil)
		return
	}
	var request scheduleRequest
	if err := decodeJSON(w, r, &request); err != nil {
		writeError(w, http.StatusBadRequest, "invalid_json", "Le corps JSON est invalide.", nil)
		return
	}
	selected := selection{Filiere: request.Filiere, Semestre: request.Semestre, Groupe: request.Groupe}
	sessions, err := request.toSessions()
	if err != nil {
		writeError(w, http.StatusBadRequest, "invalid_schedule", err.Error(), nil)
		return
	}
	conflicts, err := validateSchedule(selected, sessions)
	if err != nil {
		writeError(w, http.StatusBadRequest, "invalid_schedule", err.Error(), nil)
		return
	}
	if len(conflicts) > 0 {
		writeError(w, http.StatusConflict, "schedule_conflict", "Des séances se chevauchent.", conflicts)
		return
	}
	updatedAt, err := a.store.saveSchedule(r.Context(), selected, sessions, username)
	if err != nil {
		a.internalError(w, "save schedule", err)
		return
	}
	result := schedule{selection: selected, Sessions: sessions, UpdatedAt: &updatedAt}
	writeJSON(w, http.StatusOK, result)
}

type scheduleRequest struct {
	Filiere  string           `json:"filiere"`
	Semestre string           `json:"semestre"`
	Groupe   string           `json:"groupe"`
	Sessions []sessionRequest `json:"seances"`
}

type sessionRequest struct {
	ID            *int64     `json:"id,omitempty"`
	Jour          *int       `json:"jour"`
	Type          *string    `json:"type"`
	Matiere       *string    `json:"matiere"`
	Enseignant    *string    `json:"enseignant"`
	Horaire       *string    `json:"horaire"`
	Salle         *string    `json:"salle"`
	AncienneSalle string     `json:"ancienneSalle,omitempty"`
	Annulee       bool       `json:"annulee,omitempty"`
	Estimee       bool       `json:"estimee,omitempty"`
	Date          *time.Time `json:"date,omitempty"`
}

func (request scheduleRequest) toSessions() ([]session, error) {
	if request.Sessions == nil {
		return nil, fieldError("seances", "est requis et doit être une liste")
	}
	result := make([]session, len(request.Sessions))
	for i, item := range request.Sessions {
		if item.Jour == nil || item.Type == nil || item.Matiere == nil ||
			item.Enseignant == nil || item.Horaire == nil || item.Salle == nil {
			return nil, fieldError("seances", "chaque séance doit contenir jour, type, matiere, enseignant, horaire et salle")
		}
		result[i] = session{
			Jour: *item.Jour, Type: *item.Type, Matiere: *item.Matiere,
			Enseignant: *item.Enseignant, Horaire: *item.Horaire, Salle: *item.Salle,
			AncienneSalle: item.AncienneSalle, Annulee: item.Annulee, Estimee: item.Estimee, Date: item.Date,
		}
	}
	return result, nil
}

func decodeJSON(w http.ResponseWriter, r *http.Request, target any) error {
	r.Body = http.MaxBytesReader(w, r.Body, 1<<20)
	decoder := json.NewDecoder(r.Body)
	decoder.DisallowUnknownFields()
	if err := decoder.Decode(target); err != nil {
		return err
	}
	var extra any
	if err := decoder.Decode(&extra); !errors.Is(err, io.EOF) {
		if err == nil {
			return errors.New("multiple JSON values")
		}
		return err
	}
	return nil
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
				writeError(w, http.StatusForbidden, "origin_forbidden", "Cette origine n'est pas autorisée.", nil)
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
