package main

import (
	"fmt"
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
