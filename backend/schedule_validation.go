package main

import (
	"fmt"
	"regexp"
	"strings"
	"time"
	"unicode/utf8"
)

var scheduleTimePattern = regexp.MustCompile(`^([01][0-9]|2[0-3]):([0-5][0-9]) - ([01][0-9]|2[0-3]):([0-5][0-9])$`)

type scheduleConflict struct {
	FirstIndex  int    `json:"firstIndex"`
	SecondIndex int    `json:"secondIndex"`
	Jour        int    `json:"jour"`
	FirstTime   string `json:"firstHoraire"`
	SecondTime  string `json:"secondHoraire"`
}

func validateSchedule(selected selection, sessions []session) ([]scheduleConflict, error) {
	if err := validateSelection(selected); err != nil {
		return nil, err
	}
	if len(sessions) > 500 {
		return nil, fieldError("seances", "ne peut pas contenir plus de 500 éléments")
	}

	starts := make([]int, len(sessions))
	ends := make([]int, len(sessions))
	for i, item := range sessions {
		if item.Jour < 0 || item.Jour > 5 {
			return nil, fieldError(fmt.Sprintf("seances[%d].jour", i), "doit être compris entre 0 et 5")
		}
		for _, field := range []struct {
			name  string
			value string
			limit int
		}{
			{fmt.Sprintf("seances[%d].type", i), item.Type, 32},
			{fmt.Sprintf("seances[%d].matiere", i), item.Matiere, 160},
			{fmt.Sprintf("seances[%d].enseignant", i), item.Enseignant, 120},
			{fmt.Sprintf("seances[%d].horaire", i), item.Horaire, 32},
			{fmt.Sprintf("seances[%d].salle", i), item.Salle, 80},
			{fmt.Sprintf("seances[%d].ancienneSalle", i), item.AncienneSalle, 80},
		} {
			if strings.TrimSpace(field.value) != field.value {
				return nil, fieldError(field.name, "ne doit pas commencer ou finir par un espace")
			}
			if field.name == fmt.Sprintf("seances[%d].ancienneSalle", i) && field.value == "" {
				continue
			}
			if strings.TrimSpace(field.value) == "" {
				return nil, fieldError(field.name, "ne peut pas être vide")
			}
			if utf8.RuneCountInString(field.value) > field.limit {
				return nil, fieldError(field.name, "est trop long")
			}
		}
		start, end, ok := parseScheduleTime(item.Horaire)
		if !ok {
			return nil, fieldError(fmt.Sprintf("seances[%d].horaire", i), "doit respecter le format HH:MM - HH:MM")
		}
		if end <= start {
			return nil, fieldError(fmt.Sprintf("seances[%d].horaire", i), "doit finir après le début")
		}
		starts[i], ends[i] = start, end
		if item.Date != nil && item.Date.IsZero() {
			return nil, fieldError(fmt.Sprintf("seances[%d].date", i), "n'est pas valide")
		}
	}

	conflicts := make([]scheduleConflict, 0)
	for i := 0; i < len(sessions); i++ {
		for j := i + 1; j < len(sessions); j++ {
			if sessions[i].Jour == sessions[j].Jour && starts[i] < ends[j] && starts[j] < ends[i] {
				conflicts = append(conflicts, scheduleConflict{
					FirstIndex: i, SecondIndex: j, Jour: sessions[i].Jour,
					FirstTime: sessions[i].Horaire, SecondTime: sessions[j].Horaire,
				})
			}
		}
	}
	return conflicts, nil
}

func parseScheduleTime(value string) (int, int, bool) {
	matches := scheduleTimePattern.FindStringSubmatch(value)
	if matches == nil {
		return 0, 0, false
	}
	startHour, startMinute, endHour, endMinute := 0, 0, 0, 0
	if _, err := fmt.Sscanf(matches[1], "%d", &startHour); err != nil {
		return 0, 0, false
	}
	if _, err := fmt.Sscanf(matches[2], "%d", &startMinute); err != nil {
		return 0, 0, false
	}
	if _, err := fmt.Sscanf(matches[3], "%d", &endHour); err != nil {
		return 0, 0, false
	}
	if _, err := fmt.Sscanf(matches[4], "%d", &endMinute); err != nil {
		return 0, 0, false
	}
	return startHour*60 + startMinute, endHour*60 + endMinute, true
}

func canonicalTime(t time.Time) string {
	return t.UTC().Format(time.RFC3339Nano)
}
