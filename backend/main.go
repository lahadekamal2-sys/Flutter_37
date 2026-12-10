package main

import (
	"context"
	"errors"
	"log"
	"net/http"
	"os"
	"os/signal"
	"strings"
	"syscall"
	"time"
)

func main() {
	adminCode := strings.TrimSpace(os.Getenv("ADMIN_CODE"))
	if adminCode != "" && len(adminCode) < 16 {
		log.Fatal("ADMIN_CODE must contain at least 16 characters")
	}
	ctx := context.Background()
	store, err := OpenSQLiteStore(os.Getenv("DATABASE_PATH"))
	if err != nil {
		log.Fatalf("configure SQLite cache: %v", err)
	}
	defer store.Close()
	api, err := NewAPIWithStateStore(
		NewScheduleService(store),
		os.Getenv("CORS_ALLOWED_ORIGINS"),
		adminCode,
		store,
	)
	if err != nil {
		log.Fatalf("configure application state and admin access: %v", err)
	}

	port := strings.TrimSpace(os.Getenv("PORT"))
	if port == "" {
		port = "8080"
	}
	server := &http.Server{
		Addr:              ":" + port,
		Handler:           api.Handler(),
		ReadHeaderTimeout: 5 * time.Second,
		IdleTimeout:       60 * time.Second,
	}

	shutdown, stop := signal.NotifyContext(ctx, os.Interrupt, syscall.SIGTERM)
	defer stop()
	go func() {
		<-shutdown.Done()
		shutdownContext, cancel := context.WithTimeout(context.Background(), 10*time.Second)
		defer cancel()
		if err := server.Shutdown(shutdownContext); err != nil {
			log.Printf("HTTP server shutdown error: %v", err)
		}
	}()

	log.Printf("schedule API listening on %s", server.Addr)
	err = server.ListenAndServe()
	if err != nil && !errors.Is(err, http.ErrServerClosed) {
		log.Fatalf("HTTP server failed: %v", err)
	}
}
