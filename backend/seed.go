package main

import (
	_ "embed"
	"encoding/json"
	"fmt"
)

//go:embed data/schedules.json
var initialSchedule []byte

func seedSQLiteStore(store *SQLiteStore) error {
	var sessions []Session
	if err := json.Unmarshal(initialSchedule, &sessions); err != nil {
		return fmt.Errorf("decode initial schedule dataset: %w", err)
	}
	for index, session := range sessions {
		if err := validateSession(session); err != nil {
			return fmt.Errorf("initial schedule row %d: %w", index+1, err)
		}
	}
	if err := store.SeedSessions(sessions); err != nil {
		return fmt.Errorf("initialize schedule data: %w", err)
	}
	return nil
}
