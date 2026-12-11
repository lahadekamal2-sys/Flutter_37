# Rapport de contribution — Abdessamad NOUISSER

## Backend

Le dépôt reçu ne contenait pas de répertoire `backend/`. Le service Go a donc
été créé sur la branche `travail-abdessamad`. Il initialise SQLite sans
supprimer de données, migre le schéma de manière idempotente et utilise
`DATABASE_PATH` et `PORT`. Les lectures REST du catalogue et des plannings, la
validation stricte des écritures, les conflits horaires et les horodatages
`updatedAt` sont testés. Aucun serveur de production ni jeu de démonstration
n'est configuré.

## Sécurité

Les comptes administrateurs utilisent des hashes bcrypt. Les sessions Bearer
durent huit heures, sont en mémoire et peuvent être révoquées immédiatement.
Les tentatives sont limitées à cinq par minute et par IP avec `Retry-After`.
Le journal d'audit ne contient ni mot de passe ni jeton. L'ancien endpoint
`POST /api/v1/admin/session` est conservé provisoirement lorsque `ADMIN_CODE`
est configuré. Le client Flutter garde le jeton avec
`flutter_secure_storage` et propage explicitement les erreurs HTTP `401` et
`409`.

## Déploiement

Le guide [DEPLOY.md](./DEPLOY.md) documente la compilation, les variables
d'environnement, la création des comptes, HTTPS/CORS, le volume SQLite et la
restauration. Les copies de sauvegarde fichier-à-fichier sont à faire après
l'arrêt propre du serveur. Un test dédié sauvegarde puis restaure une base
SQLite isolée.

## Vérifications réellement exécutées

Environnement : Go `go1.27.4`, Flutter `3.47.9`, Dart `3.13.7`.

| Commande | Résultat |
| --- | --- |
| `go test -race ./...` (dans `backend/`) | Réussi, y compris migration, API, authentification, limitation, conservation des données et restauration. |
| `go vet ./...` (dans `backend/`) | Réussi, aucun diagnostic. |
| `go build -o %TEMP%\edt-server-check.exe .` (dans `backend/`, équivalent PowerShell exécuté) | Réussi ; binaire temporaire supprimé après vérification. |
| `flutter analyze` | `No issues found!`. |
| `flutter test` | `All tests passed!` — 100 tests, y compris le test du splash avec l'illustration. |

Ces tests ne constituent pas une validation sur un hébergeur réel. Aucun
déploiement ni test contre un serveur de production n'a été effectué.

## Déclaration individuelle d'usage de l'IA

À confirmer et adapter par Abdessamad avant remise :

> J'ai utilisé un assistant d'IA pour m'aider à concevoir et implémenter le
> backend Go, le client Flutter, les tests et la documentation. J'ai exécuté
> les commandes de validation indiquées ci-dessus et je reste responsable de
> la revue et de la compréhension des changements livrés.
