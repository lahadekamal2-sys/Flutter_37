package main

import (
	"database/sql"
	"path/filepath"
	"testing"
)

func TestSQLiteStoreReplacesOneGroupAndKeepsSaturday(t *testing.T) {
	store, err := OpenSQLiteStore(filepath.Join(t.TempDir(), "schedules.sqlite"))
	if err != nil {
		t.Fatalf("OpenSQLiteStore returned an error: %v", err)
	}
	defer store.Close()
	initial := []Session{
		{
			ID: 1, Filiere: "IA", Semestre: "S5", Groupe: "G1",
			Jour: 0, Type: "CM", Matiere: "Math", Enseignant: "Prof",
			Horaire: "08:00 - 09:30", Salle: "A",
		},
		{
			ID: 2, Filiere: "IA", Semestre: "S5", Groupe: "G2",
			Jour: 5, Type: "TP", Matiere: "Réseaux", Enseignant: "Prof",
			Horaire: "10:00 - 11:30", Salle: "B",
		},
	}
	if err := store.ReplaceSessions(initial); err != nil {
		t.Fatalf("ReplaceSessions returned an error: %v", err)
	}

	updated := []Session{
		{
			ID: 1, Jour: 0, Type: "CM", Matiere: "Math modifiée",
			Enseignant: "Prof", Horaire: "08:15 - 09:45", Salle: "A",
		},
		{
			Jour: 1, Type: "TD", Matiere: "Nouveau TD",
			Enseignant: "Prof", Horaire: "10:00 - 11:30", Salle: "C",
		},
	}
	if err := store.ReplaceSelection("IA", "S5", "G1", updated); err != nil {
		t.Fatalf("ReplaceSelection returned an error: %v", err)
	}
	sessions, err := store.Sessions()
	if err != nil {
		t.Fatalf("Sessions returned an error: %v", err)
	}
	if len(sessions) != 3 {
		t.Fatalf("expected 3 sessions after group replacement, got %d", len(sessions))
	}
	if sessions[0].Matiere != "Math modifiée" || sessions[1].ID == 0 {
		t.Fatalf("updated session or allocated ID is missing: %+v", sessions)
	}
	if sessions[2].Groupe != "G2" || sessions[2].Jour != 5 {
		t.Fatalf("other group or Saturday session was lost: %+v", sessions[2])
	}
}

func TestSQLiteStoreMigratesExistingWeekdayConstraint(t *testing.T) {
	databasePath := filepath.Join(t.TempDir(), "legacy.sqlite")
	db, err := sql.Open("sqlite", databasePath)
	if err != nil {
		t.Fatalf("open legacy database: %v", err)
	}
	_, err = db.Exec(`
		CREATE TABLE schedule_sessions (
			id INTEGER PRIMARY KEY,
			filiere TEXT NOT NULL,
			semestre TEXT NOT NULL,
			groupe TEXT NOT NULL,
			jour INTEGER NOT NULL CHECK (jour BETWEEN 0 AND 4),
			type TEXT NOT NULL,
			matiere TEXT NOT NULL,
			enseignant TEXT NOT NULL,
			horaire TEXT NOT NULL,
			salle TEXT NOT NULL,
			ancienne_salle TEXT NOT NULL DEFAULT '',
			date TEXT NOT NULL DEFAULT ''
		);
		CREATE INDEX schedule_filter_idx
			ON schedule_sessions (filiere, semestre, groupe, jour);
		CREATE TABLE cache_metadata (key TEXT PRIMARY KEY, value TEXT NOT NULL);
		INSERT INTO schedule_sessions
			(id, filiere, semestre, groupe, jour, type, matiere, enseignant, horaire, salle)
			VALUES (1, 'IA', 'S5', 'G1', 0, 'CM', 'Math', 'Prof', '08:00 - 09:30', 'A');
	`)
	if err != nil {
		t.Fatalf("create legacy schema: %v", err)
	}
	if err := db.Close(); err != nil {
		t.Fatalf("close legacy database: %v", err)
	}

	store, err := OpenSQLiteStore(databasePath)
	if err != nil {
		t.Fatalf("OpenSQLiteStore did not migrate the old schema: %v", err)
	}
	defer store.Close()
	if err := store.ReplaceSessions([]Session{
		{
			ID: 2, Filiere: "IA", Semestre: "S5", Groupe: "G1",
			Jour: 5, Type: "TP", Matiere: "Langue", Enseignant: "Prof",
			Horaire: "10:00 - 11:30", Salle: "B",
		},
	}); err != nil {
		t.Fatalf("migrated store rejected Saturday: %v", err)
	}
}
