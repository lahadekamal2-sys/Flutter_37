package main

import (
	"context"
	"database/sql"
	"io"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"testing"

	_ "modernc.org/sqlite"
)

func TestOpenStoreInitializesDatabaseAndReadRoutes(t *testing.T) {
	path := filepath.Join(t.TempDir(), "alternate", "schedule.sqlite")
	database, err := openStore(path)
	if err != nil {
		t.Fatal(err)
	}
	defer database.close()

	handler := newAPI(database, config{}, slog.New(slog.NewTextHandler(io.Discard, nil))).handler()
	for _, test := range []struct {
		path string
		want int
	}{
		{path: "/healthz", want: http.StatusOK},
		{path: "/api/v1/catalog", want: http.StatusOK},
		{path: "/api/v1/schedules?filiere=IA&semestre=S5&groupe=G1", want: http.StatusOK},
	} {
		response := httptest.NewRecorder()
		handler.ServeHTTP(response, httptest.NewRequest(http.MethodGet, test.path, nil))
		if response.Code != test.want {
			t.Errorf("%s: got status %d, want %d; body=%s", test.path, response.Code, test.want, response.Body)
		}
	}
}

func TestMigrationPreservesExistingSchedules(t *testing.T) {
	path := filepath.Join(t.TempDir(), "existing.sqlite")
	raw, err := sql.Open("sqlite", path)
	if err != nil {
		t.Fatal(err)
	}
	_, err = raw.Exec(`
		CREATE TABLE schedules (
			filiere TEXT NOT NULL,
			semestre TEXT NOT NULL,
			groupe TEXT NOT NULL,
			PRIMARY KEY (filiere, semestre, groupe)
		);
		INSERT INTO schedules (filiere, semestre, groupe)
		VALUES ('Sciences', 'S2', 'G1');
	`)
	if err != nil {
		t.Fatal(err)
	}
	if err := raw.Close(); err != nil {
		t.Fatal(err)
	}

	database, err := openStore(path)
	if err != nil {
		t.Fatal(err)
	}
	defer database.close()

	items, err := database.catalog(context.Background())
	if err != nil {
		t.Fatal(err)
	}
	if len(items) != 1 || items[0] != (selection{Filiere: "Sciences", Semestre: "S2", Groupe: "G1"}) {
		t.Fatalf("migration did not preserve the existing catalogue: %#v", items)
	}
	result, err := database.getSchedule(context.Background(), items[0])
	if err != nil {
		t.Fatal(err)
	}
	if len(result.Sessions) != 0 || result.UpdatedAt != nil {
		t.Fatalf("unexpected migrated schedule: %#v", result)
	}
}

func TestMigrationCanBeRepeatedWithoutChangingData(t *testing.T) {
	path := filepath.Join(t.TempDir(), "repeat.sqlite")
	first, err := openStore(path)
	if err != nil {
		t.Fatal(err)
	}
	if _, err := first.db.Exec(`
		INSERT INTO catalogue (filiere, semestre, groupe)
		VALUES ('Mathématiques', 'S1', 'G2')
	`); err != nil {
		t.Fatal(err)
	}
	if err := first.close(); err != nil {
		t.Fatal(err)
	}

	second, err := openStore(path)
	if err != nil {
		t.Fatal(err)
	}
	defer second.close()
	items, err := second.catalog(context.Background())
	if err != nil {
		t.Fatal(err)
	}
	if len(items) != 1 || items[0].Groupe != "G2" {
		t.Fatalf("reopening changed stored data: %#v", items)
	}
}
