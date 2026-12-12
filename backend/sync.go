package main

import (
	"net/http"
	"time"
)

type syncResponse struct {
	// ServerTime est lu avant la requête : le client peut le réutiliser comme
	// paramètre since sans jamais manquer une modification.
	ServerTime string     `json:"serverTime"`
	Schedules  []schedule `json:"schedules"`
}

// getSync retourne les plannings modifiés depuis ?since= (RFC 3339), ou tous
// les plannings si since est absent.
func (a *api) getSync(w http.ResponseWriter, r *http.Request) {
	var since time.Time
	if raw := r.URL.Query().Get("since"); raw != "" {
		parsed, err := time.Parse(time.RFC3339Nano, raw)
		if err != nil {
			writeError(w, http.StatusBadRequest, "invalid_since",
				"Le paramètre since doit être une date RFC 3339.", nil)
			return
		}
		since = parsed
	}
	serverTime := time.Now().UTC().Format(time.RFC3339Nano)
	schedules, err := a.store.schedulesUpdatedSince(r.Context(), since)
	if err != nil {
		a.internalError(w, "read sync", err)
		return
	}
	writeJSON(w, http.StatusOK, syncResponse{ServerTime: serverTime, Schedules: schedules})
}
