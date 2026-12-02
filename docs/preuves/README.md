# Preuves de validation

Dernière vérification : **2 décembre 2026**. Les journaux et captures présents
sont conservés dans ce dossier.

Le rapport scolaire de **9 pages** sera transmis séparément à l’enseignant.
Les champs de couverture et la déclaration IA restent à compléter par l’équipe.

## Résultats

| Vérification | Résultat |
| --- | --- |
| Flutter 3.50.1 / Dart 3.14.0 | Versions archivées dans `preuves/versions-terminal.txt` |
| `flutter test --reporter expanded` | **33 tests réussis**, code de sortie 0 |
| `flutter analyze` | Code de sortie 1 : 15 diagnostics d'information sur l'API Material dépréciée, aucune erreur de code signalée |
| `go test ./...` dans `backend/` | Réussi, code de sortie 0 |
| `go vet ./...` dans `backend/` | Réussi, code de sortie 0 |
| Intégration admin sur le téléphone A059 (Android 17 / API 37) | Réussie |
| Intégration notifications sur le téléphone A059 | Réussie après ajustement du test, sans effacer l'historique |

## Journaux de terminal

- [`flutter-test-terminal.txt`](./flutter-test-terminal.txt) : détail des 33 tests Flutter.
- [`telephone-admin-terminal.txt`](./telephone-admin-terminal.txt) : parcours admin automatisé sur le téléphone.
- [`telephone-notifications-terminal.txt`](./telephone-notifications-terminal.txt) : essai final des notifications sur le téléphone.
- [`versions-terminal.txt`](./versions-terminal.txt) : versions Flutter, Dart et Go.

Les transcriptions de `flutter analyze`, des tests Go et de la détection du
téléphone ne sont pas archivées dans ce dossier; leurs résultats ne sont donc
pas présentés ici comme des journaux consultables.

## Captures d'écran

- [`12-telephone-ecran-actuel.png`](./12-telephone-ecran-actuel.png) : capture directe de l'écran Paramètres sur le téléphone A059; les notifications sont activées et aucun code admin n'est affiché.
- `01-selection.png` et `11-selection-filiere-semestre-groupe.png` : écran de sélection.
- `02-accueil.png`, `02-planning.png`, `03-profil.png`, `04-parametres-sombre.png`, `05-parametres-clair.png`, `06-grille-hebdomadaire.png`, `08-administration.png` et `09-modification-seance.png` : captures d'écrans de l'application déjà présentes dans le dossier.
- `07-admin-code.png` : écran de demande du code, champ vide.
- `10-tests-passes-capture-fournie.png` : ancienne capture de terminal fournie précédemment; le journal Flutter courant est `flutter-test-terminal.txt`.

Aucune capture du panneau de notifications Android n'a été archivée. Le test
sur appareil vérifie l'envoi immédiat par le plugin et le résultat dans
l'application; le journal d'intégration est la preuve de ce parcours.

## Limites avant publication

Ces résultats valident une bêta locale, pas une version de production. Les
données doivent encore être validées par la faculté, le backend de production
HTTPS doit être configuré et testé, et l'application Android doit recevoir
son identifiant et sa signature de publication définitifs. Le code admin
injecté par `.env` est réservé au développement et ne doit pas être utilisé
dans une version publiée.

Le fichier `.env`, les valeurs secrètes, le chemin du profil Windows et le
numéro de série du téléphone sont volontairement exclus ou masqués dans ce
dossier.
