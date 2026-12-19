package main

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"time"

	_ "modernc.org/sqlite"
)

type store struct {
	db *sql.DB
}

type selection struct {
	Filiere  string `json:"filiere"`
	Semestre string `json:"semestre"`
	Groupe   string `json:"groupe"`
}

type session struct {
	ID            int64      `json:"id,omitempty"`
	Jour          int        `json:"jour"`
	Type          string     `json:"type"`
	Matiere       string     `json:"matiere"`
	Enseignant    string     `json:"enseignant"`
	Horaire       string     `json:"horaire"`
	Salle         string     `json:"salle"`
	AncienneSalle string     `json:"ancienneSalle,omitempty"`
	Annulee       bool       `json:"annulee,omitempty"`
	Estimee       bool       `json:"estimee,omitempty"`
	Date          *time.Time `json:"date,omitempty"`
	// Status est dérivé : cancelled, room_changed ou scheduled.
	Status string `json:"status"`
}

// Valeurs possibles de session.Status.
const (
	statusScheduled   = "scheduled"
	statusRoomChanged = "room_changed"
	statusCancelled   = "cancelled"
)

func sessionStatus(item session) string {
	switch {
	case item.Annulee:
		return statusCancelled
	case item.AncienneSalle != "":
		return statusRoomChanged
	default:
		return statusScheduled
	}
}

type schedule struct {
	selection
	Sessions  []session `json:"seances"`
	UpdatedAt *string   `json:"updatedAt"`
}

func openStore(path string) (*store, error) {
	if path == "" {
		return nil, errors.New("database path is empty")
	}
	if path != ":memory:" {
		if err := os.MkdirAll(filepath.Dir(path), 0o750); err != nil {
			return nil, fmt.Errorf("create database directory: %w", err)
		}
	}
	db, err := sql.Open("sqlite", path)
	if err != nil {
		return nil, fmt.Errorf("open SQLite database: %w", err)
	}
	db.SetMaxOpenConns(1)
	if err := db.Ping(); err != nil {
		db.Close()
		return nil, fmt.Errorf("connect to SQLite database: %w", err)
	}
	if _, err := db.Exec("PRAGMA foreign_keys = ON"); err != nil {
		db.Close()
		return nil, fmt.Errorf("enable SQLite foreign keys: %w", err)
	}
	if err := migrate(db); err != nil {
		db.Close()
		return nil, err
	}
	return &store{db: db}, nil
}

func (s *store) close() error {
	return s.db.Close()
}

func migrate(db *sql.DB) error {
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	tx, err := db.BeginTx(ctx, nil)
	if err != nil {
		return fmt.Errorf("begin database migration: %w", err)
	}
	defer tx.Rollback()
	var currentVersion int
	if err := tx.QueryRowContext(ctx, "PRAGMA user_version").Scan(&currentVersion); err != nil {
		return fmt.Errorf("read database migration version: %w", err)
	}
	if currentVersion > 1 {
		return fmt.Errorf("database schema version %d is newer than supported version 1", currentVersion)
	}

	statements := []string{
		`CREATE TABLE IF NOT EXISTS catalogue (
			filiere TEXT NOT NULL,
			semestre TEXT NOT NULL,
			groupe TEXT NOT NULL,
			PRIMARY KEY (filiere, semestre, groupe)
		)`,
		`CREATE TABLE IF NOT EXISTS schedules (
			filiere TEXT NOT NULL,
			semestre TEXT NOT NULL,
			groupe TEXT NOT NULL,
			updated_at TEXT NOT NULL DEFAULT '',
			PRIMARY KEY (filiere, semestre, groupe)
		)`,
		`CREATE TABLE IF NOT EXISTS schedule_sessions (
			id INTEGER PRIMARY KEY AUTOINCREMENT,
			filiere TEXT NOT NULL,
			semestre TEXT NOT NULL,
			groupe TEXT NOT NULL,
			jour INTEGER NOT NULL,
			type TEXT NOT NULL,
			matiere TEXT NOT NULL,
			enseignant TEXT NOT NULL,
			horaire TEXT NOT NULL,
			salle TEXT NOT NULL,
			ancienne_salle TEXT NOT NULL DEFAULT '',
			annulee INTEGER NOT NULL DEFAULT 0,
			estimee INTEGER NOT NULL DEFAULT 0,
			date TEXT,
			FOREIGN KEY (filiere, semestre, groupe)
				REFERENCES schedules (filiere, semestre, groupe) ON DELETE CASCADE
		)`,
		`CREATE TABLE IF NOT EXISTS admin_accounts (
			username TEXT PRIMARY KEY,
			password_hash TEXT NOT NULL,
			created_at TEXT NOT NULL
		)`,
		`CREATE TABLE IF NOT EXISTS admin_audit (
			id INTEGER PRIMARY KEY AUTOINCREMENT,
			username TEXT NOT NULL,
			action TEXT NOT NULL,
			occurred_at TEXT NOT NULL
		)`,
	}
	for _, statement := range statements {
		if _, err := tx.ExecContext(ctx, statement); err != nil {
			return fmt.Errorf("apply database migration: %w", err)
		}
	}
	if err := ensureColumn(ctx, tx, "schedules", "updated_at", "TEXT NOT NULL DEFAULT ''"); err != nil {
		return err
	}
	if _, err := tx.ExecContext(ctx, `
		INSERT OR IGNORE INTO catalogue (filiere, semestre, groupe)
		SELECT filiere, semestre, groupe FROM schedules
	`); err != nil {
		return fmt.Errorf("migrate existing schedule catalogue: %w", err)
	}
	if currentVersion < 1 {
		if _, err := tx.ExecContext(ctx, `PRAGMA user_version = 1`); err != nil {
			return fmt.Errorf("record database migration version: %w", err)
		}
	}
	if err := tx.Commit(); err != nil {
		return fmt.Errorf("commit database migration: %w", err)
	}
	return nil
}

func ensureColumn(ctx context.Context, tx *sql.Tx, table, column, definition string) error {
	rows, err := tx.QueryContext(ctx, "PRAGMA table_info("+table+")")
	if err != nil {
		return fmt.Errorf("inspect %s schema: %w", table, err)
	}
	defer rows.Close()
	for rows.Next() {
		var cid, notNull, primaryKey int
		var name, dataType string
		var defaultValue sql.NullString
		if err := rows.Scan(&cid, &name, &dataType, &notNull, &defaultValue, &primaryKey); err != nil {
			return fmt.Errorf("read %s schema: %w", table, err)
		}
		if name == column {
			return nil
		}
	}
	if err := rows.Err(); err != nil {
		return fmt.Errorf("read %s schema: %w", table, err)
	}
	if _, err := tx.ExecContext(ctx, "ALTER TABLE "+table+" ADD COLUMN "+column+" "+definition); err != nil {
		return fmt.Errorf("add %s.%s column: %w", table, column, err)
	}
	return nil
}

func (s *store) catalog(ctx context.Context) ([]selection, error) {
	rows, err := s.db.QueryContext(ctx, `
		SELECT filiere, semestre, groupe
		FROM catalogue
		ORDER BY filiere, semestre, groupe
	`)
	if err != nil {
		return nil, fmt.Errorf("read catalogue: %w", err)
	}
	defer rows.Close()
	result := make([]selection, 0)
	for rows.Next() {
		var item selection
		if err := rows.Scan(&item.Filiere, &item.Semestre, &item.Groupe); err != nil {
			return nil, fmt.Errorf("read catalogue entry: %w", err)
		}
		result = append(result, item)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("read catalogue: %w", err)
	}
	return result, nil
}

func (s *store) getSchedule(ctx context.Context, selected selection) (schedule, error) {
	result := schedule{selection: selected, Sessions: []session{}}
	var updatedAt string
	err := s.db.QueryRowContext(ctx, `
		SELECT updated_at FROM schedules
		WHERE filiere = ? AND semestre = ? AND groupe = ?
	`, selected.Filiere, selected.Semestre, selected.Groupe).Scan(&updatedAt)
	if err != nil && !errors.Is(err, sql.ErrNoRows) {
		return schedule{}, fmt.Errorf("read schedule metadata: %w", err)
	}
	if err == nil && updatedAt != "" {
		result.UpdatedAt = &updatedAt
	}

	rows, err := s.db.QueryContext(ctx, `
		SELECT id, jour, type, matiere, enseignant, horaire, salle,
			ancienne_salle, annulee, estimee, date
		FROM schedule_sessions
		WHERE filiere = ? AND semestre = ? AND groupe = ?
		ORDER BY jour, horaire, id
	`, selected.Filiere, selected.Semestre, selected.Groupe)
	if err != nil {
		return schedule{}, fmt.Errorf("read schedule sessions: %w", err)
	}
	defer rows.Close()
	for rows.Next() {
		var item session
		var ancienneSalle string
		var annulee, estimee int
		var date sql.NullString
		if err := rows.Scan(&item.ID, &item.Jour, &item.Type, &item.Matiere, &item.Enseignant, &item.Horaire, &item.Salle, &ancienneSalle, &annulee, &estimee, &date); err != nil {
			return schedule{}, fmt.Errorf("read schedule session: %w", err)
		}
		item.AncienneSalle = ancienneSalle
		item.Annulee = annulee == 1
		item.Estimee = estimee == 1
		item.Status = sessionStatus(item)
		if date.Valid {
			parsed, err := time.Parse(time.RFC3339Nano, date.String)
			if err != nil {
				return schedule{}, fmt.Errorf("parse schedule session date: %w", err)
			}
			item.Date = &parsed
		}
		result.Sessions = append(result.Sessions, item)
	}
	if err := rows.Err(); err != nil {
		return schedule{}, fmt.Errorf("read schedule sessions: %w", err)
	}
	return result, nil
}

// errStaleSchedule indique que le planning a changé depuis la lecture du client.
var errStaleSchedule = errors.New("schedule was modified since it was read")

func (s *store) saveSchedule(ctx context.Context, selected selection, sessions []session, actor string) (string, error) {
	return s.saveScheduleIfCurrent(ctx, selected, sessions, actor, nil)
}

// saveScheduleIfCurrent enregistre le planning. Si expected n'est pas nil, la
// version courante (updated_at) doit lui être égale, sinon errStaleSchedule.
func (s *store) saveScheduleIfCurrent(ctx context.Context, selected selection, sessions []session, actor string, expected *string) (string, error) {
	updatedAt := time.Now().UTC().Format(time.RFC3339Nano)
	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return "", fmt.Errorf("begin schedule update: %w", err)
	}
	defer tx.Rollback()
	if err := saveScheduleTx(ctx, tx, selected, sessions, actor, expected, updatedAt); err != nil {
		return "", err
	}
	if err := tx.Commit(); err != nil {
		return "", fmt.Errorf("commit schedule update: %w", err)
	}
	return updatedAt, nil
}

func saveScheduleTx(ctx context.Context, tx *sql.Tx, selected selection, sessions []session, actor string, expected *string, updatedAt string) error {
	if expected != nil {
		var current string
		err := tx.QueryRowContext(ctx, `
			SELECT updated_at FROM schedules
			WHERE filiere = ? AND semestre = ? AND groupe = ?
		`, selected.Filiere, selected.Semestre, selected.Groupe).Scan(&current)
		if err != nil && !errors.Is(err, sql.ErrNoRows) {
			return fmt.Errorf("read schedule version: %w", err)
		}
		if current != *expected {
			return errStaleSchedule
		}
	}
	if _, err := tx.ExecContext(ctx, `
		INSERT INTO schedules (filiere, semestre, groupe, updated_at)
		VALUES (?, ?, ?, ?)
		ON CONFLICT (filiere, semestre, groupe)
		DO UPDATE SET updated_at = excluded.updated_at
	`, selected.Filiere, selected.Semestre, selected.Groupe, updatedAt); err != nil {
		return fmt.Errorf("save schedule metadata: %w", err)
	}
	if _, err := tx.ExecContext(ctx, `
		INSERT OR IGNORE INTO catalogue (filiere, semestre, groupe)
		VALUES (?, ?, ?)
	`, selected.Filiere, selected.Semestre, selected.Groupe); err != nil {
		return fmt.Errorf("save catalogue entry: %w", err)
	}
	if _, err := tx.ExecContext(ctx, `
		DELETE FROM schedule_sessions
		WHERE filiere = ? AND semestre = ? AND groupe = ?
	`, selected.Filiere, selected.Semestre, selected.Groupe); err != nil {
		return fmt.Errorf("replace schedule sessions: %w", err)
	}
	for _, item := range sessions {
		var date any
		if item.Date != nil {
			date = item.Date.UTC().Format(time.RFC3339Nano)
		}
		if _, err := tx.ExecContext(ctx, `
			INSERT INTO schedule_sessions (
				filiere, semestre, groupe, jour, type, matiere, enseignant,
				horaire, salle, ancienne_salle, annulee, estimee, date
			) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		`, selected.Filiere, selected.Semestre, selected.Groupe, item.Jour,
			item.Type, item.Matiere, item.Enseignant, item.Horaire, item.Salle,
			item.AncienneSalle, item.Annulee, item.Estimee, date); err != nil {
			return fmt.Errorf("save schedule session: %w", err)
		}
	}
	if actor != "" {
		if _, err := tx.ExecContext(ctx, `
			INSERT INTO admin_audit (username, action, occurred_at)
			VALUES (?, 'schedule.updated', ?)
		`, actor, updatedAt); err != nil {
			return fmt.Errorf("audit schedule update: %w", err)
		}
	}
	return nil
}

// schedulesUpdatedSince retourne les plannings modifiés strictement après since.
func (s *store) schedulesUpdatedSince(ctx context.Context, since time.Time) ([]schedule, error) {
	changed, err := s.changedSelections(ctx, since)
	if err != nil {
		return nil, err
	}
	result := make([]schedule, 0, len(changed))
	for _, item := range changed {
		current, err := s.getSchedule(ctx, item)
		if err != nil {
			return nil, err
		}
		result = append(result, current)
	}
	return result, nil
}

func (s *store) changedSelections(ctx context.Context, since time.Time) ([]selection, error) {
	rows, err := s.db.QueryContext(ctx, `
		SELECT filiere, semestre, groupe, updated_at
		FROM schedules
		WHERE updated_at != ''
		ORDER BY filiere, semestre, groupe
	`)
	if err != nil {
		return nil, fmt.Errorf("read schedule versions: %w", err)
	}
	defer rows.Close()
	changed := make([]selection, 0)
	for rows.Next() {
		var item selection
		var updatedAt string
		if err := rows.Scan(&item.Filiere, &item.Semestre, &item.Groupe, &updatedAt); err != nil {
			return nil, fmt.Errorf("read schedule version: %w", err)
		}
		parsed, err := time.Parse(time.RFC3339Nano, updatedAt)
		if err != nil {
			return nil, fmt.Errorf("parse schedule version: %w", err)
		}
		if parsed.After(since) {
			changed = append(changed, item)
		}
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("read schedule versions: %w", err)
	}
	return changed, nil
}

func (s *store) ensureAdminAccount(ctx context.Context, username, password string) error {
	if username == "" {
		return nil
	}
	if len([]rune(username)) > 64 || strings.TrimSpace(username) != username ||
		len(password) < 12 || len(password) > 72 {
		return errors.New("bootstrap admin credentials do not meet the length requirements")
	}
	hash, err := hashPassword(password)
	if err != nil {
		return fmt.Errorf("hash bootstrap admin password: %w", err)
	}
	if _, err := s.db.ExecContext(ctx, `
		INSERT OR IGNORE INTO admin_accounts (username, password_hash, created_at)
		VALUES (?, ?, ?)
	`, username, hash, time.Now().UTC().Format(time.RFC3339Nano)); err != nil {
		return fmt.Errorf("create bootstrap admin account: %w", err)
	}
	return nil
}

func (s *store) adminPasswordHash(ctx context.Context, username string) (string, error) {
	var hash string
	err := s.db.QueryRowContext(ctx, `
		SELECT password_hash FROM admin_accounts WHERE username = ?
	`, username).Scan(&hash)
	if err != nil {
		return "", err
	}
	return hash, nil
}

func (s *store) recordAudit(ctx context.Context, username, action string) error {
	if _, err := s.db.ExecContext(ctx, `
		INSERT INTO admin_audit (username, action, occurred_at) VALUES (?, ?, ?)
	`, username, action, time.Now().UTC().Format(time.RFC3339Nano)); err != nil {
		return fmt.Errorf("write admin audit entry: %w", err)
	}
	return nil
}
