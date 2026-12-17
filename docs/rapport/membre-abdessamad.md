# Rapport individuel — Abdessamad NOUISSER

**Projet :** Emploi du temps FSO (Équipe 37) · **Rôle :** données et serveur Go · **Compte GitHub :** `nouisser25`

> Ce rapport est rédigé à partir de l'historique Git (PR #8, branche `travaille-Abdes`). À relire et à ajuster pour que chaque phrase reflète ce que j'ai réellement fait et que je peux expliquer.

## 1. Ma part du projet

J'ai conçu le **serveur Go** facultatif et le **client REST** de l'application. Le serveur partage les modifications de l'administration entre appareils ; l'application, elle, reste utilisable à 100 % hors ligne.

## 2. Contributions principales

| Date | Commit | Ce que j'ai fait |
|---|---|---|
| 30 nov. | première API de plannings | un premier prototype d'API (stockage tableur), puis remplacé par une base SQLite plus fiable |
| 10 déc. | `feat(backend): initialize configurable SQLite service` | service Go configurable par variables d'environnement, base SQLite, premières routes (`api.go`, `store.go`, `main.go`) et tests |
| 10 déc. | `feat(backend): validate and persist schedule updates` | validation des séances (jour, type, horaire, champs obligatoires) et enregistrement des plannings, avec tests (`schedule_validation.go`) |
| 11 déc. | `feat(security): protect admin API with managed sessions` | comptes et sessions administrateur à jeton, protection des routes d'écriture (`auth.go`, `auth_test.go`) |
| 11 déc. | `feat(flutter): configure REST client with offline cache` | client REST Flutter (`ScheduleApiClient`) et dépôt API avec **cache hors ligne** (`api_planning_repository.dart`) |

## 3. Comment j'ai travaillé avec l'IA

Mon code (SQLite, validation, sessions, client REST) a été écrit par moi, avec la complétion de GitHub Copilot comme aide ponctuelle. Ensuite, **Claude** a **étendu** mon serveur :

| Ajout fait avec l'IA | Pourquoi |
|---|---|
| statut des séances (`scheduled`, `room_changed`, `cancelled`) | refléter l'annulation et le changement de salle côté serveur |
| route `/sync?since=` | ne transférer que les plannings modifiés |
| `baseUpdatedAt` et réponse 409 `stale_schedule` | empêcher d'écraser la modification d'un autre administrateur |
| limitation de débit 429 avec `Retry-After` | protéger contre l'abus |
| import atomique du jeu de départ (`SEED_FILE`) | remplir une base vide avec les données de démonstration |

Ces ajouts ont été fusionnés **par-dessus** mon travail : ma version reste la base et les tests de ma PR continuent de passer. La CI Go (`gofmt`, `go vet`, `go test`) vérifie le tout.

## 4. Ce que je dois pouvoir expliquer à l'oral

* **Architecture du serveur** : `main.go` (démarrage, configuration), `api.go` (routes et réponses JSON), `store.go` (SQLite), `auth.go` (sessions), `schedule_validation.go` (règles), `ratelimit.go`, `sync.go`, `seed.go`.
* **Pourquoi SQLite** (`modernc`, sans CGO) : un seul fichier, aucune installation de base de données.
* **Sécurité** : mot de passe uniquement par variable d'environnement (12 à 72 octets), jeton Bearer, aucune donnée sensible dans le code, `DisallowUnknownFields` pour rejeter les champs inattendus.
* **Validation** : mêmes règles que côté Flutter (horaire bien formé, fin après début, jour 0 à 5, type connu) pour que les deux côtés répondent de la même façon.
* **Conflits** : 409 `schedule_conflict` quand deux séances se chevauchent (salle, enseignant ou groupe) ; 409 `stale_schedule` quand la version envoyée n'est plus la courante.
* **Client Flutter** : `ScheduleApiClient` (HTTP), `ApiPlanningRepository` (implémente le contrat du domaine, sert le cache si le réseau échoue), activation par `--dart-define=SCHEDULE_API_URL=…`.
* **Limite connue** : le client n'utilise pas encore `/sync` ni `baseUpdatedAt`.

## 5. Démonstration possible

```bash
cd backend
ADMIN_USERNAME=admin ADMIN_PASSWORD='un-mot-de-passe-de-12-caracteres-min' \
SEED_FILE=../assets/data/seed.json go run .
curl http://localhost:8080/healthz
curl "http://localhost:8080/api/v1/catalog"
```

## 6. Difficultés et ce que j'en retiens

* **Premier prototype** : l'idée initiale (tableur) était fragile ; le passage à SQLite a simplifié la fiabilité et les tests.
* **Contrat commun** : le client et le serveur doivent s'accorder sur les champs ; les tests (`schedule_api_client_test`, `api_planning_repository_test`) servent de preuve.
* **Fusion** : mon code et les évolutions du serveur se sont rejoints par PR ; la CI a joué le rôle d'arbitre.
