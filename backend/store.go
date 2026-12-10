package main

import (
	"crypto/sha256"
	"database/sql"
	"encoding/json"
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
		CREATE TABLE IF NOT EXISTS schedule_versions (
			filiere TEXT NOT NULL,
			semestre TEXT NOT NULL,
			groupe TEXT NOT NULL,
			version INTEGER NOT NULL CHECK (version >= 1),
			PRIMARY KEY (filiere, semestre, groupe)
		);
		CREATE TABLE IF NOT EXISTS cache_metadata (
			key TEXT PRIMARY KEY,
			value TEXT NOT NULL
		);
		CREATE TABLE IF NOT EXISTS frontend_app_state (
			id INTEGER PRIMARY KEY CHECK (id = 1),
			payload TEXT NOT NULL,
			revision INTEGER NOT NULL DEFAULT 1,
			updated_at TEXT NOT NULL DEFAULT (datetime('now'))
		);
		CREATE TABLE IF NOT EXISTS admin_credentials (
			id INTEGER PRIMARY KEY CHECK (id = 1),
			salt BLOB NOT NULL,
			hash BLOB NOT NULL
		);
	`); err != nil {
		db.Close()
		return nil, fmt.Errorf("initialize SQLite schema: %w", err)
	}
	if err := migrateSaturdayConstraint(db); err != nil {
		db.Close()
		return nil, err
	}
	if err := migrateFrontendStateRevision(db); err != nil {
		db.Close()
		return nil, err
	}
	store := &SQLiteStore{db: db}
	if err := store.initializeScheduleVersions(); err != nil {
		db.Close()
		return nil, err
	}
	return store, nil
}

func migrateFrontendStateRevision(db *sql.DB) error {
	rows, err := db.Query(`PRAGMA table_info(frontend_app_state)`)
	if err != nil {
		return fmt.Errorf("inspect frontend application state schema: %w", err)
	}
	defer rows.Close()
	hasRevision := false
	for rows.Next() {
		var cid, notNull, primaryKey int
		var name, dataType string
		var defaultValue sql.NullString
		if err := rows.Scan(&cid, &name, &dataType, &notNull, &defaultValue, &primaryKey); err != nil {
			return fmt.Errorf("read frontend application state schema: %w", err)
		}
		if name == "revision" {
			hasRevision = true
		}
	}
	if err := rows.Err(); err != nil {
		return fmt.Errorf("iterate frontend application state schema: %w", err)
	}
	if err := rows.Close(); err != nil {
		return fmt.Errorf("close frontend application state schema rows: %w", err)
	}
	if hasRevision {
		return nil
	}
	if _, err := db.Exec(`
		ALTER TABLE frontend_app_state
		ADD COLUMN revision INTEGER NOT NULL DEFAULT 1
	`); err != nil {
		return fmt.Errorf("add frontend application state revision: %w", err)
	}
	return nil
}

func (store *SQLiteStore) initializeScheduleVersions() error {
	_, err := store.db.Exec(`
		INSERT OR IGNORE INTO schedule_versions (filiere, semestre, groupe, version)
		SELECT DISTINCT filiere, semestre, groupe, 1 FROM schedule_sessions
	`)
	if err != nil {
		return fmt.Errorf("initialize schedule versions: %w", err)
	}
	return nil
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

func (store *SQLiteStore) LoadFrontendState() ([]byte, bool, error) {
	payload, _, found, err := store.LoadFrontendStateRevision()
	return payload, found, err
}

func (store *SQLiteStore) LoadFrontendStateRevision() ([]byte, int, bool, error) {
	var payload string
	var revision int
	err := store.db.QueryRow(
		`SELECT payload, revision FROM frontend_app_state WHERE id = 1`,
	).Scan(&payload, &revision)
	if err == sql.ErrNoRows {
		return nil, 0, false, nil
	}
	if err != nil {
		return nil, 0, false, fmt.Errorf("load frontend application state: %w", err)
	}
	return []byte(payload), revision, true, nil
}

func (store *SQLiteStore) SaveFrontendState(payload []byte) error {
	if len(payload) > frontendStateLimit {
		return fmt.Errorf("frontend application state exceeds the size limit")
	}
	if !json.Valid(payload) {
		return fmt.Errorf("frontend application state is not valid JSON")
	}
	_, err := store.db.Exec(`
		INSERT INTO frontend_app_state (id, payload, revision, updated_at)
		VALUES (1, ?, 1, datetime('now'))
		ON CONFLICT(id) DO UPDATE SET
			payload = excluded.payload,
			revision = frontend_app_state.revision + 1,
			updated_at = excluded.updated_at
	`, string(payload))
	if err != nil {
		return fmt.Errorf("save frontend application state: %w", err)
	}
	return nil
}

func (store *SQLiteStore) SaveFrontendStateAtRevision(
	payload []byte,
	expectedRevision int,
) (int, error) {
	if len(payload) > frontendStateLimit {
		return 0, fmt.Errorf("frontend application state exceeds the size limit")
	}
	if !json.Valid(payload) {
		return 0, fmt.Errorf("frontend application state is not valid JSON")
	}
	if expectedRevision < 0 {
		return 0, fmt.Errorf("frontend application state revision must not be negative")
	}

	tx, err := store.db.Begin()
	if err != nil {
		return 0, fmt.Errorf("begin frontend state update: %w", err)
	}
	defer tx.Rollback()

	if expectedRevision == 0 {
		result, err := tx.Exec(`
			INSERT INTO frontend_app_state (id, payload, revision, updated_at)
			VALUES (1, ?, 1, datetime('now'))
			ON CONFLICT(id) DO NOTHING
		`, string(payload))
		if err != nil {
			return 0, fmt.Errorf("create frontend application state: %w", err)
		}
		inserted, err := result.RowsAffected()
		if err != nil {
			return 0, fmt.Errorf("check frontend application state creation: %w", err)
		}
		if inserted != 1 {
			var currentRevision int
			if err := tx.QueryRow(
				`SELECT revision FROM frontend_app_state WHERE id = 1`,
			).Scan(&currentRevision); err != nil {
				return 0, fmt.Errorf("read frontend application state revision: %w", err)
			}
			return currentRevision, &FrontendStateRevisionConflictError{
				CurrentRevision: currentRevision,
			}
		}
		if err := tx.Commit(); err != nil {
			return 0, fmt.Errorf("commit frontend application state: %w", err)
		}
		return 1, nil
	}

	result, err := tx.Exec(`
		UPDATE frontend_app_state
		SET payload = ?, revision = revision + 1, updated_at = datetime('now')
		WHERE id = 1 AND revision = ?
	`, string(payload), expectedRevision)
	if err != nil {
		return 0, fmt.Errorf("update frontend application state: %w", err)
	}
	updated, err := result.RowsAffected()
	if err != nil {
		return 0, fmt.Errorf("check frontend application state update: %w", err)
	}
	if updated != 1 {
		var currentRevision int
		if err := tx.QueryRow(
			`SELECT revision FROM frontend_app_state WHERE id = 1`,
		).Scan(&currentRevision); err != nil {
			if err == sql.ErrNoRows {
				currentRevision = 0
			} else {
				return 0, fmt.Errorf("read frontend application state revision: %w", err)
			}
		}
		return currentRevision, &FrontendStateRevisionConflictError{
			CurrentRevision: currentRevision,
		}
	}
	if err := tx.Commit(); err != nil {
		return 0, fmt.Errorf("commit frontend application state: %w", err)
	}
	return expectedRevision + 1, nil
}

func (store *SQLiteStore) LoadAdminCredential() ([]byte, []byte, bool, error) {
	var salt, hash []byte
	err := store.db.QueryRow(
		`SELECT salt, hash FROM admin_credentials WHERE id = 1`,
	).Scan(&salt, &hash)
	if err == sql.ErrNoRows {
		return nil, nil, false, nil
	}
	if err != nil {
		return nil, nil, false, fmt.Errorf("load admin credential: %w", err)
	}
	return salt, hash, true, nil
}

func (store *SQLiteStore) SaveAdminCredential(salt, hash []byte) error {
	if len(salt) != 16 || len(hash) != sha256.Size {
		return fmt.Errorf("invalid admin credential hash")
	}
	_, err := store.db.Exec(`
		INSERT INTO admin_credentials (id, salt, hash)
		VALUES (1, ?, ?)
		ON CONFLICT(id) DO UPDATE SET salt = excluded.salt, hash = excluded.hash
	`, salt, hash)
	if err != nil {
		return fmt.Errorf("save admin credential: %w", err)
	}
	return nil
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
		INSERT OR IGNORE INTO schedule_versions (filiere, semestre, groupe, version)
		SELECT DISTINCT filiere, semestre, groupe, 1 FROM schedule_sessions
	`); err != nil {
		return fmt.Errorf("initialize SQLite schedule versions: %w", err)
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

func (store *SQLiteStore) ReplaceSelection(
	filiere, semestre, groupe string,
	sessions []Session,
	expectedVersion int,
) (int, error) {
	if filiere == "" || semestre == "" || groupe == "" {
		return 0, fmt.Errorf("filiere, semestre and groupe are required")
	}
	if len(sessions) == 0 {
		return 0, fmt.Errorf("a group must keep at least one schedule session")
	}
	if expectedVersion < 1 {
		return 0, fmt.Errorf("version must be at least 1")
	}

	tx, err := store.db.Begin()
	if err != nil {
		return 0, fmt.Errorf("begin SQLite schedule update: %w", err)
	}
	defer tx.Rollback()
	if _, err := tx.Exec(`
		INSERT OR IGNORE INTO schedule_versions (filiere, semestre, groupe, version)
		VALUES (?, ?, ?, 1)
	`, filiere, semestre, groupe); err != nil {
		return 0, fmt.Errorf("initialize group schedule version: %w", err)
	}
	var currentVersion int
	if err := tx.QueryRow(`
		SELECT version FROM schedule_versions
		WHERE filiere = ? AND semestre = ? AND groupe = ?
	`, filiere, semestre, groupe).Scan(&currentVersion); err != nil {
		return 0, fmt.Errorf("read group schedule version: %w", err)
	}
	if currentVersion != expectedVersion {
		return currentVersion, &ScheduleVersionConflictError{
			CurrentVersion: currentVersion,
		}
	}

	var maxID int
	if err := tx.QueryRow(`SELECT COALESCE(MAX(id), 0) FROM schedule_sessions`).Scan(&maxID); err != nil {
		return 0, fmt.Errorf("read next schedule ID: %w", err)
	}
	seenIDs := make(map[int]struct{}, len(sessions))
	for index := range sessions {
		session := &sessions[index]
		session.Filiere = filiere
		session.Semestre = semestre
		session.Groupe = groupe
		if err := validateSession(*session); err != nil {
			return 0, fmt.Errorf("session %d: %w", index+1, err)
		}
		if session.ID == 0 {
			maxID++
			session.ID = maxID
		} else {
			if _, duplicate := seenIDs[session.ID]; duplicate {
				return 0, fmt.Errorf("duplicate session ID %d", session.ID)
			}
			var ownerFiliere, ownerSemestre, ownerGroupe string
			err := tx.QueryRow(
				`SELECT filiere, semestre, groupe FROM schedule_sessions WHERE id = ?`,
				session.ID,
			).Scan(&ownerFiliere, &ownerSemestre, &ownerGroupe)
			if err != nil && err != sql.ErrNoRows {
				return 0, fmt.Errorf("check session ID %d: %w", session.ID, err)
			}
			if err == nil && (ownerFiliere != filiere || ownerSemestre != semestre || ownerGroupe != groupe) {
				return 0, fmt.Errorf("session ID %d belongs to another group", session.ID)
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
		return 0, fmt.Errorf("replace old group schedule: %w", err)
	}
	statement, err := tx.Prepare(`
		INSERT INTO schedule_sessions (
			id, filiere, semestre, groupe, jour, type, matiere, enseignant,
			horaire, salle, ancienne_salle, date
		) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
	`)
	if err != nil {
		return 0, fmt.Errorf("prepare SQLite schedule update: %w", err)
	}
	defer statement.Close()
	for _, session := range sessions {
		if _, err := statement.Exec(
			session.ID, session.Filiere, session.Semestre, session.Groupe,
			session.Jour, session.Type, session.Matiere, session.Enseignant,
			session.Horaire, session.Salle, session.AncienneSalle, session.Date,
		); err != nil {
			return 0, fmt.Errorf("save session %d: %w", session.ID, err)
		}
	}
	result, err := tx.Exec(`
		UPDATE schedule_versions SET version = version + 1
		WHERE filiere = ? AND semestre = ? AND groupe = ? AND version = ?
	`, filiere, semestre, groupe, expectedVersion)
	if err != nil {
		return 0, fmt.Errorf("advance group schedule version: %w", err)
	}
	updated, err := result.RowsAffected()
	if err != nil {
		return 0, fmt.Errorf("check group schedule version update: %w", err)
	}
	if updated != 1 {
		var actualVersion int
		if err := tx.QueryRow(`
			SELECT version FROM schedule_versions
			WHERE filiere = ? AND semestre = ? AND groupe = ?
		`, filiere, semestre, groupe).Scan(&actualVersion); err != nil {
			return 0, fmt.Errorf("read conflicting group schedule version: %w", err)
		}
		return actualVersion, &ScheduleVersionConflictError{
			CurrentVersion: actualVersion,
		}
	}
	if _, err := tx.Exec(`
		INSERT INTO cache_metadata (key, value)
		VALUES ('synced_at', datetime('now'))
		ON CONFLICT(key) DO UPDATE SET value = excluded.value
	`); err != nil {
		return 0, fmt.Errorf("update SQLite schedule timestamp: %w", err)
	}
	if err := tx.Commit(); err != nil {
		return 0, fmt.Errorf("commit SQLite schedule update: %w", err)
	}
	return expectedVersion + 1, nil
}

func (store *SQLiteStore) SelectionVersion(
	filiere, semestre, groupe string,
) (int, error) {
	var version int
	err := store.db.QueryRow(`
		SELECT version FROM schedule_versions
		WHERE filiere = ? AND semestre = ? AND groupe = ?
	`, filiere, semestre, groupe).Scan(&version)
	if err == sql.ErrNoRows {
		return 1, nil
	}
	if err != nil {
		return 0, fmt.Errorf("read group schedule version: %w", err)
	}
	return version, nil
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
