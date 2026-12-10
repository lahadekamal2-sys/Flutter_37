# Preuves de validation

Dernière preuve matérielle archivée : **2 décembre 2026**. Vérification du
code local : **4 décembre 2026**. Les captures matérielles décrivent un état
historique; les modifications récentes doivent être revalidées sur appareil.

Le rapport scolaire final de **9 pages** est disponible dans ce dossier :
[`rapport-projet.pdf`](./rapport-projet.pdf). Sa source modifiable est
[`rapport-projet.html`](./rapport-projet.html). Les champs de couverture sont
complétés; l’équipe doit confirmer si d’autres outils d’IA ont été utilisés
avant de transmettre le PDF.

## Résultats

| Vérification | Résultat |
| --- | --- |
| Flutter 3.50.1 / Dart 3.14.0 | Versions archivées dans `preuves/versions-terminal.txt` |
| `flutter test` | **56 tests réussis** le 4 décembre 2026, code de sortie 0 |
| `flutter analyze` | Aucun problème signalé le 4 décembre 2026 |
| `go test ./...` dans `backend/` | Réussi le 4 décembre 2026, code de sortie 0 |
| `go vet ./...` dans `backend/` | Réussi le 4 décembre 2026, code de sortie 0 |
| Build APK Android debug | Réussi le 4 décembre 2026 |
| Intégration admin sur le téléphone A059 (Android 17 / API 37) | Réussie sur l'ancien parcours local uniquement; à refaire avec le backend |
| Intégrations sur appareil | Preuves archivées historiques; à refaire après les changements |

## Journaux de terminal

- [`flutter-test-terminal.txt`](./flutter-test-terminal.txt) : journal historique des 33 tests Flutter; le résultat courant de 56 tests n'est pas encore archivé.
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

Les anciens tests d’intégration ont réussi sur un téléphone Android A059
(API 37). Les modifications récentes n'ont pas encore été retestées sur
appareil.

## Limites avant publication

Ces résultats valident une bêta locale, pas une version de production. Les
données doivent encore être validées par la faculté, le backend de production
HTTPS doit être configuré et testé, et l'application Android doit recevoir
son identifiant et sa signature de publication définitifs. L'administration Flutter ne contient plus de code admin local; le test
historique d'accès admin ne constitue pas une preuve d'authentification
backend.

Les valeurs secrètes, le chemin du profil Windows et le numéro de série du
téléphone sont volontairement exclus ou masqués dans ce dossier.
