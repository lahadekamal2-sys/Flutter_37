package main

import (
	"database/sql"
	"fmt"
	"os"
	"path/filepath"

	_ "modernc.org/sqlite"
)

type SQLiteStore struct {
	db *sql.DB
}

func OpenSQLiteStore(databasePath string) (*SQLiteStore, error) {
	if databasePath == "" {
		databasePath = "./data/schedules.db"
	}
	if err := os.MkdirAll(filepath.Dir(databasePath), 0o750); err != nil {
		return nil, fmt.Errorf("create SQLite data directory: %w", err)
	}
	db, err := sql.Open("sqlite", databasePath)
	if err != nil {
		return nil, fmt.Errorf("open SQLite database: %w", err)
	}
	db.SetMaxOpenConns(1)

	if _, err := db.Exec(`
		PRAGMA journal_mode = WAL;
		CREATE TABLE IF NOT EXISTS schedule_sessions (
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
		CREATE INDEX IF NOT EXISTS schedule_filter_idx
			ON schedule_sessions (filiere, semestre, groupe, jour);
		CREATE TABLE IF NOT EXISTS cache_metadata (
			key TEXT PRIMARY KEY,
			value TEXT NOT NULL
		);
	`); err != nil {
		db.Close()
		return nil, fmt.Errorf("initialize SQLite schema: %w", err)
	}
	return &SQLiteStore{db: db}, nil
}

func (store *SQLiteStore) Close() error {
	return store.db.Close()
}

func (store *SQLiteStore) ReplaceSessions(sessions []Session) error {
	tx, err := store.db.Begin()
	if err != nil {
		return fmt.Errorf("begin SQLite cache transaction: %w", err)
	}
	defer tx.Rollback()

	if _, err := tx.Exec(`DELETE FROM schedule_sessions`); err != nil {
		return fmt.Errorf("clear old SQLite schedule cache: %w", err)
	}
	statement, err := tx.Prepare(`
		INSERT INTO schedule_sessions (
			id, filiere, semestre, groupe, jour, type, matiere, enseignant,
			horaire, salle, ancienne_salle, date
		) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
	`)
	if err != nil {
		return fmt.Errorf("prepare SQLite cache insert: %w", err)
	}
	defer statement.Close()
	for _, session := range sessions {
		if _, err := statement.Exec(
			session.ID, session.Filiere, session.Semestre, session.Groupe,
			session.Jour, session.Type, session.Matiere, session.Enseignant,
			session.Horaire, session.Salle, session.AncienneSalle, session.Date,
		); err != nil {
			return fmt.Errorf("write session %d to SQLite cache: %w", session.ID, err)
		}
	}
	if _, err := tx.Exec(`
		INSERT INTO cache_metadata (key, value)
		VALUES ('synced_at', datetime('now'))
		ON CONFLICT(key) DO UPDATE SET value = excluded.value
	`); err != nil {
		return fmt.Errorf("update SQLite cache timestamp: %w", err)
	}
	if err := tx.Commit(); err != nil {
		return fmt.Errorf("commit SQLite cache transaction: %w", err)
	}
	return nil
}

func (store *SQLiteStore) Sessions() ([]Session, error) {
	rows, err := store.db.Query(`
		SELECT id, filiere, semestre, groupe, jour, type, matiere, enseignant,
			horaire, salle, ancienne_salle, date
		FROM schedule_sessions
		ORDER BY filiere, semestre, groupe, jour, horaire, id
	`)
	if err != nil {
		return nil, fmt.Errorf("read SQLite schedule cache: %w", err)
	}
	defer rows.Close()

	sessions := make([]Session, 0)
	for rows.Next() {
		var session Session
		if err := rows.Scan(
			&session.ID, &session.Filiere, &session.Semestre, &session.Groupe,
			&session.Jour, &session.Type, &session.Matiere, &session.Enseignant,
			&session.Horaire, &session.Salle, &session.AncienneSalle, &session.Date,
		); err != nil {
			return nil, fmt.Errorf("decode SQLite schedule cache: %w", err)
		}
		sessions = append(sessions, session)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("iterate SQLite schedule cache: %w", err)
	}
	return sessions, nil
}
