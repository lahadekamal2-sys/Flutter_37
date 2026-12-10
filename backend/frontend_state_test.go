package main

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"strings"
	"testing"
)

const validFrontendStateJSON = `{
	"version":3,
	"filieres":[{"code":"SMI","nameFr":"Sciences"}],
	"semestres":["S5"],
	"groupes":["G1"],
	"rooms":[{"id":"R1","name":"Room 1"}],
	"serverSessions":[{
		"id":"S1","filiere":"SMI","semestre":"S5","groupe":"G1",
		"moduleCode":"M1","moduleFr":"Maths","type":"cours","teacher":"Teacher",
		"roomId":"R1","dayIndex":0,"startHour":8.5,"endHour":10.5
	}],
	"alerts":[{"id":"A1","titleFr":"Notice","detailFr":"Details"}],
	"auditLogs":[{"id":"L1","actionFr":"Updated"}]
}`

func TestFrontendStateRequiresAdminAndHidesAuditLogFromPublic(t *testing.T) {
	store, err := OpenSQLiteStore(filepath.Join(t.TempDir(), "state.sqlite"))
	if err != nil {
		t.Fatalf("OpenSQLiteStore returned an error: %v", err)
	}
	defer store.Close()
	api, err := NewAPIWithStateStore(
		NewScheduleService(store),
		"*",
		"initial-admin-code-1234",
		store,
	)
	if err != nil {
		t.Fatalf("NewAPIWithStateStore returned an error: %v", err)
	}
	handler := api.Handler()

	unauthorized := httptest.NewRequest(
		http.MethodPut,
		"/api/v1/admin/app-state",
		strings.NewReader(`{"revision":0,"state":`+validFrontendStateJSON+`}`),
	)
	unauthorizedResponse := httptest.NewRecorder()
	handler.ServeHTTP(unauthorizedResponse, unauthorized)
	if unauthorizedResponse.Code != http.StatusUnauthorized {
		t.Fatalf("expected unauthenticated state write to be rejected, got %d", unauthorizedResponse.Code)
	}

	token := loginForFrontendStateTest(t, handler, "initial-admin-code-1234")
	invalidState := strings.Replace(
		validFrontendStateJSON,
		`"dayIndex":0`,
		`"dayIndex":9`,
		1,
	)
	invalidSave := httptest.NewRequest(
		http.MethodPut,
		"/api/v1/admin/app-state",
		strings.NewReader(`{"revision":0,"state":`+invalidState+`}`),
	)
	invalidSave.Header.Set("Authorization", "Bearer "+token)
	invalidSaveResponse := httptest.NewRecorder()
	handler.ServeHTTP(invalidSaveResponse, invalidSave)
	if invalidSaveResponse.Code != http.StatusBadRequest {
		t.Fatalf("expected invalid application state to be rejected, got %d", invalidSaveResponse.Code)
	}

	save := httptest.NewRequest(
		http.MethodPut,
		"/api/v1/admin/app-state",
		strings.NewReader(`{"revision":0,"state":`+validFrontendStateJSON+`}`),
	)
	save.Header.Set("Authorization", "Bearer "+token)
	saveResponse := httptest.NewRecorder()
	handler.ServeHTTP(saveResponse, save)
	if saveResponse.Code != http.StatusOK {
		t.Fatalf("expected state save to succeed, got %d: %s", saveResponse.Code, saveResponse.Body.String())
	}
	staleSave := httptest.NewRequest(
		http.MethodPut,
		"/api/v1/admin/app-state",
		strings.NewReader(`{"revision":0,"state":`+validFrontendStateJSON+`}`),
	)
	staleSave.Header.Set("Authorization", "Bearer "+token)
	staleResponse := httptest.NewRecorder()
	handler.ServeHTTP(staleResponse, staleSave)
	if staleResponse.Code != http.StatusConflict ||
		!strings.Contains(staleResponse.Body.String(), `"revision":1`) {
		t.Fatalf("expected stale application state revision 409, got %d: %s", staleResponse.Code, staleResponse.Body.String())
	}

	publicRead := httptest.NewRequest(http.MethodGet, "/api/v1/app-state", nil)
	publicResponse := httptest.NewRecorder()
	handler.ServeHTTP(publicResponse, publicRead)
	if publicResponse.Code != http.StatusOK {
		t.Fatalf("expected public state read to succeed, got %d", publicResponse.Code)
	}
	if !strings.Contains(publicResponse.Body.String(), `"revision":1`) {
		t.Fatalf("expected public state revision 1, got %s", publicResponse.Body.String())
	}
	var publicPayload map[string]json.RawMessage
	if err := json.Unmarshal(publicResponse.Body.Bytes(), &publicPayload); err != nil {
		t.Fatalf("decode public response: %v", err)
	}
	var publicState map[string]json.RawMessage
	if err := json.Unmarshal(publicPayload["state"], &publicState); err != nil {
		t.Fatalf("decode public state: %v", err)
	}
	if _, exists := publicState["auditLogs"]; exists {
		t.Fatal("public response must not expose the admin audit log")
	}

	adminRead := httptest.NewRequest(http.MethodGet, "/api/v1/admin/app-state", nil)
	adminRead.Header.Set("Authorization", "Bearer "+token)
	adminResponse := httptest.NewRecorder()
	handler.ServeHTTP(adminResponse, adminRead)
	if adminResponse.Code != http.StatusOK ||
		!strings.Contains(adminResponse.Body.String(), `"actionFr":"Updated"`) ||
		!strings.Contains(adminResponse.Body.String(), `"revision":1`) {
		t.Fatalf("admin state response did not include audit data: %d %s", adminResponse.Code, adminResponse.Body.String())
	}
}

func TestAdminCredentialRotationPersistsAcrossServerRestart(t *testing.T) {
	databasePath := filepath.Join(t.TempDir(), "credentials.sqlite")
	store, err := OpenSQLiteStore(databasePath)
	if err != nil {
		t.Fatalf("OpenSQLiteStore returned an error: %v", err)
	}
	api, err := NewAPIWithStateStore(
		NewScheduleService(store),
		"*",
		"initial-admin-code-1234",
		store,
	)
	if err != nil {
		t.Fatalf("NewAPIWithStateStore returned an error: %v", err)
	}
	token := loginForFrontendStateTest(t, api.Handler(), "initial-admin-code-1234")

	change := httptest.NewRequest(
		http.MethodPut,
		"/api/v1/admin/access-code",
		strings.NewReader(`{"code":"rotated-admin-code-5678"}`),
	)
	change.Header.Set("Authorization", "Bearer "+token)
	changeResponse := httptest.NewRecorder()
	api.Handler().ServeHTTP(changeResponse, change)
	if changeResponse.Code != http.StatusOK {
		t.Fatalf("expected access code rotation to succeed, got %d: %s", changeResponse.Code, changeResponse.Body.String())
	}
	if err := store.Close(); err != nil {
		t.Fatalf("close first store: %v", err)
	}

	reopened, err := OpenSQLiteStore(databasePath)
	if err != nil {
		t.Fatalf("reopen SQLite store: %v", err)
	}
	defer reopened.Close()
	restartedAPI, err := NewAPIWithStateStore(
		NewScheduleService(reopened),
		"*",
		"ignored-new-deployment-code",
		reopened,
	)
	if err != nil {
		t.Fatalf("reinitialize API from persisted credential: %v", err)
	}
	if code := loginStatus(restartedAPI.Handler(), "initial-admin-code-1234"); code != http.StatusUnauthorized {
		t.Fatalf("expected previous admin code to be rejected after restart, got %d", code)
	}
	if code := loginStatus(restartedAPI.Handler(), "rotated-admin-code-5678"); code != http.StatusOK {
		t.Fatalf("expected rotated admin code to work after restart, got %d", code)
	}
}

func TestSQLiteStorePersistsFrontendStateAcrossRestart(t *testing.T) {
	databasePath := filepath.Join(t.TempDir(), "frontend-state.sqlite")
	store, err := OpenSQLiteStore(databasePath)
	if err != nil {
		t.Fatalf("OpenSQLiteStore returned an error: %v", err)
	}
	if err := store.SaveFrontendState([]byte(validFrontendStateJSON)); err != nil {
		t.Fatalf("SaveFrontendState returned an error: %v", err)
	}
	if err := store.Close(); err != nil {
		t.Fatalf("close SQLite store: %v", err)
	}

	reopened, err := OpenSQLiteStore(databasePath)
	if err != nil {
		t.Fatalf("reopen SQLite store: %v", err)
	}
	defer reopened.Close()
	raw, found, err := reopened.LoadFrontendState()
	if err != nil || !found {
		t.Fatalf("expected persisted frontend state, found=%v err=%v", found, err)
	}
	if _, err := decodeFrontendAppState(raw); err != nil {
		t.Fatalf("persisted frontend state is invalid: %v", err)
	}
}

func loginForFrontendStateTest(t *testing.T, handler http.Handler, code string) string {
	t.Helper()
	request := httptest.NewRequest(
		http.MethodPost,
		"/api/v1/admin/session",
		strings.NewReader(`{"code":"`+code+`"}`),
	)
	response := httptest.NewRecorder()
	handler.ServeHTTP(response, request)
	if response.Code != http.StatusOK {
		t.Fatalf("admin login failed: %d %s", response.Code, response.Body.String())
	}
	var payload struct {
		Token string `json:"token"`
	}
	if err := json.Unmarshal(response.Body.Bytes(), &payload); err != nil || payload.Token == "" {
		t.Fatalf("admin login returned no token: %v", err)
	}
	return payload.Token
}

func loginStatus(handler http.Handler, code string) int {
	request := httptest.NewRequest(
		http.MethodPost,
		"/api/v1/admin/session",
		strings.NewReader(`{"code":"`+code+`"}`),
	)
	response := httptest.NewRecorder()
	handler.ServeHTTP(response, request)
	return response.Code
}
