# Backend de l'emploi du temps

Le backend Go sert les données actuellement utilisées par l'application et les
stocke dans SQLite. Le JSON intégré est le jeu initial : le fichier SQLite
devient la source de vérité dès que le serveur a démarré. Les modifications de
l'administrateur sont persistées dans SQLite et restent présentes après un
redémarrage.

Le jeu initial est exporté à partir des données Flutter actuelles. Il inclut
donc les valeurs de démonstration déjà présentes (par exemple les enseignants
fictifs et les horaires bêta) ; il ne constitue pas encore le jeu officiel de
la faculté.

**État : bêta locale, pas production.** Aucun serveur de production ni jeu de
données officiel n’est configuré par ces fichiers.

## Préparer et démarrer

Prérequis : Go 1.23 ou plus récent. La commande d'export nécessite aussi le SDK
Flutter du dépôt.

1. Depuis la racine du dépôt, régénérer le JSON après toute modification des
   données Flutter :

   ```sh
   dart run backend/scripts/export_backend_seed.dart
   ```

   Cette commande produit `backend/data/schedules.json`. Le serveur ne réimporte
   ce fichier que si sa base SQLite est vide. Pour recommencer avec le JSON,
   arrêter le serveur et déplacer/supprimer uniquement le fichier défini par
   `DATABASE_PATH`.
2. Depuis le dossier `backend`, configurer `PORT`, `DATABASE_PATH`,
   `ADMIN_CODE` et `CORS_ALLOWED_ORIGINS` dans l'environnement du processus.
   `.env.example` est un aide-mémoire : le serveur Go ne charge pas
   automatiquement les fichiers `.env`. En local, ces variables peuvent être
   définies dans la session PowerShell :

   ```powershell
   $env:PORT = "8080"
   $env:DATABASE_PATH = ".\data\schedules.db"
   $env:ADMIN_CODE = "<secret aleatoire de 16 caracteres minimum>"
   $env:CORS_ALLOWED_ORIGINS = "*"
   ```

   En production, définir le code admin dans le gestionnaire de secrets de
   l'hébergeur et remplacer `*` par les origines réellement autorisées.
   Ne jamais placer le secret dans Flutter ni le committer.
3. Toujours depuis `backend`, démarrer et vérifier :

   ```sh
   go test ./...
   go run .
   ```

La base SQLite est créée sous `backend/data/schedules.db` par défaut. Garder ce
fichier sur un disque persistant pour conserver les changements. L'API écoute
sur le port `8080` par défaut. Une base existante est conservée au redémarrage ;
le serveur ne réécrase pas les données administrées avec le JSON initial.

## API

- `GET /healthz` — état du processus.
- `GET /api/v1/catalog` — filières, semestres et groupes présents.
- `GET /api/v1/schedules?filiere=...&semestre=...&groupe=...` — séances par
  jour (`0` lundi à `5` samedi).
- `POST /api/v1/admin/session` avec `{"code":"..."}` — vérifie le code admin et
  retourne un jeton Bearer valable huit heures.
- `PUT /api/v1/schedules` — remplace les séances du groupe sélectionné. Une
  requête valide doit contenir au moins une séance. Les horaires doivent être
  en `HH:MM - HH:MM` et les séances datées ne sont pas encore prises en charge.

Les lectures sont publiques ; les écritures exigent le jeton Bearer obtenu à la
connexion admin. Utiliser HTTPS en production (par exemple derrière un proxy
TLS), limiter `CORS_ALLOWED_ORIGINS` aux origines nécessaires et garder le code
admin uniquement dans l'environnement du serveur. CORS ne remplace pas
l'authentification.

Avant une exposition publique, compléter et démontrer les contrôles suivants :

- limitation des tentatives sur `POST /api/v1/admin/session` (dans l’API ou au
  proxy) ;
- détection des chevauchements de séances côté serveur, pas seulement dans
  l’interface Flutter ;
- stockage SQLite sur volume persistant, sauvegarde automatique et essai de
  restauration sur une base isolée ;
- gestion TLS, allowlist CORS et secrets dans l’environnement de l’hébergeur.

Ne pas utiliser le code local de démonstration Flutter comme code du serveur.
Le backend refuse un `ADMIN_CODE` de moins de 16 caractères.

## Preuves de recette avant production

À effectuer en staging avec le jeu de données validé, puis archiver les
résultats sans y inclure de secret :

1. `go test ./...` et `go vet ./...` réussissent.
2. `GET /healthz` retourne `200` derrière l’URL HTTPS publique.
3. Le téléphone charge le catalogue et le planning via cette URL.
4. Une connexion admin erronée est refusée ; une connexion autorisée permet
   d’ajouter, modifier et supprimer une séance. Les erreurs et conflits sont
   rejetés par le serveur.
5. Après redémarrage du serveur, les modifications restent présentes.
6. Une sauvegarde SQLite est restaurée dans un environnement isolé et les
   données restaurées sont vérifiées.

Exemple de contrôle de santé, en remplaçant l’hôte par celui du staging :

```sh
curl.exe --fail --show-error https://<hote-staging>/healthz
```

Ne jamais mettre un vrai code admin, jeton Bearer, URL privée ou copie de base
contenant des données personnelles dans les rapports ou captures partagés.

## Connecter Flutter

Exemple pour l'émulateur Android standard :

```sh
flutter run \
  --dart-define=USE_DEMO_DATA=false \
  --dart-define=SCHEDULE_API_URL=http://10.0.2.2:8080
```

Utiliser `http://localhost:8080` sur un simulateur iOS ou un poste local. Un
téléphone physique doit utiliser l'adresse LAN de l'ordinateur hébergeant le
backend et être sur le même réseau. En production, exposer le service derrière
un proxy TLS et configurer une URL HTTPS.

L'écran admin demande le code au backend ; le code n'est pas compilé dans
l'application. Les modifications sont envoyées à l'API avant d'être confirmées
dans l'interface. La copie locale de Flutter sert uniquement de cache hors
ligne de lecture.
