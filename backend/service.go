package main

import (
	"context"
	"errors"
	"fmt"
	"sync"
)

type ScheduleService struct {
	store *SQLiteStore
	mu    sync.Mutex
}

type ScheduleVersionConflictError struct {
	CurrentVersion int
}

func (err *ScheduleVersionConflictError) Error() string {
	return fmt.Sprintf("schedule version conflict: current version is %d", err.CurrentVersion)
}

func NewScheduleService(store *SQLiteStore) *ScheduleService {
	return &ScheduleService{store: store}
}

func (service *ScheduleService) Sessions(_ context.Context) ([]Session, bool, error) {
	service.mu.Lock()
	defer service.mu.Unlock()

	sessions, err := service.store.Sessions()
	if err != nil {
		return nil, false, err
	}
	if len(sessions) == 0 {
		return nil, false, fmt.Errorf("SQLite schedule database is empty")
	}
	return sessions, false, nil
}

func (service *ScheduleService) ReplaceSelection(
	filiere, semestre, groupe string,
	sessions []Session,
	expectedVersion int,
) (int, error) {
	service.mu.Lock()
	defer service.mu.Unlock()
	return service.store.ReplaceSelection(
		filiere,
		semestre,
		groupe,
		sessions,
		expectedVersion,
	)
}

func (service *ScheduleService) SelectionVersion(
	filiere, semestre, groupe string,
) (int, error) {
	return service.store.SelectionVersion(filiere, semestre, groupe)
}

func isScheduleVersionConflict(err error) (*ScheduleVersionConflictError, bool) {
	var conflict *ScheduleVersionConflictError
	if !errors.As(err, &conflict) {
		return nil, false
	}
	return conflict, true
}
