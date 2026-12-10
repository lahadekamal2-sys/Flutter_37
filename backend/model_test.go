package main

import "testing"

func TestValidateSessionAllowsSaturday(t *testing.T) {
	session := Session{
		Filiere: "IA", Semestre: "S1", Groupe: "Tous", Jour: 5,
		Type: "Cours", Matiere: "Langue", Enseignant: "Prof",
		Horaire: "08:00 - 10:00", Salle: "Amphi A",
	}
	if err := validateSession(session); err != nil {
		t.Fatalf("validateSession rejected Saturday: %v", err)
	}
}

func TestValidateSessionRejectsInvalidData(t *testing.T) {
	tests := []struct {
		name    string
		session Session
	}{
		{
			name: "invalid time",
			session: Session{
				Filiere: "IA", Semestre: "S5", Groupe: "G1", Jour: 0,
				Type: "CM", Matiere: "Math", Enseignant: "Prof",
				Horaire: "later - 10:00", Salle: "A",
			},
		},
		{
			name: "invalid day",
			session: Session{
				Filiere: "IA", Semestre: "S5", Groupe: "G1", Jour: 6,
				Type: "CM", Matiere: "Math", Enseignant: "Prof",
				Horaire: "08:00 - 10:00", Salle: "A",
			},
		},
		{
			name: "dated session",
			session: Session{
				Filiere: "IA", Semestre: "S5", Groupe: "G1", Jour: 0,
				Type: "CM", Matiere: "Math", Enseignant: "Prof",
				Horaire: "08:00 - 10:00", Salle: "A", Date: "2026-12-01",
			},
		},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			if err := validateSession(test.session); err == nil {
				t.Fatal("expected invalid session to be rejected")
			}
		})
	}
}
