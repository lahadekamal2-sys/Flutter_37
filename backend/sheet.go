package main

import (
	"context"
	"fmt"

	"google.golang.org/api/option"
	"google.golang.org/api/sheets/v4"
)

type ScheduleSource interface {
	ReadSessions(ctx context.Context) ([]Session, error)
}

type GoogleSheetSource struct {
	service   *sheets.Service
	sheetID   string
	dataRange string
}

func NewGoogleSheetSource(ctx context.Context, sheetID, dataRange, credentialsFile string) (*GoogleSheetSource, error) {
	if sheetID == "" {
		return nil, fmt.Errorf("GOOGLE_SHEET_ID is required")
	}
	if dataRange == "" {
		dataRange = "Schedules!A:M"
	}

	options := []option.ClientOption{
		option.WithScopes(sheets.SpreadsheetsReadonlyScope),
	}
	if credentialsFile != "" {
		options = append(options, option.WithCredentialsFile(credentialsFile))
	}
	service, err := sheets.NewService(ctx, options...)
	if err != nil {
		return nil, fmt.Errorf("create Google Sheets client: %w", err)
	}
	return &GoogleSheetSource{
		service:   service,
		sheetID:   sheetID,
		dataRange: dataRange,
	}, nil
}

func (source *GoogleSheetSource) ReadSessions(ctx context.Context) ([]Session, error) {
	response, err := source.service.Spreadsheets.Values.
		Get(source.sheetID, source.dataRange).
		Context(ctx).
		Do()
	if err != nil {
		return nil, fmt.Errorf("read Google Sheet: %w", err)
	}
	sessions, err := parseSheetRows(response.Values)
	if err != nil {
		return nil, fmt.Errorf("validate Google Sheet data: %w", err)
	}
	return sessions, nil
}
