# Serveur optionnel (Go)

L'application fonctionne **entièrement hors ligne** avec le jeu de départ embarqué
(`assets/data/seed.json`). Le serveur est facultatif : il sert à partager les
modifications de l'administration entre appareils. Sans `SCHEDULE_API_URL`, l'app
n'ouvre aucune connexion réseau.

## Lancer le serveur

```bash
cd backend
ADMIN_USERNAME=admin ADMIN_PASSWORD='un-mot-de-passe-de-12-caracteres-min' \
SEED_FILE=../assets/data/seed.json \
go run .
```

| Variable | Rôle | Défaut |
|---|---|---|
| `PORT` | port d'écoute | `8080` |
| `DATABASE_PATH` | fichier SQLite | `./data/schedules.sqlite` |
| `ADMIN_USERNAME` / `ADMIN_PASSWORD` | compte administrateur créé au démarrage (12 à 72 octets) | aucun |
| `SEED_FILE` | jeu de départ importé **si la base est vide** (import atomique) | aucun |
| `RATE_LIMIT_PER_MINUTE` | requêtes par minute et par IP | `120` |
| `CORS_ALLOWED_ORIGINS` | origines web autorisées, séparées par des virgules | aucune |

Aucun mot de passe n'est écrit dans le code : tout passe par l'environnement.

Côté application : `flutter run --dart-define=SCHEDULE_API_URL=http://<ip>:8080`.

## Routes

| Route | Description |
|---|---|
| `GET /healthz` | état du serveur (non limité) |
| `GET /api/v1/catalog` | filières, semestres, groupes |
| `GET /api/v1/schedules?filiere=&semestre=&groupe=` | un planning |
| `GET /api/v1/sync?since=<RFC 3339>` | plannings modifiés après `since` (tous si absent) ; `serverTime` sert de prochain `since` |
| `PUT /api/v1/schedules` | remplace un planning (administrateur) |
| `POST /api/v1/admin/login` · `logout` | session administrateur |

## Statut d'une séance

Chaque séance porte `status` : `scheduled`, `room_changed` (si `ancienneSalle` est
renseignée) ou `cancelled` (si `annulee`). Il est calculé par le serveur ; un client
peut l'envoyer, mais une valeur incohérente est refusée (400).

## Codes d'erreur à gérer

| Code | `error.code` | Cause | Que faire |
|---|---|---|---|
| 400 | `invalid_schedule`, `invalid_since`… | données invalides | corriger la requête |
| 401 | `unauthorized` | pas de session | se reconnecter |
| 409 | `schedule_conflict` | deux séances se chevauchent | corriger les horaires |
| 409 | `stale_schedule` | `baseUpdatedAt` n'est plus la version courante | recharger le planning, refaire la modification |
| 429 | `rate_limited` | trop de requêtes ou de connexions | attendre `Retry-After` secondes |

`baseUpdatedAt` est facultatif dans `PUT /api/v1/schedules` : envoyer la valeur
`updatedAt` lue précédemment (ou `""` pour un nouveau planning) évite d'écraser la
modification d'un autre administrateur.

## HTTPS

Le serveur parle HTTP. En production, le placer derrière un proxy inverse qui gère
le certificat (par exemple Caddy : `reverse_proxy localhost:8080` avec un nom de
domaine) et ne jamais exposer le port 8080 directement. L'application utilise alors
`SCHEDULE_API_URL=https://…`.

## Tests

```bash
cd backend && go vet ./... && go test ./...
```

La CI exécute ces commandes à chaque push (job `backend`).
