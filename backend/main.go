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
	sheetID := strings.TrimSpace(os.Getenv("GOOGLE_SHEET_ID"))
	if sheetID == "" {
		log.Fatal("GOOGLE_SHEET_ID must be set")
	}
	ctx := context.Background()
	source, err := NewGoogleSheetSource(
		ctx,
		sheetID,
		os.Getenv("GOOGLE_SHEET_RANGE"),
		os.Getenv("GOOGLE_APPLICATION_CREDENTIALS"),
	)
	if err != nil {
		log.Fatalf("configure Google Sheets source: %v", err)
	}
	store, err := OpenSQLiteStore(os.Getenv("DATABASE_PATH"))
	if err != nil {
		log.Fatalf("configure SQLite cache: %v", err)
	}
	defer store.Close()

	port := strings.TrimSpace(os.Getenv("PORT"))
	if port == "" {
		port = "8080"
	}
	server := &http.Server{
		Addr:              ":" + port,
		Handler:           NewAPI(NewScheduleService(source, store), os.Getenv("CORS_ALLOWED_ORIGINS")).Handler(),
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
