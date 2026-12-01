package main

import (
	"crypto/rand"
	"crypto/subtle"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"log"
	"net/http"
	"sort"
	"strings"
	"sync"
	"time"
)

const adminTokenLifetime = 8 * time.Hour

type API struct {
	schedules *ScheduleService
	origins   map[string]struct{}
	adminCode string
	tokens    map[string]time.Time
	tokenMu   sync.Mutex
}

func NewAPI(schedules *ScheduleService, allowedOrigins string, adminCodes ...string) *API {
	origins := make(map[string]struct{})
	for _, origin := range strings.Split(allowedOrigins, ",") {
		origin = strings.TrimSpace(origin)
		if origin != "" {
			origins[origin] = struct{}{}
		}
	}
	adminCode := ""
	if len(adminCodes) > 0 {
		adminCode = adminCodes[0]
	}
	return &API{
		schedules: schedules,
		origins:   origins,
		adminCode: adminCode,
		tokens:    make(map[string]time.Time),
	}
}

func (api *API) Handler() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("/healthz", api.health)
	mux.HandleFunc("/api/v1/catalog", api.catalog)
	mux.HandleFunc("/api/v1/schedules", api.schedule)
	mux.HandleFunc("/api/v1/admin/session", api.adminSession)
	return api.withCORS(mux)
}

func (api *API) health(writer http.ResponseWriter, request *http.Request) {
	if request.Method != http.MethodGet {
		http.Error(writer, "method not allowed", http.StatusMethodNotAllowed)
		return
	}
	writeJSON(writer, http.StatusOK, map[string]string{"status": "ok"})
}

func (api *API) catalog(writer http.ResponseWriter, request *http.Request) {
	if request.Method != http.MethodGet {
		http.Error(writer, "method not allowed", http.StatusMethodNotAllowed)
		return
	}
	sessions, stale, err := api.schedules.Sessions(request.Context())
	if err != nil {
		log.Printf("load schedule catalog: %v", err)
		writeError(writer, http.StatusBadGateway, "Schedule data is temporarily unavailable")
		return
	}
	if stale {
		writer.Header().Set("X-Schedule-Data-Stale", "true")
	}

	catalog := make(map[string]map[string]map[string]struct{})
	for _, session := range sessions {
		if catalog[session.Filiere] == nil {
			catalog[session.Filiere] = make(map[string]map[string]struct{})
		}
		if catalog[session.Filiere][session.Semestre] == nil {
			catalog[session.Filiere][session.Semestre] = make(map[string]struct{})
		}
		catalog[session.Filiere][session.Semestre][session.Groupe] = struct{}{}
	}

	response := make(map[string]map[string][]string, len(catalog))
	for filiere, semesters := range catalog {
		response[filiere] = make(map[string][]string, len(semesters))
		for semestre, groups := range semesters {
			for group := range groups {
				response[filiere][semestre] = append(response[filiere][semestre], group)
			}
			sort.Strings(response[filiere][semestre])
		}
	}
	writeJSON(writer, http.StatusOK, map[string]interface{}{"catalog": response})
}

func (api *API) schedule(writer http.ResponseWriter, request *http.Request) {
	if request.Method == http.MethodPut {
		api.replaceSchedule(writer, request)
		return
	}
	if request.Method != http.MethodGet {
		http.Error(writer, "method not allowed", http.StatusMethodNotAllowed)
		return
	}
	query := request.URL.Query()
	filiere := strings.TrimSpace(query.Get("filiere"))
	semestre := strings.TrimSpace(query.Get("semestre"))
	groupe := strings.TrimSpace(query.Get("groupe"))
	if filiere == "" || semestre == "" || groupe == "" {
		writeError(writer, http.StatusBadRequest, "filiere, semestre and groupe query parameters are required")
		return
	}

	sessions, stale, err := api.schedules.Sessions(request.Context())
	if err != nil {
		log.Printf("load schedule: %v", err)
		writeError(writer, http.StatusBadGateway, "Schedule data is temporarily unavailable")
		return
	}
	if stale {
		writer.Header().Set("X-Schedule-Data-Stale", "true")
	}
	byDay := make(map[int][]Session)
	for _, session := range sessions {
		if session.Filiere == filiere && session.Semestre == semestre && session.Groupe == groupe {
			byDay[session.Jour] = append(byDay[session.Jour], session)
		}
	}
	for day := range byDay {
		sort.SliceStable(byDay[day], func(i, j int) bool {
			return byDay[day][i].Horaire < byDay[day][j].Horaire
		})
	}
	writeJSON(writer, http.StatusOK, map[string]interface{}{"seancesParJour": byDay})
}

func (api *API) adminSession(writer http.ResponseWriter, request *http.Request) {
	if request.Method != http.MethodPost {
		http.Error(writer, "method not allowed", http.StatusMethodNotAllowed)
		return
	}
	if api.adminCode == "" {
		writeError(writer, http.StatusServiceUnavailable, "Admin access is not configured")
		return
	}
	var credentials struct {
		Code string `json:"code"`
	}
	if err := decodeJSON(writer, request, &credentials, 4096); err != nil {
		writeError(writer, http.StatusBadRequest, "Invalid login request")
		return
	}
	code := strings.TrimSpace(credentials.Code)
	if subtle.ConstantTimeCompare([]byte(code), []byte(api.adminCode)) != 1 {
		writeError(writer, http.StatusUnauthorized, "Invalid admin code")
		return
	}

	tokenBytes := make([]byte, 32)
	if _, err := rand.Read(tokenBytes); err != nil {
		log.Printf("create admin token: %v", err)
		writeError(writer, http.StatusInternalServerError, "Could not create admin session")
		return
	}
	token := hex.EncodeToString(tokenBytes)
	expiresAt := time.Now().Add(adminTokenLifetime)
	api.tokenMu.Lock()
	for existing, expiration := range api.tokens {
		if time.Now().After(expiration) {
			delete(api.tokens, existing)
		}
	}
	api.tokens[token] = expiresAt
	api.tokenMu.Unlock()

	writeJSON(writer, http.StatusOK, map[string]interface{}{
		"token":     token,
		"expiresAt": expiresAt.UTC().Format(time.RFC3339),
	})
}

func (api *API) replaceSchedule(writer http.ResponseWriter, request *http.Request) {
	if !api.validAdminToken(request.Header.Get("Authorization")) {
		writeError(writer, http.StatusUnauthorized, "Admin authorization is required")
		return
	}

	var payload struct {
		Filiere  string    `json:"filiere"`
		Semestre string    `json:"semestre"`
		Groupe   string    `json:"groupe"`
		Seances  []Session `json:"seances"`
	}
	if err := decodeJSON(writer, request, &payload, 1<<20); err != nil {
		writeError(writer, http.StatusBadRequest, "Invalid schedule request")
		return
	}
	payload.Filiere = strings.TrimSpace(payload.Filiere)
	payload.Semestre = strings.TrimSpace(payload.Semestre)
	payload.Groupe = strings.TrimSpace(payload.Groupe)
	if payload.Filiere == "" || payload.Semestre == "" || payload.Groupe == "" {
		writeError(writer, http.StatusBadRequest, "filiere, semestre and groupe are required")
		return
	}
	for index := range payload.Seances {
		payload.Seances[index].Filiere = payload.Filiere
		payload.Seances[index].Semestre = payload.Semestre
		payload.Seances[index].Groupe = payload.Groupe
		if err := validateSession(payload.Seances[index]); err != nil {
			writeError(writer, http.StatusBadRequest, fmt.Sprintf("Invalid session %d: %v", index+1, err))
			return
		}
	}
	if err := api.schedules.ReplaceSelection(
		payload.Filiere,
		payload.Semestre,
		payload.Groupe,
		payload.Seances,
	); err != nil {
		log.Printf("save schedule for %q/%q/%q: %v", payload.Filiere, payload.Semestre, payload.Groupe, err)
		writeError(writer, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(writer, http.StatusOK, map[string]interface{}{
		"saved": true,
		"count": len(payload.Seances),
	})
}

func (api *API) validAdminToken(header string) bool {
	const prefix = "Bearer "
	if !strings.HasPrefix(header, prefix) {
		return false
	}
	token := strings.TrimSpace(strings.TrimPrefix(header, prefix))
	api.tokenMu.Lock()
	defer api.tokenMu.Unlock()
	expiration, exists := api.tokens[token]
	if !exists {
		return false
	}
	if time.Now().After(expiration) {
		delete(api.tokens, token)
		return false
	}
	return true
}

func decodeJSON(writer http.ResponseWriter, request *http.Request, destination interface{}, maxBytes int64) error {
	request.Body = http.MaxBytesReader(writer, request.Body, maxBytes)
	decoder := json.NewDecoder(request.Body)
	decoder.DisallowUnknownFields()
	if err := decoder.Decode(destination); err != nil {
		return err
	}
	if err := decoder.Decode(&struct{}{}); err != io.EOF {
		return fmt.Errorf("request body must contain one JSON value")
	}
	return nil
}

func (api *API) withCORS(next http.Handler) http.Handler {
	return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
		origin := request.Header.Get("Origin")
		if _, allowed := api.origins["*"]; allowed {
			writer.Header().Set("Access-Control-Allow-Origin", "*")
		} else if _, allowed := api.origins[origin]; allowed && origin != "" {
			writer.Header().Set("Access-Control-Allow-Origin", origin)
			writer.Header().Add("Vary", "Origin")
		}
		writer.Header().Set("Access-Control-Allow-Methods", "GET, POST, PUT, OPTIONS")
		writer.Header().Set("Access-Control-Allow-Headers", "Authorization, Content-Type")
		writer.Header().Set("Access-Control-Expose-Headers", "X-Schedule-Data-Stale")
		if request.Method == http.MethodOptions {
			writer.WriteHeader(http.StatusNoContent)
			return
		}
		next.ServeHTTP(writer, request)
	})
}

func writeError(writer http.ResponseWriter, status int, message string) {
	writeJSON(writer, status, map[string]string{"error": message})
}

func writeJSON(writer http.ResponseWriter, status int, value interface{}) {
	writer.Header().Set("Content-Type", "application/json; charset=utf-8")
	writer.WriteHeader(status)
	_ = json.NewEncoder(writer).Encode(value)
}
