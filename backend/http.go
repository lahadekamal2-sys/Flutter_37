package main

import (
	"crypto/rand"
	"crypto/sha256"
	"crypto/subtle"
	"encoding/hex"
	"encoding/json"
	"errors"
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
	schedules    *ScheduleService
	origins      map[string]struct{}
	adminCode    string
	adminSalt    []byte
	adminHash    []byte
	stateStore   FrontendStateStore
	tokens       map[string]time.Time
	credentialMu sync.RWMutex
	tokenMu      sync.Mutex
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

func NewAPIWithStateStore(
	schedules *ScheduleService,
	allowedOrigins string,
	adminCode string,
	stateStore FrontendStateStore,
) (*API, error) {
	if stateStore == nil {
		return nil, fmt.Errorf("frontend state store is required")
	}
	api := NewAPI(schedules, allowedOrigins)
	salt, hash, found, err := stateStore.LoadAdminCredential()
	if err != nil {
		return nil, err
	}
	if found {
		if len(salt) != 16 || len(hash) != sha256.Size {
			return nil, fmt.Errorf("stored admin credential is invalid")
		}
		api.adminSalt = salt
		api.adminHash = hash
	} else {
		salt, hash, err = newAdminCredential(adminCode)
		if err != nil {
			return nil, err
		}
		if err := stateStore.SaveAdminCredential(salt, hash); err != nil {
			return nil, err
		}
		api.adminSalt = salt
		api.adminHash = hash
	}
	api.stateStore = stateStore
	return api, nil
}

func (api *API) Handler() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("/healthz", api.health)
	mux.HandleFunc("/api/v1/catalog", api.catalog)
	mux.HandleFunc("/api/v1/bootstrap", api.bootstrap)
	mux.HandleFunc("/api/v1/schedules", api.schedule)
	mux.HandleFunc("/api/v1/admin/session", api.adminSession)
	mux.HandleFunc("/api/v1/app-state", api.appState)
	mux.HandleFunc("/api/v1/admin/app-state", api.adminAppState)
	mux.HandleFunc("/api/v1/admin/access-code", api.updateAdminCode)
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

	writeJSON(writer, http.StatusOK, map[string]interface{}{
		"catalog": catalogForSessions(sessions),
	})
}

func (api *API) bootstrap(writer http.ResponseWriter, request *http.Request) {
	if request.Method != http.MethodGet {
		http.Error(writer, "method not allowed", http.StatusMethodNotAllowed)
		return
	}
	sessions, stale, err := api.schedules.Sessions(request.Context())
	if err != nil {
		log.Printf("load initial schedule data: %v", err)
		writeError(writer, http.StatusBadGateway, "Schedule data is temporarily unavailable")
		return
	}
	if stale {
		writer.Header().Set("X-Schedule-Data-Stale", "true")
	}
	writeJSON(writer, http.StatusOK, map[string]interface{}{
		"catalog":  catalogForSessions(sessions),
		"sessions": sessions,
	})
}

func catalogForSessions(sessions []Session) map[string]map[string][]string {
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
	return response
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
	version, err := api.schedules.SelectionVersion(filiere, semestre, groupe)
	if err != nil {
		log.Printf("read schedule version: %v", err)
		writeError(writer, http.StatusInternalServerError, "Schedule version is temporarily unavailable")
		return
	}
	writeJSON(writer, http.StatusOK, map[string]interface{}{
		"seancesParJour": byDay,
		"version":        version,
	})
}

func (api *API) adminSession(writer http.ResponseWriter, request *http.Request) {
	if request.Method != http.MethodPost {
		http.Error(writer, "method not allowed", http.StatusMethodNotAllowed)
		return
	}
	if !api.hasAdminCode() {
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
	if !api.validAdminCode(code) {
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

func (api *API) appState(writer http.ResponseWriter, request *http.Request) {
	if request.Method != http.MethodGet {
		http.Error(writer, "method not allowed", http.StatusMethodNotAllowed)
		return
	}
	if api.stateStore == nil {
		writeError(writer, http.StatusServiceUnavailable, "Application state storage is unavailable")
		return
	}
	raw, revision, found, err := api.stateStore.LoadFrontendStateRevision()
	if err != nil {
		log.Printf("load public frontend state: %v", err)
		writeError(writer, http.StatusInternalServerError, "Application state is temporarily unavailable")
		return
	}
	if !found {
		writeJSON(writer, http.StatusOK, map[string]interface{}{
			"state":    nil,
			"revision": 0,
		})
		return
	}
	state, err := decodeFrontendAppState(raw)
	if err != nil {
		log.Printf("decode public frontend state: %v", err)
		writeError(writer, http.StatusInternalServerError, "Application state is invalid")
		return
	}
	writeJSON(writer, http.StatusOK, map[string]interface{}{
		"state":    publicFrontendState(state),
		"revision": revision,
	})
}

func (api *API) adminAppState(writer http.ResponseWriter, request *http.Request) {
	if request.Method != http.MethodGet && request.Method != http.MethodPut {
		http.Error(writer, "method not allowed", http.StatusMethodNotAllowed)
		return
	}
	if !api.validAdminToken(request.Header.Get("Authorization")) {
		writeError(writer, http.StatusUnauthorized, "Admin authorization is required")
		return
	}
	if api.stateStore == nil {
		writeError(writer, http.StatusServiceUnavailable, "Application state storage is unavailable")
		return
	}
	if request.Method == http.MethodGet {
		raw, revision, found, err := api.stateStore.LoadFrontendStateRevision()
		if err != nil {
			log.Printf("load admin frontend state: %v", err)
			writeError(writer, http.StatusInternalServerError, "Application state is temporarily unavailable")
			return
		}
		if !found {
			writeJSON(writer, http.StatusOK, map[string]interface{}{
				"state":    nil,
				"revision": 0,
			})
			return
		}
		state, err := decodeFrontendAppState(raw)
		if err != nil {
			log.Printf("decode admin frontend state: %v", err)
			writeError(writer, http.StatusInternalServerError, "Application state is invalid")
			return
		}
		writeJSON(writer, http.StatusOK, map[string]interface{}{
			"state":    state,
			"revision": revision,
		})
		return
	}

	var payload struct {
		State    json.RawMessage `json:"state"`
		Revision *int            `json:"revision"`
	}
	if err := decodeJSON(writer, request, &payload, frontendStateLimit+1<<10); err != nil {
		writeError(writer, http.StatusBadRequest, "Invalid application state request")
		return
	}
	if payload.Revision == nil || *payload.Revision < 0 {
		writeError(writer, http.StatusPreconditionRequired, "A valid application state revision is required")
		return
	}
	state, err := decodeFrontendAppState(payload.State)
	if err != nil {
		writeError(writer, http.StatusBadRequest, err.Error())
		return
	}
	encoded, err := json.Marshal(state)
	if err != nil {
		log.Printf("encode frontend state: %v", err)
		writeError(writer, http.StatusInternalServerError, "Could not save application state")
		return
	}
	revision, err := api.stateStore.SaveFrontendStateAtRevision(
		encoded,
		*payload.Revision,
	)
	if err != nil {
		var conflict *FrontendStateRevisionConflictError
		if errors.As(err, &conflict) {
			writeJSON(writer, http.StatusConflict, map[string]interface{}{
				"error":    "Application state changed; reload before saving",
				"code":     "revision_conflict",
				"revision": conflict.CurrentRevision,
			})
			return
		}
		log.Printf("save frontend state: %v", err)
		writeError(writer, http.StatusInternalServerError, "Could not save application state")
		return
	}
	writeJSON(writer, http.StatusOK, map[string]interface{}{
		"saved":    true,
		"revision": revision,
	})
}

func (api *API) updateAdminCode(writer http.ResponseWriter, request *http.Request) {
	if request.Method != http.MethodPut {
		http.Error(writer, "method not allowed", http.StatusMethodNotAllowed)
		return
	}
	if !api.validAdminToken(request.Header.Get("Authorization")) {
		writeError(writer, http.StatusUnauthorized, "Admin authorization is required")
		return
	}
	if api.stateStore == nil {
		writeError(writer, http.StatusServiceUnavailable, "Admin credential storage is unavailable")
		return
	}
	var payload struct {
		Code string `json:"code"`
	}
	if err := decodeJSON(writer, request, &payload, 4096); err != nil {
		writeError(writer, http.StatusBadRequest, "Invalid access code request")
		return
	}
	salt, hash, err := newAdminCredential(payload.Code)
	if err != nil {
		writeError(writer, http.StatusBadRequest, err.Error())
		return
	}
	api.credentialMu.Lock()
	if err := api.stateStore.SaveAdminCredential(salt, hash); err != nil {
		api.credentialMu.Unlock()
		log.Printf("update admin credential: %v", err)
		writeError(writer, http.StatusInternalServerError, "Could not update admin access code")
		return
	}
	api.adminSalt = salt
	api.adminHash = hash
	api.adminCode = ""
	api.credentialMu.Unlock()
	writeJSON(writer, http.StatusOK, map[string]interface{}{"saved": true})
}

func (api *API) validAdminCode(code string) bool {
	api.credentialMu.RLock()
	defer api.credentialMu.RUnlock()
	if len(api.adminHash) > 0 {
		return verifyAdminCode(code, api.adminSalt, api.adminHash)
	}
	return subtle.ConstantTimeCompare([]byte(code), []byte(api.adminCode)) == 1
}

func (api *API) hasAdminCode() bool {
	api.credentialMu.RLock()
	defer api.credentialMu.RUnlock()
	return api.adminCode != "" || len(api.adminHash) > 0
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
		Version  *int      `json:"version"`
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
	if payload.Version == nil || *payload.Version < 1 {
		writeError(writer, http.StatusPreconditionRequired, "A valid schedule version is required")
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
	version, err := api.schedules.ReplaceSelection(
		payload.Filiere,
		payload.Semestre,
		payload.Groupe,
		payload.Seances,
		*payload.Version,
	)
	if err != nil {
		if conflict, ok := isScheduleVersionConflict(err); ok {
			writeJSON(writer, http.StatusConflict, map[string]interface{}{
				"error":   "Schedule changed; reload before saving",
				"code":    "version_conflict",
				"version": conflict.CurrentVersion,
			})
			return
		}
		log.Printf("save schedule for %q/%q/%q: %v", payload.Filiere, payload.Semestre, payload.Groupe, err)
		writeError(writer, http.StatusBadRequest, err.Error())
		return
	}
	writeJSON(writer, http.StatusOK, map[string]interface{}{
		"saved":   true,
		"count":   len(payload.Seances),
		"version": version,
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
