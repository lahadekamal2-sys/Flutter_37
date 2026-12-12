package main

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"strings"
	"testing"
)

func scheduleBody(groupe, base, sessions string) string {
	return fmt.Sprintf(`{"filiere":"Sciences","semestre":"S1","groupe":%q%s,"seances":[%s]}`,
		groupe, base, sessions)
}

const plainSession = `{"jour":0,"type":"CM","matiere":"IA","enseignant":"Pr. A","horaire":"08:15 - 09:45","salle":"Amphi A"}`

func putSchedule(t *testing.T, server *api, token, body string) *schedule {
	t.Helper()
	response := serveJSON(server.handler(), http.MethodPut, "/api/v1/schedules", body, token)
	if response.Code != http.StatusOK {
		t.Fatalf("PUT returned %d: %s", response.Code, response.Body)
	}
	var saved schedule
	if err := json.Unmarshal(response.Body.Bytes(), &saved); err != nil {
		t.Fatal(err)
	}
	return &saved
}

func TestSessionStatusIsDerivedAndValidated(t *testing.T) {
	server, closeStore := testAPI(t, config{})
	defer closeStore()
	token := loginToken(t, server.handler())

	sessions := strings.Join([]string{
		plainSession,
		`{"jour":1,"type":"TD","matiere":"Maths","enseignant":"Pr. B","horaire":"10:00 - 11:30","salle":"Bloc C · Salle C3","ancienneSalle":"Bloc C · Salle C2"}`,
		`{"jour":2,"type":"TP","matiere":"Info","enseignant":"Pr. C","horaire":"14:15 - 15:45","salle":"Salle Info 1","annulee":true}`,
		`{"jour":3,"type":"TP","matiere":"Réseaux","enseignant":"Pr. D","horaire":"14:15 - 15:45","salle":"Salle Info 2","status":"cancelled"}`,
	}, ",")
	saved := putSchedule(t, server, token, scheduleBody("G1", "", sessions))
	want := []string{statusScheduled, statusRoomChanged, statusCancelled, statusCancelled}
	for i, item := range saved.Sessions {
		if item.Status != want[i] {
			t.Errorf("session %d: got status %q, want %q", i, item.Status, want[i])
		}
	}

	response := serveJSON(server.handler(), http.MethodGet,
		"/api/v1/schedules?filiere=Sciences&semestre=S1&groupe=G1", "", "")
	var read schedule
	if err := json.Unmarshal(response.Body.Bytes(), &read); err != nil {
		t.Fatal(err)
	}
	for i, item := range read.Sessions {
		if item.Status != want[i] {
			t.Errorf("read session %d: got status %q, want %q", i, item.Status, want[i])
		}
	}

	for name, bad := range map[string]string{
		"unknown status":       `{"jour":0,"type":"CM","matiere":"IA","enseignant":"P","horaire":"08:15 - 09:45","salle":"A","status":"deleted"}`,
		"room_changed no room": `{"jour":0,"type":"CM","matiere":"IA","enseignant":"P","horaire":"08:15 - 09:45","salle":"A","status":"room_changed"}`,
		"scheduled+cancelled":  `{"jour":0,"type":"CM","matiere":"IA","enseignant":"P","horaire":"08:15 - 09:45","salle":"A","annulee":true,"status":"scheduled"}`,
	} {
		response := serveJSON(server.handler(), http.MethodPut, "/api/v1/schedules",
			scheduleBody("G1", "", bad), token)
		if response.Code != http.StatusBadRequest {
			t.Errorf("%s: got %d, want 400: %s", name, response.Code, response.Body)
		}
	}
}

func TestStaleWriteReturnsConflict(t *testing.T) {
	server, closeStore := testAPI(t, config{})
	defer closeStore()
	handler := server.handler()
	token := loginToken(t, handler)

	first := putSchedule(t, server, token, scheduleBody("G1", `,"baseUpdatedAt":""`, plainSession))
	second := putSchedule(t, server, token,
		scheduleBody("G1", fmt.Sprintf(`,"baseUpdatedAt":%q`, *first.UpdatedAt), plainSession))
	if *second.UpdatedAt == *first.UpdatedAt {
		t.Fatal("la version n'a pas changé après l'enregistrement")
	}

	stale := serveJSON(handler, http.MethodPut, "/api/v1/schedules",
		scheduleBody("G1", fmt.Sprintf(`,"baseUpdatedAt":%q`, *first.UpdatedAt), plainSession), token)
	if stale.Code != http.StatusConflict || !strings.Contains(stale.Body.String(), "stale_schedule") {
		t.Fatalf("stale write returned %d: %s", stale.Code, stale.Body)
	}
	creating := serveJSON(handler, http.MethodPut, "/api/v1/schedules",
		scheduleBody("G1", `,"baseUpdatedAt":""`, plainSession), token)
	if creating.Code != http.StatusConflict {
		t.Fatalf("write claiming a new schedule returned %d, want 409", creating.Code)
	}
	// Sans baseUpdatedAt, l'écriture reste permise (compatibilité des clients).
	putSchedule(t, server, token, scheduleBody("G1", "", plainSession))
}

func TestSyncReturnsOnlyChangedSchedules(t *testing.T) {
	server, closeStore := testAPI(t, config{})
	defer closeStore()
	handler := server.handler()
	token := loginToken(t, handler)

	first := putSchedule(t, server, token, scheduleBody("G1", "", plainSession))
	putSchedule(t, server, token, scheduleBody("G2", "", plainSession))

	decode := func(path string) (syncResponse, int) {
		response := serveJSON(handler, http.MethodGet, path, "", "")
		var result syncResponse
		_ = json.Unmarshal(response.Body.Bytes(), &result)
		return result, response.Code
	}

	all, code := decode("/api/v1/sync")
	if code != http.StatusOK || len(all.Schedules) != 2 || all.ServerTime == "" {
		t.Fatalf("full sync: code %d, %d schedules", code, len(all.Schedules))
	}
	recent, code := decode("/api/v1/sync?since=" + *first.UpdatedAt)
	if code != http.StatusOK || len(recent.Schedules) != 1 || recent.Schedules[0].Groupe != "G2" {
		t.Fatalf("incremental sync: code %d, got %+v", code, recent.Schedules)
	}
	if len(recent.Schedules[0].Sessions) != 1 || recent.Schedules[0].Sessions[0].Status != statusScheduled {
		t.Fatalf("incremental sync lost the sessions: %+v", recent.Schedules[0])
	}
	none, _ := decode("/api/v1/sync?since=" + all.ServerTime)
	if len(none.Schedules) != 0 {
		t.Fatalf("nothing changed since serverTime but got %d schedules", len(none.Schedules))
	}
	if _, code := decode("/api/v1/sync?since=hier"); code != http.StatusBadRequest {
		t.Fatalf("invalid since returned %d, want 400", code)
	}
}

func TestRequestRateLimitReturns429(t *testing.T) {
	server, closeStore := testAPI(t, config{requestsPerMinute: 3})
	defer closeStore()
	handler := server.handler()
	for i := 0; i < 3; i++ {
		if response := serveJSON(handler, http.MethodGet, "/api/v1/catalog", "", ""); response.Code != http.StatusOK {
			t.Fatalf("request %d returned %d", i+1, response.Code)
		}
	}
	response := serveJSON(handler, http.MethodGet, "/api/v1/catalog", "", "")
	if response.Code != http.StatusTooManyRequests || response.Header().Get("Retry-After") == "" {
		t.Fatalf("got %d with Retry-After %q, want 429 with a delay", response.Code, response.Header().Get("Retry-After"))
	}
	if response := serveJSON(handler, http.MethodGet, "/healthz", "", ""); response.Code != http.StatusOK {
		t.Fatalf("/healthz must not be rate limited, got %d", response.Code)
	}
}

func TestImportSeedLoadsTheProjectDataOnce(t *testing.T) {
	server, closeStore := testAPI(t, config{})
	defer closeStore()
	ctx := context.Background()

	imported, err := server.store.importSeed(ctx, "../assets/data/seed.json")
	if err != nil || !imported {
		t.Fatalf("import returned (%v, %v), want (true, nil)", imported, err)
	}
	catalog, err := server.store.catalog(ctx)
	if err != nil {
		t.Fatal(err)
	}
	if len(catalog) != 30 {
		t.Fatalf("got %d catalogue entries, want 30", len(catalog))
	}
	total, changed, cancelled := 0, 0, 0
	for _, entry := range catalog {
		current, err := server.store.getSchedule(ctx, entry)
		if err != nil {
			t.Fatal(err)
		}
		if len(current.Sessions) == 0 || current.UpdatedAt == nil {
			t.Fatalf("%v has no sessions", entry)
		}
		for _, item := range current.Sessions {
			total++
			switch item.Status {
			case statusRoomChanged:
				changed++
			case statusCancelled:
				cancelled++
			}
		}
	}
	if total != 386 || changed != 1 || cancelled != 1 {
		t.Fatalf("got %d sessions, %d room changes, %d cancellations; want 386, 1, 1", total, changed, cancelled)
	}

	again, err := server.store.importSeed(ctx, "../assets/data/seed.json")
	if err != nil || again {
		t.Fatalf("second import returned (%v, %v), want (false, nil)", again, err)
	}
}

func TestImportSeedRejectsMissingOrEmptyFiles(t *testing.T) {
	server, closeStore := testAPI(t, config{})
	defer closeStore()
	if _, err := server.store.importSeed(context.Background(), "inexistant.json"); err == nil {
		t.Fatal("a missing seed file must be an error")
	}
}

// Le client Flutter envoie exactement ces champs : le serveur doit les accepter.
func TestPayloadSentByTheAppIsAccepted(t *testing.T) {
	server, closeStore := testAPI(t, config{})
	defer closeStore()
	token := loginToken(t, server.handler())
	body := `{"filiere":"Sciences","semestre":"S1","groupe":"G1","seances":[` +
		`{"id":7,"jour":1,"type":"TD","matiere":"Algèbre","enseignant":"Pr. A","horaire":"08:15 - 09:45",` +
		`"salle":"Bloc C · Salle C3","ancienneSalle":"Bloc C · Salle C2","annulee":false,"estimee":false,` +
		`"date":"2026-12-14T08:15:00.000Z"}]}`
	saved := putSchedule(t, server, token, body)
	if len(saved.Sessions) != 1 || saved.Sessions[0].Status != statusRoomChanged {
		t.Fatalf("unexpected response: %+v", saved)
	}
}
