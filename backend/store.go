package main

import (
	"database/sql"
	"fmt"
	"os"
	"path/filepath"
	"strings"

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
			jour INTEGER NOT NULL CHECK (jour BETWEEN 0 AND 5),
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
	if err := migrateSaturdayConstraint(db); err != nil {
		db.Close()
		return nil, err
	}
	return &SQLiteStore{db: db}, nil
}

func migrateSaturdayConstraint(db *sql.DB) error {
	var schema string
	if err := db.QueryRow(`
		SELECT sql FROM sqlite_master
		WHERE type = 'table' AND name = 'schedule_sessions'
	`).Scan(&schema); err != nil {
		return fmt.Errorf("read SQLite schedule schema: %w", err)
	}
	if !strings.Contains(strings.ToLower(schema), "between 0 and 4") {
		return nil
	}

	tx, err := db.Begin()
	if err != nil {
		return fmt.Errorf("begin Saturday schema migration: %w", err)
	}
	defer tx.Rollback()
	if _, err := tx.Exec(`ALTER TABLE schedule_sessions RENAME TO schedule_sessions_legacy`); err != nil {
		return fmt.Errorf("rename old schedule table: %w", err)
	}
	if _, err := tx.Exec(`
		CREATE TABLE schedule_sessions (
			id INTEGER PRIMARY KEY,
			filiere TEXT NOT NULL,
			semestre TEXT NOT NULL,
			groupe TEXT NOT NULL,
			jour INTEGER NOT NULL CHECK (jour BETWEEN 0 AND 5),
			type TEXT NOT NULL,
			matiere TEXT NOT NULL,
			enseignant TEXT NOT NULL,
			horaire TEXT NOT NULL,
			salle TEXT NOT NULL,
			ancienne_salle TEXT NOT NULL DEFAULT '',
			date TEXT NOT NULL DEFAULT ''
		)
	`); err != nil {
		return fmt.Errorf("create migrated schedule table: %w", err)
	}
	if _, err := tx.Exec(`
		INSERT INTO schedule_sessions (
			id, filiere, semestre, groupe, jour, type, matiere, enseignant,
			horaire, salle, ancienne_salle, date
		)
		SELECT
			id, filiere, semestre, groupe, jour, type, matiere, enseignant,
			horaire, salle, ancienne_salle, date
		FROM schedule_sessions_legacy
	`); err != nil {
		return fmt.Errorf("copy old schedule rows: %w", err)
	}
	if _, err := tx.Exec(`DROP TABLE schedule_sessions_legacy`); err != nil {
		return fmt.Errorf("remove old schedule table: %w", err)
	}
	if _, err := tx.Exec(`
		CREATE INDEX IF NOT EXISTS schedule_filter_idx
		ON schedule_sessions (filiere, semestre, groupe, jour)
	`); err != nil {
		return fmt.Errorf("recreate schedule index: %w", err)
	}
	if err := tx.Commit(); err != nil {
		return fmt.Errorf("commit Saturday schema migration: %w", err)
	}
	return nil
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

func (store *SQLiteStore) SeedSessions(sessions []Session) error {
	var count int
	if err := store.db.QueryRow(`SELECT COUNT(*) FROM schedule_sessions`).Scan(&count); err != nil {
		return fmt.Errorf("check SQLite seed state: %w", err)
	}
	if count > 0 {
		return nil
	}
	if len(sessions) == 0 {
		return fmt.Errorf("initial schedule dataset is empty")
	}
	if err := store.ReplaceSessions(sessions); err != nil {
		return fmt.Errorf("seed SQLite schedule: %w", err)
	}
	return nil
}

func (store *SQLiteStore) ReplaceSelection(
	filiere, semestre, groupe string,
	sessions []Session,
) error {
	if filiere == "" || semestre == "" || groupe == "" {
		return fmt.Errorf("filiere, semestre and groupe are required")
	}
	if len(sessions) == 0 {
		return fmt.Errorf("a group must keep at least one schedule session")
	}

	tx, err := store.db.Begin()
	if err != nil {
		return fmt.Errorf("begin SQLite schedule update: %w", err)
	}
	defer tx.Rollback()

	var maxID int
	if err := tx.QueryRow(`SELECT COALESCE(MAX(id), 0) FROM schedule_sessions`).Scan(&maxID); err != nil {
		return fmt.Errorf("read next schedule ID: %w", err)
	}
	seenIDs := make(map[int]struct{}, len(sessions))
	for index := range sessions {
		session := &sessions[index]
		session.Filiere = filiere
		session.Semestre = semestre
		session.Groupe = groupe
		if err := validateSession(*session); err != nil {
			return fmt.Errorf("session %d: %w", index+1, err)
		}
		if session.ID == 0 {
			maxID++
			session.ID = maxID
		} else {
			if _, duplicate := seenIDs[session.ID]; duplicate {
				return fmt.Errorf("duplicate session ID %d", session.ID)
			}
			var ownerFiliere, ownerSemestre, ownerGroupe string
			err := tx.QueryRow(
				`SELECT filiere, semestre, groupe FROM schedule_sessions WHERE id = ?`,
				session.ID,
			).Scan(&ownerFiliere, &ownerSemestre, &ownerGroupe)
			if err != nil && err != sql.ErrNoRows {
				return fmt.Errorf("check session ID %d: %w", session.ID, err)
			}
			if err == nil && (ownerFiliere != filiere || ownerSemestre != semestre || ownerGroupe != groupe) {
				return fmt.Errorf("session ID %d belongs to another group", session.ID)
			}
			if session.ID > maxID {
				maxID = session.ID
			}
		}
		seenIDs[session.ID] = struct{}{}
	}

	if _, err := tx.Exec(
		`DELETE FROM schedule_sessions WHERE filiere = ? AND semestre = ? AND groupe = ?`,
		filiere, semestre, groupe,
	); err != nil {
		return fmt.Errorf("replace old group schedule: %w", err)
	}
	statement, err := tx.Prepare(`
		INSERT INTO schedule_sessions (
			id, filiere, semestre, groupe, jour, type, matiere, enseignant,
			horaire, salle, ancienne_salle, date
		) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
	`)
	if err != nil {
		return fmt.Errorf("prepare SQLite schedule update: %w", err)
	}
	defer statement.Close()
	for _, session := range sessions {
		if _, err := statement.Exec(
			session.ID, session.Filiere, session.Semestre, session.Groupe,
			session.Jour, session.Type, session.Matiere, session.Enseignant,
			session.Horaire, session.Salle, session.AncienneSalle, session.Date,
		); err != nil {
			return fmt.Errorf("save session %d: %w", session.ID, err)
		}
	}
	if _, err := tx.Exec(`
		INSERT INTO cache_metadata (key, value)
		VALUES ('synced_at', datetime('now'))
		ON CONFLICT(key) DO UPDATE SET value = excluded.value
	`); err != nil {
		return fmt.Errorf("update SQLite schedule timestamp: %w", err)
	}
	if err := tx.Commit(); err != nil {
		return fmt.Errorf("commit SQLite schedule update: %w", err)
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
