package main

import (
	"encoding/json"
	"log"
	"net/http"
	"sort"
	"strings"
)

type API struct {
	schedules *ScheduleService
	origins   map[string]struct{}
}

func NewAPI(schedules *ScheduleService, allowedOrigins string) *API {
	origins := make(map[string]struct{})
	for _, origin := range strings.Split(allowedOrigins, ",") {
		origin = strings.TrimSpace(origin)
		if origin != "" {
			origins[origin] = struct{}{}
		}
	}
	return &API{schedules: schedules, origins: origins}
}

func (api *API) Handler() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("/healthz", api.health)
	mux.HandleFunc("/api/v1/catalog", api.catalog)
	mux.HandleFunc("/api/v1/schedules", api.schedule)
	return api.withCORS(mux)
}

func (api *API) health(writer http.ResponseWriter, request *http.Request) {
	if request.Method != http.MethodGet {
		http.Error(writer, "method not allowed", http.StatusMethodNotAllowed)
		return
	}
	writeJSON(writer, http.StatusOK, map[string]string{"status": "ok"})
}

func (api *API) catalog(writer http.ResponseWriter, request *http.Request) {
	if request.Method != http.MethodGet {
		http.Error(writer, "method not allowed", http.StatusMethodNotAllowed)
		return
	}
	sessions, stale, err := api.schedules.Sessions(request.Context())
	if err != nil {
		log.Printf("load schedule catalog: %v", err)
		writeError(writer, http.StatusBadGateway, "Schedule data is temporarily unavailable")
		return
	}
	if stale {
		writer.Header().Set("X-Schedule-Data-Stale", "true")
	}

	catalog := make(map[string]map[string]map[string]struct{})
	for _, session := range sessions {
		if catalog[session.Filiere] == nil {
			catalog[session.Filiere] = make(map[string]map[string]struct{})
		}
		if catalog[session.Filiere][session.Semestre] == nil {
			catalog[session.Filiere][session.Semestre] = make(map[string]struct{})
		}
		catalog[session.Filiere][session.Semestre][session.Groupe] = struct{}{}
	}

	response := make(map[string]map[string][]string, len(catalog))
	for filiere, semesters := range catalog {
		response[filiere] = make(map[string][]string, len(semesters))
		for semestre, groups := range semesters {
			for group := range groups {
				response[filiere][semestre] = append(response[filiere][semestre], group)
			}
			sort.Strings(response[filiere][semestre])
		}
	}
	writeJSON(writer, http.StatusOK, map[string]interface{}{"catalog": response})
}

func (api *API) schedule(writer http.ResponseWriter, request *http.Request) {
	if request.Method != http.MethodGet {
		http.Error(writer, "method not allowed", http.StatusMethodNotAllowed)
		return
	}
	query := request.URL.Query()
	filiere := strings.TrimSpace(query.Get("filiere"))
	semestre := strings.TrimSpace(query.Get("semestre"))
	groupe := strings.TrimSpace(query.Get("groupe"))
	if filiere == "" || semestre == "" || groupe == "" {
		writeError(writer, http.StatusBadRequest, "filiere, semestre and groupe query parameters are required")
		return
	}

	sessions, stale, err := api.schedules.Sessions(request.Context())
	if err != nil {
		log.Printf("load schedule: %v", err)
		writeError(writer, http.StatusBadGateway, "Schedule data is temporarily unavailable")
		return
	}
	if stale {
		writer.Header().Set("X-Schedule-Data-Stale", "true")
	}
	byDay := make(map[int][]Session)
	for _, session := range sessions {
		if session.Filiere == filiere && session.Semestre == semestre && session.Groupe == groupe {
			byDay[session.Jour] = append(byDay[session.Jour], session)
		}
	}
	for day := range byDay {
		sort.SliceStable(byDay[day], func(i, j int) bool {
			return byDay[day][i].Horaire < byDay[day][j].Horaire
		})
	}
	writeJSON(writer, http.StatusOK, map[string]interface{}{"seancesParJour": byDay})
}

func (api *API) withCORS(next http.Handler) http.Handler {
	return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
		origin := request.Header.Get("Origin")
		if _, allowed := api.origins["*"]; allowed {
			writer.Header().Set("Access-Control-Allow-Origin", "*")
		} else if _, allowed := api.origins[origin]; allowed && origin != "" {
			writer.Header().Set("Access-Control-Allow-Origin", origin)
			writer.Header().Add("Vary", "Origin")
		}
		writer.Header().Set("Access-Control-Allow-Methods", "GET, OPTIONS")
		writer.Header().Set("Access-Control-Allow-Headers", "Content-Type")
		writer.Header().Set("Access-Control-Expose-Headers", "X-Schedule-Data-Stale")
		if request.Method == http.MethodOptions {
			writer.WriteHeader(http.StatusNoContent)
			return
		}
		next.ServeHTTP(writer, request)
	})
}

func writeError(writer http.ResponseWriter, status int, message string) {
	writeJSON(writer, status, map[string]string{"error": message})
}

func writeJSON(writer http.ResponseWriter, status int, value interface{}) {
	writer.Header().Set("Content-Type", "application/json; charset=utf-8")
	writer.WriteHeader(status)
	_ = json.NewEncoder(writer).Encode(value)
}
