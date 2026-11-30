package main

import (
	"context"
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
