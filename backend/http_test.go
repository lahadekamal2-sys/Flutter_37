package main

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

type testScheduleSource struct {
	sessions []Session
	err      error
}

func (source *testScheduleSource) ReadSessions(context.Context) ([]Session, error) {
	return source.sessions, source.err
}

func TestScheduleAPIUsesSQLiteWhenSheetsIsUnavailable(t *testing.T) {
	store, err := OpenSQLiteStore(filepath.Join(t.TempDir(), "cache.sqlite"))
	if err != nil {
		t.Fatalf("OpenSQLiteStore returned an error: %v", err)
	}
	defer store.Close()

	source := &testScheduleSource{
		sessions: []Session{
			{
				ID: 1, Filiere: "IA", Semestre: "S5", Groupe: "G1",
				Jour: 0, Type: "CM", Matiere: "Math", Enseignant: "Prof",
				Horaire: "08:00 - 10:00", Salle: "Amphi A",
			},
		},
	}
	service := NewScheduleService(source, store)
	handler := NewAPI(service, "*").Handler()
	request := httptest.NewRequest(
		http.MethodGet,
		"/api/v1/schedules?filiere=IA&semestre=S5&groupe=G1",
		nil,
	)
	response := httptest.NewRecorder()
	handler.ServeHTTP(response, request)
	if response.Code != http.StatusOK {
		t.Fatalf("expected HTTP 200, got %d: %s", response.Code, response.Body.String())
	}
	catalogRequest := httptest.NewRequest(http.MethodGet, "/api/v1/catalog", nil)
	catalogResponse := httptest.NewRecorder()
	handler.ServeHTTP(catalogResponse, catalogRequest)
	if catalogResponse.Code != http.StatusOK ||
		!strings.Contains(catalogResponse.Body.String(), `"IA":{"S5":["G1"]}`) {
		t.Fatalf("unexpected catalog response: %d %s", catalogResponse.Code, catalogResponse.Body.String())
	}

	source.err = errors.New("temporary Sheets failure")
	service.nextRefresh = time.Now().Add(-time.Second)
	response = httptest.NewRecorder()
	handler.ServeHTTP(response, request)
	if response.Code != http.StatusOK {
		t.Fatalf("expected cached response with HTTP 200, got %d", response.Code)
	}
	if response.Header().Get("X-Schedule-Data-Stale") != "true" {
		t.Fatal("expected stale cache response header")
	}
	if !strings.Contains(response.Body.String(), "Math") {
		t.Fatalf("cached session missing from response: %s", response.Body.String())
	}
}

func TestScheduleAPIDoesNotReportEmptySuccessWithoutCache(t *testing.T) {
	store, err := OpenSQLiteStore(filepath.Join(t.TempDir(), "cache.sqlite"))
	if err != nil {
		t.Fatalf("OpenSQLiteStore returned an error: %v", err)
	}
	defer store.Close()

	source := &testScheduleSource{err: errors.New("temporary Sheets failure")}
	handler := NewAPI(NewScheduleService(source, store), "*").Handler()
	request := httptest.NewRequest(
		http.MethodGet,
		"/api/v1/schedules?filiere=IA&semestre=S5&groupe=G1",
		nil,
	)
	for attempt := 0; attempt < 2; attempt++ {
		response := httptest.NewRecorder()
		handler.ServeHTTP(response, request)
		if response.Code != http.StatusBadGateway {
			t.Fatalf("attempt %d: expected HTTP 502, got %d", attempt+1, response.Code)
		}
	}
}

func TestAdminCanPersistScheduleChanges(t *testing.T) {
	store, err := OpenSQLiteStore(filepath.Join(t.TempDir(), "cache.sqlite"))
	if err != nil {
		t.Fatalf("OpenSQLiteStore returned an error: %v", err)
	}
	defer store.Close()
	if err := store.ReplaceSessions([]Session{{
		ID: 1, Filiere: "IA", Semestre: "S5", Groupe: "G1",
		Jour: 0, Type: "CM", Matiere: "Math", Enseignant: "Prof",
		Horaire: "08:00 - 09:30", Salle: "A",
	}}); err != nil {
		t.Fatalf("ReplaceSessions returned an error: %v", err)
	}

	handler := NewAPI(NewScheduleService(nil, store), "*", "secure-admin-code-123").Handler()
	unauthorized := httptest.NewRequest(http.MethodPut, "/api/v1/schedules", strings.NewReader(`{}`))
	unauthorized.Header.Set("Content-Type", "application/json")
	unauthorizedResponse := httptest.NewRecorder()
	handler.ServeHTTP(unauthorizedResponse, unauthorized)
	if unauthorizedResponse.Code != http.StatusUnauthorized {
		t.Fatalf("expected unauthorized write, got %d", unauthorizedResponse.Code)
	}

	login := httptest.NewRequest(
		http.MethodPost,
		"/api/v1/admin/session",
		strings.NewReader(`{"code":"secure-admin-code-123"}`),
	)
	login.Header.Set("Content-Type", "application/json")
	loginResponse := httptest.NewRecorder()
	handler.ServeHTTP(loginResponse, login)
	if loginResponse.Code != http.StatusOK {
		t.Fatalf("expected successful admin login, got %d: %s", loginResponse.Code, loginResponse.Body.String())
	}
	var loginResult struct {
		Token string `json:"token"`
	}
	if err := json.Unmarshal(loginResponse.Body.Bytes(), &loginResult); err != nil || loginResult.Token == "" {
		t.Fatalf("admin login returned no token: %v", err)
	}

	update := httptest.NewRequest(
		http.MethodPut,
		"/api/v1/schedules",
		strings.NewReader(`{
				"filiere":"IA",
				"semestre":"S5",
				"groupe":"G1",
				"seances":[
					{"id":1,"jour":0,"type":"CM","matiere":"Math modifiée","enseignant":"Prof","horaire":"08:15 - 09:45","salle":"B"},
					{"jour":1,"type":"TD","matiere":"Nouvelle séance","enseignant":"Prof","horaire":"10:00 - 11:30","salle":"C"}
				]
			}`),
	)
	update.Header.Set("Content-Type", "application/json")
	update.Header.Set("Authorization", "Bearer "+loginResult.Token)
	updateResponse := httptest.NewRecorder()
	handler.ServeHTTP(updateResponse, update)
	if updateResponse.Code != http.StatusOK {
		t.Fatalf("expected saved schedule, got %d: %s", updateResponse.Code, updateResponse.Body.String())
	}

	read := httptest.NewRequest(http.MethodGet, "/api/v1/schedules?filiere=IA&semestre=S5&groupe=G1", nil)
	readResponse := httptest.NewRecorder()
	handler.ServeHTTP(readResponse, read)
	if readResponse.Code != http.StatusOK ||
		!strings.Contains(readResponse.Body.String(), "Math modifiée") ||
		!strings.Contains(readResponse.Body.String(), "Nouvelle séance") {
		t.Fatalf("updated schedule was not returned: %d %s", readResponse.Code, readResponse.Body.String())
	}
}

func TestAdminLoginRejectsInvalidCodeAndScheduleValidation(t *testing.T) {
	store, err := OpenSQLiteStore(filepath.Join(t.TempDir(), "cache.sqlite"))
	if err != nil {
		t.Fatalf("OpenSQLiteStore returned an error: %v", err)
	}
	defer store.Close()
	handler := NewAPI(NewScheduleService(nil, store), "*", "secure-admin-code-123").Handler()

	login := httptest.NewRequest(
		http.MethodPost,
		"/api/v1/admin/session",
		strings.NewReader(`{"code":"wrong"}`),
	)
	login.Header.Set("Content-Type", "application/json")
	loginResponse := httptest.NewRecorder()
	handler.ServeHTTP(loginResponse, login)
	if loginResponse.Code != http.StatusUnauthorized {
		t.Fatalf("expected invalid admin code to be rejected, got %d", loginResponse.Code)
	}

	validLogin := httptest.NewRequest(
		http.MethodPost,
		"/api/v1/admin/session",
		strings.NewReader(`{"code":"secure-admin-code-123"}`),
	)
	validLogin.Header.Set("Content-Type", "application/json")
	validLoginResponse := httptest.NewRecorder()
	handler.ServeHTTP(validLoginResponse, validLogin)
	var validLoginResult struct {
		Token string `json:"token"`
	}
	if err := json.Unmarshal(validLoginResponse.Body.Bytes(), &validLoginResult); err != nil || validLoginResult.Token == "" {
		t.Fatalf("valid admin login returned no token: %v", err)
	}

	update := httptest.NewRequest(
		http.MethodPut,
		"/api/v1/schedules",
		strings.NewReader(`{
				"filiere":"IA",
				"semestre":"S5",
				"groupe":"G1",
				"seances":[{"jour":0,"type":"CM","matiere":"Math","enseignant":"Prof","horaire":"10:00 - 08:00","salle":"A"}]
			}`),
	)
	update.Header.Set("Content-Type", "application/json")
	update.Header.Set("Authorization", "Bearer "+validLoginResult.Token)
	updateResponse := httptest.NewRecorder()
	handler.ServeHTTP(updateResponse, update)
	if updateResponse.Code != http.StatusBadRequest {
		t.Fatalf("expected invalid session time to be rejected, got %d", updateResponse.Code)
	}
}
