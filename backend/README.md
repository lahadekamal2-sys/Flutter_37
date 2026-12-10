# Backend de l’emploi du temps

Service Go avec SQLite. La base démarre vide; aucun planning de démonstration
n’est intégré. Les horaires officiels doivent être importés avant d’exposer
le serveur aux utilisateurs. Sur une installation neuve, l’app Flutter affiche
un état vide plutôt que des séances fictives.

## Démarrer

Prérequis : Go 1.23 ou plus récent. Depuis `backend/` :

```powershell
$env:PORT = "8080"
$env:DATABASE_PATH = ".\data\schedules.db"
$env:ADMIN_CODE = "<secret aleatoire de 16 caracteres minimum>"
$env:CORS_ALLOWED_ORIGINS = "*"
go test ./...
go run .
```

Le serveur ne charge pas automatiquement les fichiers `.env`. `ADMIN_CODE`
sert à initialiser le premier accès administrateur et ne doit jamais être
compilé dans l’app Flutter ni commité. En production, utiliser un secret
aléatoire, une liste CORS restreinte et HTTPS derrière un proxy TLS. Conserver
la base sur un volume persistant avec sauvegarde.

La première mise en service nécessite l’import d’un jeu de données validé.
Cette étape n’est pas automatisée dans ce dépôt; ne pas utiliser les fixtures
de tests comme horaires réels.

## API

- `GET /healthz` — état du processus.
- `GET /api/v1/catalog` — filières, semestres et groupes présents.
- `GET /api/v1/bootstrap` — catalogue et séances présentes dans SQLite.
- `GET /api/v1/schedules?filiere=...&semestre=...&groupe=...` — séances et
  version du groupe (`jour`: 0 lundi à 5 samedi).
- `POST /api/v1/admin/session` avec `{"code":"..."}` — retourne un jeton Bearer
  valable huit heures.
- `PUT /api/v1/schedules` — remplace les séances d’un groupe. Authentification
  Bearer obligatoire; une version périmée retourne HTTP 409.
- `GET /api/v1/app-state` — état partagé sans journal admin.
- `GET /api/v1/admin/app-state` — état complet, authentifié.
- `PUT /api/v1/admin/app-state` avec `{"state":{...},"revision":N}` — mise à
  jour conditionnelle; une révision périmée retourne HTTP 409.
- `PUT /api/v1/admin/access-code` avec `{"code":"..."}` — modifie le code admin;
  SQLite ne conserve que son empreinte salée.

Les lectures sont publiques; les écritures nécessitent un jeton admin. Le
backend valide les entrées et les versions concurrentes. Avant une exposition
publique, compléter la limitation des tentatives de connexion, la détection
des conflits horaires côté serveur et les procédures de restauration SQLite.

## Connecter Flutter

Émulateur Android standard :

```sh
flutter run --dart-define=SCHEDULE_API_URL=http://10.0.2.2:8080
```

Un téléphone physique utilise l’adresse LAN de l’hôte. En production, configurer
une URL HTTPS. Le client ne fait aucune requête réseau lorsque
`SCHEDULE_API_URL` est vide.
