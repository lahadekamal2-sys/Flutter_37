package main

import (
	"context"
	"os"
	"path/filepath"
	"testing"
)

func TestSQLiteBackupCanBeRestoredAfterShutdown(t *testing.T) {
	dir := t.TempDir()
	sourcePath := filepath.Join(dir, "source.sqlite")
	source, err := openStore(sourcePath)
	if err != nil {
		t.Fatal(err)
	}
	selected := selection{Filiere: "Sciences", Semestre: "S2", Groupe: "G3"}
	sessions := []session{validSession(4, "10:00", "12:00")}
	if _, err := source.saveSchedule(context.Background(), selected, sessions, "admin"); err != nil {
		t.Fatal(err)
	}
	if err := source.close(); err != nil {
		t.Fatal(err)
	}

	backup, err := os.ReadFile(sourcePath)
	if err != nil {
		t.Fatal(err)
	}
	restorePath := filepath.Join(dir, "restored.sqlite")
	if err := os.WriteFile(restorePath, backup, 0o600); err != nil {
		t.Fatal(err)
	}

	restored, err := openStore(restorePath)
	if err != nil {
		t.Fatal(err)
	}
	defer restored.close()
	result, err := restored.getSchedule(context.Background(), selected)
	if err != nil {
		t.Fatal(err)
	}
	if len(result.Sessions) != 1 || result.Sessions[0].Matiere != sessions[0].Matiere {
		t.Fatalf("restored database lost schedule records: %#v", result)
	}
}

func TestCreateAdminAccountRejectsDuplicateAndKeepsPasswordHashed(t *testing.T) {
	database, err := openStore(":memory:")
	if err != nil {
		t.Fatal(err)
	}
	defer database.close()
	if err := database.createAdminAccount(context.Background(), "another-admin", "very-secure-password"); err != nil {
		t.Fatal(err)
	}
	hash, err := database.adminPasswordHash(context.Background(), "another-admin")
	if err != nil {
		t.Fatal(err)
	}
	if hash == "very-secure-password" {
		t.Fatal("account password was stored in plain text")
	}
	if err := database.createAdminAccount(context.Background(), "another-admin", "different-secure-pass"); err == nil {
		t.Fatal("duplicate account creation succeeded")
	}
}
