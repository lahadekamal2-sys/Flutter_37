package main

import "testing"

func TestParseSheetRows(t *testing.T) {
	values := [][]interface{}{
		{"id", "filiere", "semestre", "groupe", "jour", "type", "matiere", "enseignant", "debut", "fin", "salle", "ancienneSalle", "date"},
		{1, "IA", "S5", "G1", 0, "CM", "Bases de données", "Professeur", "08:00", "10:00", "Amphi A", "", ""},
	}
	sessions, err := parseSheetRows(values)
	if err != nil {
		t.Fatalf("parseSheetRows returned an error: %v", err)
	}
	if len(sessions) != 1 {
		t.Fatalf("expected 1 session, got %d", len(sessions))
	}
	if sessions[0].Horaire != "08:00 - 10:00" || sessions[0].Jour != 0 {
		t.Fatalf("unexpected session conversion: %+v", sessions[0])
	}
}

func TestParseSheetRowsAllowsSaturday(t *testing.T) {
	header := []interface{}{"id", "filiere", "semestre", "groupe", "jour", "type", "matiere", "enseignant", "debut", "fin", "salle", "ancienneSalle", "date"}
	values := [][]interface{}{
		header,
		{1, "IA", "S1", "Tous", 5, "Cours", "Langue", "A definir", "08:00", "10:00", "Amphi A", "", ""},
	}
	sessions, err := parseSheetRows(values)
	if err != nil {
		t.Fatalf("parseSheetRows rejected Saturday: %v", err)
	}
	if len(sessions) != 1 || sessions[0].Jour != 5 {
		t.Fatalf("expected one Saturday session, got %+v", sessions)
	}
}

func TestParseSheetRowsRejectsInvalidTimeAndDuplicateIDs(t *testing.T) {
	header := []interface{}{"id", "filiere", "semestre", "groupe", "jour", "type", "matiere", "enseignant", "debut", "fin", "salle", "ancienneSalle", "date"}
	tests := []struct {
		name string
		rows [][]interface{}
	}{
		{
			name: "invalid time",
			rows: [][]interface{}{
				header,
				{1, "IA", "S5", "G1", 0, "CM", "Math", "Prof", "later", "10:00", "A", "", ""},
			},
		},
		{
			name: "duplicate IDs",
			rows: [][]interface{}{
				header,
				{1, "IA", "S5", "G1", 0, "CM", "Math", "Prof", "08:00", "10:00", "A", "", ""},
				{1, "IA", "S5", "G1", 1, "TD", "Math", "Prof", "10:00", "12:00", "B", "", ""},
			},
		},
		{
			name: "dated session",
			rows: [][]interface{}{
				header,
				{1, "IA", "S5", "G1", 0, "CM", "Math", "Prof", "08:00", "10:00", "A", "", "2026-12-01"},
			},
		},
		{
			name: "Sunday is unsupported",
			rows: [][]interface{}{
				header,
				{1, "IA", "S5", "G1", 6, "CM", "Math", "Prof", "08:00", "10:00", "A", "", ""},
			},
		},
	}

	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			if _, err := parseSheetRows(test.rows); err == nil {
				t.Fatal("expected invalid sheet data to be rejected")
			}
		})
	}
}

func TestParseSheetRowsRejectsEmptySchedule(t *testing.T) {
	header := []interface{}{"id", "filiere", "semestre", "groupe", "jour", "type", "matiere", "enseignant", "debut", "fin", "salle", "ancienneSalle", "date"}
	if _, err := parseSheetRows([][]interface{}{header}); err == nil {
		t.Fatal("expected an empty schedule to be rejected")
	}
}
