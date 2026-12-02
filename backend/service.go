package main

import (
	"context"
	"fmt"
	"sync"
	"time"
)

const refreshInterval = 30 * time.Second

type ScheduleService struct {
	source      ScheduleSource
	store       *SQLiteStore
	mu          sync.Mutex
	nextRefresh time.Time
	stale       bool
}

func NewScheduleService(source ScheduleSource, store *SQLiteStore) *ScheduleService {
	return &ScheduleService{source: source, store: store}
}

func (service *ScheduleService) Sessions(ctx context.Context) ([]Session, bool, error) {
	service.mu.Lock()
	defer service.mu.Unlock()

	if service.source == nil {
		sessions, err := service.store.Sessions()
		if err != nil {
			return nil, false, err
		}
		if len(sessions) == 0 {
			return nil, false, fmt.Errorf("SQLite schedule database is empty")
		}
		return sessions, false, nil
	}

	if time.Now().Before(service.nextRefresh) {
		cached, err := service.store.Sessions()
		if err != nil {
			return nil, false, err
		}
		if len(cached) == 0 {
			return nil, false, fmt.Errorf("SQLite schedule cache is empty")
		}
		return cached, service.stale, nil
	}

	sourceContext, cancel := context.WithTimeout(ctx, 10*time.Second)
	defer cancel()
	sessions, sourceErr := service.source.ReadSessions(sourceContext)
	service.nextRefresh = time.Now().Add(refreshInterval)
	if sourceErr == nil {
		if err := service.store.ReplaceSessions(sessions); err != nil {
			service.nextRefresh = time.Time{}
			service.stale = true
			return nil, false, err
		}
		service.stale = false
		return sessions, false, nil
	}

	cached, cacheErr := service.store.Sessions()
	if cacheErr != nil {
		return nil, false, fmt.Errorf("Google Sheets is unavailable (%v); SQLite cache failed: %w", sourceErr, cacheErr)
	}
	if len(cached) == 0 {
		return nil, false, fmt.Errorf("Google Sheets is unavailable and no cached schedule exists: %w", sourceErr)
	}
	service.stale = true
	return cached, true, nil
}

func (service *ScheduleService) ReplaceSelection(
	filiere, semestre, groupe string,
	sessions []Session,
) error {
	service.mu.Lock()
	defer service.mu.Unlock()
	return service.store.ReplaceSelection(filiere, semestre, groupe, sessions)
}
