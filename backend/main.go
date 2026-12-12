package main

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"net/http"
	"net/url"
	"os"
	"os/signal"
	"path/filepath"
	"strconv"
	"strings"
	"syscall"
	"time"
)

type config struct {
	port              string
	databasePath      string
	legacyAdminCode   string
	adminUsername     string
	adminPassword     string
	corsAllowedOrigin []string
	// seedFile : jeu de départ importé si la base est vide (SEED_FILE).
	seedFile string
	// requestsPerMinute : limite par IP (RATE_LIMIT_PER_MINUTE).
	requestsPerMinute int
}

func loadConfig() (config, error) {
	cfg := config{
		port:            envOrDefault("PORT", "8080"),
		databasePath:    envOrDefault("DATABASE_PATH", "./data/schedules.sqlite"),
		legacyAdminCode: os.Getenv("ADMIN_CODE"),
		adminUsername:   os.Getenv("ADMIN_USERNAME"),
		adminPassword:   os.Getenv("ADMIN_PASSWORD"),
		seedFile:        strings.TrimSpace(os.Getenv("SEED_FILE")),
	}
	if (cfg.adminUsername == "") != (cfg.adminPassword == "") {
		return config{}, errors.New("ADMIN_USERNAME and ADMIN_PASSWORD must be configured together")
	}
	if cfg.adminUsername != "" {
		if len([]rune(cfg.adminUsername)) > 64 || strings.TrimSpace(cfg.adminUsername) != cfg.adminUsername {
			return config{}, errors.New("ADMIN_USERNAME must be trimmed and at most 64 characters")
		}
		if len(cfg.adminPassword) < 12 || len(cfg.adminPassword) > 72 {
			return config{}, errors.New("ADMIN_PASSWORD must contain 12 to 72 bytes")
		}
	}
	port, err := strconv.Atoi(cfg.port)
	if err != nil || port < 1 || port > 65535 {
		return config{}, errors.New("PORT must be between 1 and 65535")
	}
	limit, err := strconv.Atoi(envOrDefault("RATE_LIMIT_PER_MINUTE", "120"))
	if err != nil || limit < 1 || limit > 100000 {
		return config{}, errors.New("RATE_LIMIT_PER_MINUTE must be between 1 and 100000")
	}
	cfg.requestsPerMinute = limit
	for _, origin := range strings.Split(os.Getenv("CORS_ALLOWED_ORIGINS"), ",") {
		if origin = strings.TrimSpace(origin); origin != "" {
			parsed, err := url.Parse(origin)
			if err != nil || parsed.Host == "" ||
				(parsed.Scheme != "https" && parsed.Scheme != "http") ||
				parsed.Path != "" || parsed.RawQuery != "" || parsed.Fragment != "" ||
				parsed.User != nil {
				return config{}, fmt.Errorf("invalid CORS origin %q", origin)
			}
			cfg.corsAllowedOrigin = append(cfg.corsAllowedOrigin, origin)
		}
	}
	return cfg, nil
}

func envOrDefault(key, fallback string) string {
	if value := strings.TrimSpace(os.Getenv(key)); value != "" {
		return value
	}
	return fallback
}

func main() {
	logger := slog.New(slog.NewJSONHandler(os.Stdout, nil))
	cfg, err := loadConfig()
	if err != nil {
		logger.Error("invalid configuration", "error", err)
		os.Exit(1)
	}

	db, err := openStore(cfg.databasePath)
	if err != nil {
		logger.Error("open database", "error", err)
		os.Exit(1)
	}
	defer db.close()
	if err := db.ensureAdminAccount(context.Background(), cfg.adminUsername, cfg.adminPassword); err != nil {
		logger.Error("initialize admin account", "error", err)
		os.Exit(1)
	}

	if cfg.seedFile != "" {
		imported, err := db.importSeed(context.Background(), cfg.seedFile)
		if err != nil {
			logger.Error("import seed data", "error", err)
			os.Exit(1)
		}
		logger.Info("seed data", "file", cfg.seedFile, "imported", imported)
	}

	server := &http.Server{
		Addr:              ":" + cfg.port,
		Handler:           newAPI(db, cfg, logger).handler(),
		ReadHeaderTimeout: 5 * time.Second,
		ReadTimeout:       10 * time.Second,
		WriteTimeout:      15 * time.Second,
		IdleTimeout:       60 * time.Second,
	}

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	go func() {
		<-ctx.Done()
		shutdownCtx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
		defer cancel()
		if err := server.Shutdown(shutdownCtx); err != nil {
			logger.Error("shutdown server", "error", err)
		}
	}()

	logger.Info("server starting", "address", server.Addr, "database", filepath.Clean(cfg.databasePath))
	if err := server.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
		logger.Error("server stopped", "error", fmt.Errorf("listen: %w", err))
		os.Exit(1)
	}
}
