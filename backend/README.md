# Local schedule API

This service reads schedule rows from a Google Sheet and keeps a last-known-good
copy in SQLite. Google Sheets is the source of truth; SQLite is only a local
cache. The API is read-only. Manage schedule data in the sheet, not through the
prototype admin editor in the Flutter app.

## Requirements

- Go 1.23 or newer.
- A Google Cloud project with the Google Sheets API enabled.
- A Google service account with **Viewer** access to the schedule spreadsheet.

The service account credentials are server-side only. Never put its JSON key in
the Flutter app, repository, or a public folder. Store it outside the repository
and set `GOOGLE_APPLICATION_CREDENTIALS` to its absolute path.

## Prepare the spreadsheet

Create a tab named `Schedules`, with these exact headers in row 1:

| id | filiere | semestre | groupe | jour | type | matiere | enseignant | debut | fin | salle | ancienneSalle | date |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |

Each non-empty row represents one session. At least one valid session row is
required so an accidentally cleared sheet cannot erase the last good cache:

- `id`: unique positive integer; keep it stable when editing a row.
- `jour`: `0` Monday through `5` Saturday.
- `debut` and `fin`: 24-hour `HH:MM`; end must be later than start.
- `date`: leave blank. Dated exceptions are not supported by the current
  Flutter calendar integration; adding a date would otherwise make a
  one-time session appear every week.
- `ancienneSalle`: leave blank unless the session's room changed.
- Other fields must be non-empty.

The header names are case-insensitive. Values are trimmed. Invalid rows reject
the refresh, preserving the previous SQLite cache instead of replacing it with
partial or malformed data.

## Configure and run

1. Create a Google Cloud service account and enable the Sheets API.
2. Share the spreadsheet with the service account email as a Viewer.
3. Copy `.env.example` to a private environment file, update `GOOGLE_SHEET_ID`,
   and set the service-account JSON path. The sheet ID is the value between
   `/d/` and `/edit` in its URL.
4. Export the variables into your shell (for example, `set -a; source .env; set
   +a` in Bash), then run:

   ```sh
   go mod tidy
   go test ./...
   go run .
   ```

The API listens on port 8080 by default. It checks Google Sheets at most once
every 30 seconds. If Google Sheets is temporarily unavailable and a valid cache
exists, it serves the cached schedule with `X-Schedule-Data-Stale: true`. If
there is no cache, it returns an error instead of pretending the schedule was
loaded.

## API

- `GET /healthz` — process health.
- `GET /api/v1/catalog` — programs, semesters, and groups found in the sheet.
- `GET /api/v1/schedules?filiere=...&semestre=...&groupe=...` — sessions grouped
  by weekday. The response has a `seancesParJour` object keyed by weekday index
  (`0` to `4`), with each session serialized using the Flutter `Seance` field
  names.

Only read requests are implemented. The service account is granted Viewer
access, and CORS is configurable through `CORS_ALLOWED_ORIGINS`. The wildcard
example is intended for local development; set explicit origins for a hosted
deployment. CORS is not authentication. API reads are public; do not put
student-private information or credentials in the spreadsheet.

## Connect the Flutter app

The app stays in its current demo-data mode by default. To use this API, run a
Flutter build with:

```sh
flutter run \
  --dart-define=USE_DEMO_DATA=false \
  --dart-define=SCHEDULE_API_URL=http://10.0.2.2:8080
```

`10.0.2.2` reaches the host machine from the standard Android emulator. Use
`http://localhost:8080` for an iOS simulator or local desktop/web run. A physical
device needs the host computer's LAN IP and both devices on the same network.
Accept the iOS local-network permission when prompted. Android permits cleartext
HTTP only in debug builds; use HTTPS when hosting the API or building a release.

The in-app admin editor is disabled in API mode because its callbacks do not
write to this read-only API. Do not configure a client-side admin secret;
authorized staff edit the Google Sheet directly.

The Flutter selection screen loads its program/semester/group choices from the
catalog endpoint in API mode. A combination appears only if at least one
schedule row uses it; keep a row for each group that should be selectable.

## Free deployment caveat

Local development and the Google Sheets API can be used without a paid hosting
plan, subject to Google's current quotas and policies. A hosted Go server needs
an always-available host and persistent disk for the SQLite cache. Many free
hosting tiers sleep or delete local files, so confirm their current storage and
availability limits before relying on them. The service is designed to be
portable; use managed durable storage or back up the sheet if deploying it.
