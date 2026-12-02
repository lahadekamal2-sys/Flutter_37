package main

import (
	"fmt"
	"strconv"
	"strings"
	"time"
)

type Session struct {
	ID            int    `json:"id"`
	Filiere       string `json:"filiere"`
	Semestre      string `json:"semestre"`
	Groupe        string `json:"groupe"`
	Type          string `json:"type"`
	Matiere       string `json:"matiere"`
	Enseignant    string `json:"enseignant"`
	Horaire       string `json:"horaire"`
	Salle         string `json:"salle"`
	AncienneSalle string `json:"ancienneSalle,omitempty"`
	Jour          int    `json:"jour"`
	Date          string `json:"date,omitempty"`
}

var requiredSheetColumns = []string{
	"id", "filiere", "semestre", "groupe", "jour", "type",
	"matiere", "enseignant", "debut", "fin", "salle",
	"anciennesalle", "date",
}

func parseSheetRows(values [][]interface{}) ([]Session, error) {
	if len(values) < 1 {
		return nil, fmt.Errorf("Google Sheet is empty; expected a header row")
	}

	columns := make(map[string]int, len(values[0]))
	for index, cell := range values[0] {
		columns[strings.ToLower(strings.TrimSpace(cellString(cell)))] = index
	}
	for _, column := range requiredSheetColumns {
		if _, ok := columns[column]; !ok {
			return nil, fmt.Errorf("Google Sheet is missing the %q column", column)
		}
	}

	sessions := make([]Session, 0, len(values)-1)
	seenIDs := make(map[int]struct{}, len(values)-1)
	for rowIndex, row := range values[1:] {
		if isEmptyRow(row) {
			continue
		}
		cell := func(name string) string {
			index := columns[name]
			if index >= len(row) {
				return ""
			}
			return strings.TrimSpace(cellString(row[index]))
		}
		rowNumber := rowIndex + 2
		id, err := strconv.Atoi(cell("id"))
		if err != nil || id < 1 {
			return nil, fmt.Errorf("row %d: id must be a positive integer", rowNumber)
		}
		if _, exists := seenIDs[id]; exists {
			return nil, fmt.Errorf("row %d: duplicate id %d", rowNumber, id)
		}
		seenIDs[id] = struct{}{}

		day, err := strconv.Atoi(cell("jour"))
		if err != nil || day < 0 || day > 5 {
			return nil, fmt.Errorf("row %d: jour must be an integer from 0 (Monday) to 5 (Saturday)", rowNumber)
		}
		start, err := time.Parse("15:04", cell("debut"))
		if err != nil {
			return nil, fmt.Errorf("row %d: debut must use HH:MM format", rowNumber)
		}
		end, err := time.Parse("15:04", cell("fin"))
		if err != nil || !end.After(start) {
			return nil, fmt.Errorf("row %d: fin must use HH:MM format and be later than debut", rowNumber)
		}

		session := Session{
			ID:            id,
			Filiere:       cell("filiere"),
			Semestre:      cell("semestre"),
			Groupe:        cell("groupe"),
			Jour:          day,
			Type:          cell("type"),
			Matiere:       cell("matiere"),
			Enseignant:    cell("enseignant"),
			Horaire:       start.Format("15:04") + " - " + end.Format("15:04"),
			Salle:         cell("salle"),
			AncienneSalle: cell("anciennesalle"),
			Date:          cell("date"),
		}
		if session.Filiere == "" || session.Semestre == "" || session.Groupe == "" ||
			session.Type == "" || session.Matiere == "" || session.Enseignant == "" ||
			session.Salle == "" {
			return nil, fmt.Errorf("row %d: filiere, semestre, groupe, type, matiere, enseignant and salle are required", rowNumber)
		}
		if session.Date != "" {
			return nil, fmt.Errorf("row %d: date-specific sessions are not supported yet; leave date blank", rowNumber)
		}
		sessions = append(sessions, session)
	}
	if len(sessions) == 0 {
		return nil, fmt.Errorf("Google Sheet has no schedule rows")
	}
	return sessions, nil
}

func cellString(value interface{}) string {
	if value == nil {
		return ""
	}
	return fmt.Sprint(value)
}

func isEmptyRow(row []interface{}) bool {
	for _, value := range row {
		if strings.TrimSpace(cellString(value)) != "" {
			return false
		}
	}
	return true
}

func validateSession(session Session) error {
	if session.ID < 0 {
		return fmt.Errorf("id must not be negative")
	}
	if session.Filiere == "" || session.Semestre == "" || session.Groupe == "" ||
		session.Type == "" || session.Matiere == "" || session.Enseignant == "" ||
		session.Salle == "" {
		return fmt.Errorf("filiere, semestre, groupe, type, matiere, enseignant and salle are required")
	}
	if session.Jour < 0 || session.Jour > 5 {
		return fmt.Errorf("jour must be between 0 (Monday) and 5 (Saturday)")
	}
	if session.Date != "" {
		return fmt.Errorf("date-specific sessions are not supported")
	}
	hours := strings.Split(session.Horaire, " - ")
	if len(hours) != 2 {
		return fmt.Errorf("horaire must use HH:MM - HH:MM format")
	}
	start, err := time.Parse("15:04", hours[0])
	if err != nil {
		return fmt.Errorf("horaire start must use HH:MM format")
	}
	end, err := time.Parse("15:04", hours[1])
	if err != nil || !end.After(start) {
		return fmt.Errorf("horaire end must use HH:MM format and be later than start")
	}
	return nil
}
