package main

import (
	"context"
	"testing"
	"time"
)

func validSession(day int, start, end string) session {
	return session{
		Jour: day, Type: "CM", Matiere: "Programmation",
		Enseignant: "Professeur", Horaire: start + " - " + end, Salle: "Amphi A",
	}
}

func TestValidateScheduleRejectsInvalidInput(t *testing.T) {
	selected := selection{Filiere: "Sciences", Semestre: "S1", Groupe: "G1"}
	tests := []struct {
		name     string
		selected selection
		sessions []session
	}{
		{name: "empty selection", selected: selection{}, sessions: []session{}},
		{name: "invalid day", selected: selected, sessions: []session{validSession(6, "08:00", "09:00")}},
		{name: "malformed time", selected: selected, sessions: []session{validSession(0, "8:00", "09:00")}},
		{name: "end before start", selected: selected, sessions: []session{validSession(0, "10:00", "09:00")}},
		{name: "blank subject", selected: selected, sessions: []session{{Jour: 0, Type: "CM", Matiere: " ", Enseignant: "P", Horaire: "08:00 - 09:00", Salle: "A"}}},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			conflicts, err := validateSchedule(test.selected, test.sessions)
			if err == nil || conflicts != nil {
				t.Fatalf("got conflicts %v and error %v, want validation error", conflicts, err)
			}
		})
	}
}

func TestValidateScheduleReturnsOverlappingSessionDetails(t *testing.T) {
	selected := selection{Filiere: "Sciences", Semestre: "S1", Groupe: "G1"}
	sessions := []session{
		validSession(2, "08:00", "10:00"),
		validSession(2, "09:30", "11:00"),
		validSession(3, "08:00", "10:00"),
	}
	conflicts, err := validateSchedule(selected, sessions)
	if err != nil {
		t.Fatal(err)
	}
	if len(conflicts) != 1 || conflicts[0].FirstIndex != 0 || conflicts[0].SecondIndex != 1 {
		t.Fatalf("unexpected conflicts: %#v", conflicts)
	}
}

func TestSaveScheduleReplacesDataAndUpdatesTimestamp(t *testing.T) {
	database, err := openStore(":memory:")
	if err != nil {
		t.Fatal(err)
	}
	defer database.close()
	selected := selection{Filiere: "Sciences", Semestre: "S1", Groupe: "G1"}

	timestamp, err := database.saveSchedule(context.Background(), selected, []session{validSession(0, "08:00", "09:00")}, "admin")
	if err != nil {
		t.Fatal(err)
	}
	if parsed, err := time.Parse(time.RFC3339Nano, timestamp); err != nil || parsed.IsZero() {
		t.Fatalf("invalid updated timestamp %q: %v", timestamp, err)
	}
	if _, err := database.saveSchedule(context.Background(), selected, []session{}, "admin"); err != nil {
		t.Fatal(err)
	}
	loaded, err := database.getSchedule(context.Background(), selected)
	if err != nil {
		t.Fatal(err)
	}
	if len(loaded.Sessions) != 0 || loaded.UpdatedAt == nil {
		t.Fatalf("schedule replacement did not persist: %#v", loaded)
	}
}
