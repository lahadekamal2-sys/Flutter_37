package main

import (
	"bytes"
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"crypto/subtle"
	"encoding/binary"
	"encoding/json"
	"fmt"
	"io"
	"strings"
)

const (
	frontendStateVersion = 3
	frontendStateLimit   = 4 << 20
	adminCodeMinLength   = 16
	adminHashIterations  = 120000
)

type FrontendAppState struct {
	Version        int               `json:"version"`
	Filieres       []json.RawMessage `json:"filieres"`
	Semestres      []string          `json:"semestres"`
	Groupes        []string          `json:"groupes"`
	Rooms          []json.RawMessage `json:"rooms"`
	ServerSessions []json.RawMessage `json:"serverSessions"`
	Alerts         []json.RawMessage `json:"alerts"`
	AuditLogs      []json.RawMessage `json:"auditLogs,omitempty"`
}

type FrontendStateStore interface {
	LoadFrontendState() ([]byte, bool, error)
	LoadFrontendStateRevision() (payload []byte, revision int, found bool, err error)
	SaveFrontendState([]byte) error
	SaveFrontendStateAtRevision(payload []byte, expectedRevision int) (int, error)
	LoadAdminCredential() (salt, hash []byte, found bool, err error)
	SaveAdminCredential(salt, hash []byte) error
}

type FrontendStateRevisionConflictError struct {
	CurrentRevision int
}

func (err *FrontendStateRevisionConflictError) Error() string {
	return fmt.Sprintf(
		"application state revision conflict: current revision is %d",
		err.CurrentRevision,
	)
}

func decodeFrontendAppState(raw []byte) (FrontendAppState, error) {
	if len(raw) > frontendStateLimit {
		return FrontendAppState{}, fmt.Errorf("application state exceeds the size limit")
	}

	decoder := json.NewDecoder(bytes.NewReader(raw))
	decoder.DisallowUnknownFields()
	var state FrontendAppState
	if err := decoder.Decode(&state); err != nil {
		return FrontendAppState{}, fmt.Errorf("invalid application state: %w", err)
	}
	if err := decoder.Decode(&struct{}{}); err != io.EOF {
		return FrontendAppState{}, fmt.Errorf("application state must contain one JSON value")
	}
	if state.Version != frontendStateVersion {
		return FrontendAppState{}, fmt.Errorf("unsupported application state version")
	}
	if state.Filieres == nil || state.Semestres == nil || state.Groupes == nil ||
		state.Rooms == nil || state.ServerSessions == nil || state.Alerts == nil ||
		state.AuditLogs == nil {
		return FrontendAppState{}, fmt.Errorf("application state is missing a required collection")
	}
	if len(state.Filieres) == 0 || len(state.Semestres) == 0 ||
		len(state.Groupes) == 0 || len(state.Rooms) == 0 {
		return FrontendAppState{}, fmt.Errorf("catalog and room collections must not be empty")
	}
	if err := validateFrontendObjects("filiere", state.Filieres, "code", "nameFr"); err != nil {
		return FrontendAppState{}, err
	}
	if err := validateFrontendObjects("room", state.Rooms, "id", "name"); err != nil {
		return FrontendAppState{}, err
	}
	if err := validateFrontendObjects("session", state.ServerSessions,
		"id", "filiere", "semestre", "groupe", "moduleCode", "moduleFr",
		"type", "teacher", "roomId"); err != nil {
		return FrontendAppState{}, err
	}
	for index, rawSession := range state.ServerSessions {
		var session struct {
			DayIndex  int     `json:"dayIndex"`
			StartHour float64 `json:"startHour"`
			EndHour   float64 `json:"endHour"`
		}
		if err := json.Unmarshal(rawSession, &session); err != nil ||
			session.DayIndex < 0 || session.DayIndex > 5 ||
			session.StartHour < 0 || session.EndHour <= session.StartHour ||
			session.EndHour > 24 {
			return FrontendAppState{}, fmt.Errorf("session %d has invalid day or time", index+1)
		}
	}
	if err := validateFrontendObjects("alert", state.Alerts, "id", "titleFr", "detailFr"); err != nil {
		return FrontendAppState{}, err
	}
	if err := validateFrontendObjects("audit entry", state.AuditLogs, "id", "actionFr"); err != nil {
		return FrontendAppState{}, err
	}
	for _, value := range append(append([]string{}, state.Semestres...), state.Groupes...) {
		if strings.TrimSpace(value) == "" {
			return FrontendAppState{}, fmt.Errorf("catalog values must not be empty")
		}
	}
	return state, nil
}

func validateFrontendObjects(label string, values []json.RawMessage, required ...string) error {
	for index, raw := range values {
		var item map[string]json.RawMessage
		if err := json.Unmarshal(raw, &item); err != nil || item == nil {
			return fmt.Errorf("%s %d must be an object", label, index+1)
		}
		for _, field := range required {
			var value string
			if err := json.Unmarshal(item[field], &value); err != nil || strings.TrimSpace(value) == "" {
				return fmt.Errorf("%s %d is missing %s", label, index+1, field)
			}
		}
	}
	return nil
}

func publicFrontendState(state FrontendAppState) FrontendAppState {
	state.AuditLogs = nil
	return state
}

func newAdminCredential(code string) (salt, hash []byte, err error) {
	if len(strings.TrimSpace(code)) < adminCodeMinLength {
		return nil, nil, fmt.Errorf("admin code must contain at least %d characters", adminCodeMinLength)
	}
	salt = make([]byte, 16)
	if _, err := rand.Read(salt); err != nil {
		return nil, nil, fmt.Errorf("generate admin credential salt: %w", err)
	}
	return salt, deriveAdminCodeHash(code, salt), nil
}

func deriveAdminCodeHash(code string, salt []byte) []byte {
	mac := hmac.New(sha256.New, []byte(code))
	mac.Write(salt)
	var block [4]byte
	binary.BigEndian.PutUint32(block[:], 1)
	mac.Write(block[:])
	u := mac.Sum(nil)
	result := append([]byte(nil), u...)
	for iteration := 1; iteration < adminHashIterations; iteration++ {
		mac = hmac.New(sha256.New, []byte(code))
		mac.Write(u)
		u = mac.Sum(nil)
		for index := range result {
			result[index] ^= u[index]
		}
	}
	return result
}

func verifyAdminCode(code string, salt, hash []byte) bool {
	if len(salt) == 0 || len(hash) == 0 {
		return false
	}
	candidate := deriveAdminCodeHash(code, salt)
	return subtle.ConstantTimeCompare(candidate, hash) == 1
}
