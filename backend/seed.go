package main

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"time"
)

// seedFile est le format de assets/data/seed.json (les champs inconnus, comme
// les locaux, sont ignorés).
type seedFile struct {
	Version   int                            `json:"version"`
	Catalogue map[string]map[string][]string `json:"catalogue"`
	Seances   []seedSession                  `json:"seances"`
}

type seedSession struct {
	Filiere       string `json:"filiere"`
	Semestre      string `json:"semestre"`
	Groupe        string `json:"groupe"`
	Jour          int    `json:"jour"`
	Horaire       string `json:"horaire"`
	Type          string `json:"type"`
	Matiere       string `json:"matiere"`
	Enseignant    string `json:"enseignant"`
	Salle         string `json:"salle"`
	AncienneSalle string `json:"ancienneSalle"`
	Annulee       bool   `json:"annulee"`
}

// importSeed charge le jeu de départ si aucune séance n'est encore enregistrée.
// L'import est atomique : tout est écrit ou rien. Retourne true si importé.
func (s *store) importSeed(ctx context.Context, path string) (bool, error) {
	var existing int
	if err := s.db.QueryRowContext(ctx, `SELECT count(*) FROM schedules`).Scan(&existing); err != nil {
		return false, fmt.Errorf("count schedules: %w", err)
	}
	if existing > 0 {
		return false, nil
	}
	raw, err := os.ReadFile(path)
	if err != nil {
		return false, fmt.Errorf("read seed file: %w", err)
	}
	var seed seedFile
	if err := json.Unmarshal(raw, &seed); err != nil {
		return false, fmt.Errorf("decode seed file: %w", err)
	}
	if len(seed.Seances) == 0 {
		return false, errors.New("seed file contains no sessions")
	}

	grouped := make(map[selection][]session)
	order := make([]selection, 0)
	for _, item := range seed.Seances {
		key := selection{Filiere: item.Filiere, Semestre: item.Semestre, Groupe: item.Groupe}
		if _, seen := grouped[key]; !seen {
			order = append(order, key)
		}
		entry := session{
			Jour: item.Jour, Type: item.Type, Matiere: item.Matiere,
			Enseignant: item.Enseignant, Horaire: item.Horaire, Salle: item.Salle,
			AncienneSalle: item.AncienneSalle, Annulee: item.Annulee,
		}
		entry.Status = sessionStatus(entry)
		grouped[key] = append(grouped[key], entry)
	}

	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return false, fmt.Errorf("begin seed import: %w", err)
	}
	defer tx.Rollback()
	updatedAt := time.Now().UTC().Format(time.RFC3339Nano)
	for _, key := range order {
		conflicts, err := validateSchedule(key, grouped[key])
		if err != nil {
			return false, fmt.Errorf("seed %s %s %s: %w", key.Filiere, key.Semestre, key.Groupe, err)
		}
		if len(conflicts) > 0 {
			return false, fmt.Errorf("seed %s %s %s: %d overlapping sessions", key.Filiere, key.Semestre, key.Groupe, len(conflicts))
		}
		if err := saveScheduleTx(ctx, tx, key, grouped[key], "", nil, updatedAt); err != nil {
			return false, err
		}
	}
	for filiere, semestres := range seed.Catalogue {
		for semestre, groupes := range semestres {
			for _, groupe := range groupes {
				if _, err := tx.ExecContext(ctx, `
					INSERT OR IGNORE INTO catalogue (filiere, semestre, groupe)
					VALUES (?, ?, ?)
				`, filiere, semestre, groupe); err != nil {
					return false, fmt.Errorf("save seed catalogue entry: %w", err)
				}
			}
		}
	}
	if err := tx.Commit(); err != nil {
		return false, fmt.Errorf("commit seed import: %w", err)
	}
	return true, nil
}
