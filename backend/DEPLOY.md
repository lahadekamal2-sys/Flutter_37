# Déploiement du serveur

Le serveur Go expose une API REST et stocke ses données dans un fichier SQLite
sur le serveur. Il ne lit ni n'ouvre la base SQLite locale du téléphone.
L'application reste en mode local si `SCHEDULE_API_URL` n'est pas défini.

## Compilation et démarrage

Depuis `backend/` :

```sh
go test ./...
go vet ./...
go build -o edt-server .
```

Le serveur écoute sur `:8080` par défaut. Il crée le répertoire du fichier
SQLite si nécessaire. Pour un lancement manuel :

```sh
PORT=8080 \
DATABASE_PATH=/var/lib/emploi-du-temps/schedules.sqlite \
ADMIN_USERNAME=admin \
ADMIN_PASSWORD='remplacer-par-un-secret-de-12-a-72-octets' \
./edt-server
```

Sous PowerShell :

```powershell
$env:PORT = "8080"
$env:DATABASE_PATH = "C:\data\emploi-du-temps\schedules.sqlite"
$env:ADMIN_USERNAME = "admin"
$env:ADMIN_PASSWORD = "remplacer-par-un-secret-de-12-a-72-octets"
.\edt-server.exe
```

| Variable | Défaut | Rôle |
| --- | --- | --- |
| `PORT` | `8080` | Port HTTP du serveur, de 1 à 65535. |
| `DATABASE_PATH` | `./data/schedules.sqlite` | Chemin du fichier SQLite côté serveur. |
| `ADMIN_USERNAME` | désactivé | Nom du compte administrateur initial. |
| `ADMIN_PASSWORD` | désactivé | Mot de passe initial, de 12 à 72 octets. |
| `ADMIN_CODE` | désactivé | Code partagé provisoire pour `POST /api/v1/admin/session`. |
| `CORS_ALLOWED_ORIGINS` | aucune origine autorisée | Origines web exactes, séparées par des virgules. |

`ADMIN_USERNAME` et `ADMIN_PASSWORD` doivent être définis ensemble. Au premier
démarrage, le compte est créé avec un hash bcrypt. Les redémarrages ne
remplacent pas le mot de passe déjà enregistré. Pour créer un autre compte,
arrêter le serveur si nécessaire, pointer `DATABASE_PATH` vers la même base et
lancer :

```sh
ADMIN_USERNAME=gestionnaire \
ADMIN_PASSWORD='un-autre-secret-de-12-a-72-octets' \
DATABASE_PATH=/var/lib/emploi-du-temps/schedules.sqlite \
go run . admin create
```

Cette commande refuse un nom d'utilisateur déjà présent. Les mots de passe
doivent être injectés par le gestionnaire de secrets de l'hébergeur et ne
doivent pas être ajoutés au dépôt ni aux scripts versionnés.

## Persistance et sauvegarde

Monter un volume persistant sur le répertoire contenant `DATABASE_PATH`, par
exemple `/var/lib/emploi-du-temps`. Le volume doit survivre aux redéploiements
et être accessible en écriture par l'utilisateur du processus.

Pour une copie fichier-à-fichier, arrêter proprement le serveur avant la
sauvegarde afin que SQLite ferme ses fichiers. Puis copier le fichier vers un
emplacement de sauvegarde protégé :

```sh
cp /var/lib/emploi-du-temps/schedules.sqlite \
  /var/backups/schedules-$(date +%F-%H%M%S).sqlite
```

Restauration : arrêter le serveur, recopier une sauvegarde validée vers le
chemin configuré par `DATABASE_PATH`, rétablir les permissions du service,
puis redémarrer. Le test
`TestSQLiteBackupCanBeRestoredAfterShutdown` vérifie la copie et la restauration
sur des fichiers isolés.

Ne pas copier seulement le fichier principal pendant que le serveur écrit
encore dans SQLite. Pour une sauvegarde sans arrêt, utiliser un mécanisme de
sauvegarde en ligne SQLite plutôt qu'une copie brute.

## API et authentification

- `GET /healthz` : vérification de disponibilité.
- `GET /api/v1/catalog` : `{"items":[{"filiere":"Sciences","semestre":"S1","groupe":"G1"}]}`.
- `GET /api/v1/schedules?filiere=...&semestre=...&groupe=...` : planning,
  séances et `updatedAt` ISO 8601 (nul avant la première écriture).
- `POST /api/v1/admin/login` : `{"username":"...","password":"..."}` ; succès
  `200 {"token":"...","expiresAt":"..."}`.
- `POST /api/v1/admin/logout` : jeton Bearer valide requis ; succès `204`.
- `POST /api/v1/admin/session` : transition provisoire avec
  `{"code":"..."}` ; disponible seulement si `ADMIN_CODE` est configuré.
- `PUT /api/v1/schedules` : jeton Bearer valide requis.

Exemple de connexion :

```sh
curl -X POST https://edt.example.org/api/v1/admin/login \
  -H 'Content-Type: application/json' \
  -d '{"username":"admin","password":"<secret>"}'
```

Les jetons aléatoires expirent après huit heures et sont conservés uniquement
en mémoire ; un redémarrage les révoque. Les échecs de connexion sont limités
à cinq par minute et par adresse IP. Une réponse `429` inclut `Retry-After`.
L'adresse IP est prise depuis la connexion directe ; le serveur ne fait pas
confiance à `X-Forwarded-For`.

Le `PUT` remplace les séances du planning sélectionné dans une transaction.
Chaque séance doit avoir un jour de `0` (lundi) à `5` (samedi), une heure au
format strict `HH:MM - HH:MM`, et des champs texte non vides et bornés. Le
serveur refuse plus de 500 séances par planning. Les chevauchements renvoient
`409` avec les indices, jours et horaires concernés ; les autres entrées
invalides renvoient `400`. Toute écriture non authentifiée renvoie `401`.
Les erreurs ont la forme `{"error":{"code":"...","message":"...","details":...}}`.

Les actions de connexion, déconnexion et mise à jour sont inscrites dans
`admin_audit`. Aucun mot de passe ni jeton n'est écrit dans ce journal. Les
sessions et le limiteur sont en mémoire : pour plusieurs instances, placer le
service derrière une seule instance ou externaliser ces états avant le
déploiement multi-instance.

## HTTPS et CORS

Terminer TLS sur un proxy HTTPS ou sur la plateforme d'hébergement et ne
publier le serveur qu'à travers ce proxy. Configurer `CORS_ALLOWED_ORIGINS`
uniquement pour les clients web nécessaires, avec les origines exactes sans
chemin, par exemple `https://edt.example.org,https://admin.example.org`.
L'application mobile native n'a pas besoin de CORS. Ne pas utiliser `*` pour
un déploiement avec authentification.

## Configuration du client Flutter

Avec une URL API HTTPS :

```sh
flutter run --dart-define=SCHEDULE_API_URL=https://edt.example.org
```

Sans cette variable, l'application conserve son mode local. Avec l'API
configurée, catalogue et plannings sont mis en cache sur l'appareil et restent
lisibles hors ligne. Les erreurs `401` et `409` restent des erreurs typées
pour l'appelant. Le jeton, jamais le mot de passe, est confié à
`flutter_secure_storage`. Les caches locaux du téléphone et la base SQLite du
serveur sont indépendants.

Le serveur n'insère aucun jeu de démonstration au démarrage : une base neuve
reste vide jusqu'à une écriture administrateur. Cela évite de polluer une base
de production avec des données d'exemple.
