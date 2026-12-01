package main

import (
	"path/filepath"
	"testing"
)

func TestSeedSQLiteStoreLoadsAndPreservesCurrentDataset(t *testing.T) {
	store, err := OpenSQLiteStore(filepath.Join(t.TempDir(), "seed.sqlite"))
	if err != nil {
		t.Fatalf("OpenSQLiteStore returned an error: %v", err)
	}
	defer store.Close()
	if err := seedSQLiteStore(store); err != nil {
		t.Fatalf("seedSQLiteStore returned an error: %v", err)
	}

	sessions, err := store.Sessions()
	if err != nil {
		t.Fatalf("Sessions returned an error: %v", err)
	}
	if len(sessions) == 0 {
		t.Fatal("expected current Flutter data in SQLite")
	}

	var samedi bool
	for _, session := range sessions {
		if session.Jour == 5 {
			samedi = true
			break
		}
	}
	if !samedi {
		t.Fatal("expected the seeded dataset to include Saturday sessions")
	}

	first := sessions[0]
	var groupe []Session
	for _, session := range sessions {
		if session.Filiere == first.Filiere &&
			session.Semestre == first.Semestre &&
			session.Groupe == first.Groupe {
			groupe = append(groupe, session)
		}
	}
	groupe[0].Salle = "Salle modifiée"
	if err := store.ReplaceSelection(first.Filiere, first.Semestre, first.Groupe, groupe); err != nil {
		t.Fatalf("ReplaceSelection returned an error: %v", err)
	}
	if err := seedSQLiteStore(store); err != nil {
		t.Fatalf("reseed returned an error: %v", err)
	}

	sessions, err = store.Sessions()
	if err != nil {
		t.Fatalf("Sessions after reseed returned an error: %v", err)
	}
	for _, session := range sessions {
		if session.Filiere == first.Filiere &&
			session.Semestre == first.Semestre &&
			session.Groupe == first.Groupe &&
			session.ID == first.ID {
			if session.Salle != "Salle modifiée" {
				t.Fatal("reseed overwrote an administrator's database change")
			}
			return
		}
	}
	t.Fatal("modified session was missing after reseed")
}
