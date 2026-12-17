# Emploi du temps — FSO Oujda

Application mobile Flutter **hors ligne par défaut** permettant de consulter et gérer les emplois du temps de la Faculté des Sciences d'Oujda (Université Mohammed Ier).  
Sans configuration, l'application n'ouvre **aucune connexion réseau** : le jeu de départ embarqué est copié dans une base **SQLite** locale au premier lancement. Un serveur Go est **facultatif** (voir [docs/backend.md](docs/backend.md)).

> Projet de module *Développement Mobile* (Licence IA / DI, S5) encadré par Pr. Aissa KERKOUR EL MIAD — sujet 20 : filières et groupes, changements de salle, notifications, calendrier (`table_calendar`). Preuves de vérification : [docs/validation.md](docs/validation.md).

## Aperçu

Captures prises sur téléphone (dossier [`docs/captures/`](docs/captures/)) :

| Sélection du profil | Aujourd'hui | Fiche de séance |
|---|---|---|
| ![Sélection](docs/captures/01-selection.png) | ![Aujourd'hui](docs/captures/02-aujourdhui.png) | ![Fiche de séance](docs/captures/03-fiche-seance.png) |

| Grille de la semaine | Alertes | Console d'administration |
|---|---|---|
| ![Grille](docs/captures/04-grille.png) | ![Alertes](docs/captures/05-alertes.png) | ![Administration](docs/captures/06-admin.png) |

> *Les images ci-dessus apparaîtront dès que les fichiers `01-selection.png` … `06-admin.png` seront déposés dans `docs/captures/`.*

## Installer l'application

1. Télécharger l'APK : onglet **Releases** du dépôt (fichier `app-release.apk`), ou, pour la dernière version de test, l'artefact `apk-test` de la dernière exécution du workflow **APK de test** dans l'onglet *Actions*.
2. Sur Android, autoriser l'installation depuis cette source, puis ouvrir le fichier.
3. Mise à jour depuis un téléphone avec adb (Windows PowerShell) :

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb install -r "C:\chemin\app-release.apk"
```

L'APK de test est signé avec une clé de test **publique** (voir le rapport, § 6.3) : il s'installe par-dessus la version précédente sans désinstaller. Ne jamais publier de clé de production.

## Livrables

| Livrable | Emplacement |
|---|---|
| Rapport de projet (Markdown et PDF) | [`docs/rapport/RAPPORT.md`](docs/rapport/RAPPORT.md) · [`docs/rapport/RAPPORT.pdf`](docs/rapport/RAPPORT.pdf) |
| Rapport individuel — Lahady Dine Kamal ISSOUF | [`docs/rapport/membre-lahady.md`](docs/rapport/membre-lahady.md) |
| Rapport individuel — Abdessamad NOUISSER | [`docs/rapport/membre-abdessamad.md`](docs/rapport/membre-abdessamad.md) |
| Rapport individuel — Mohamed Nour LOTFI | [`docs/rapport/membre-mohamed.md`](docs/rapport/membre-mohamed.md) |
| Serveur Go (documentation) | [`docs/backend.md`](docs/backend.md) |
| Preuves de vérification | [`docs/validation.md`](docs/validation.md) |

---

## Fonctionnalités

### Espace Étudiant
* **Profil académique :** sélection guidée (`Filière → Semestre → Groupe`) après l'écran d'accueil animé (passable d'un tap). L'option *« Mémoriser mon profil »* permet d'accéder directement au planning aux lancements suivants.
* **Vue *Aujourd'hui* :** suivi en direct de la séance en cours (temps restant) et de la prochaine séance, filtrage par type (`Tous | Cours | TD | TP`), alerte visuelle en cas de changement de salle et indication des séances provisoires.
* **Planning complet :** navigation par **Jour**, **Grille** ou **Calendrier** (sur ±5 ans), recherche instantanée (matière, enseignant, salle), export au format **`.ics`** (RFC 5545), copie du résumé texte et partage de la grille complète.
* **Fiche de séance :** un appui sur une séance (Aujourd'hui, Jour, Grille ou Calendrier) ouvre une fiche qui monte du bas de l'écran : matière, type, jour et horaire, salle (avec l'ancienne salle en cas de changement), enseignant et bouton de rappel.
* **Salles libres :** carte « Salles libres maintenant » sur l'écran Aujourd'hui.
* **Horaires officiels :** 8h15–9h45, 10h–11h45, 14h15–15h45 et 16h–17h45 ; la fin du dernier créneau est affichée « 18h » aux étudiants (l'administration garde l'heure réelle).
* **Plan du campus :** détail des locaux (bâtiment, capacité, plan interactif) accessible depuis l'écran Alertes.
* **Alertes et rappels locaux :**
  * Historique des notifications internes (changement de salle, annulation, rétablissement, annonce — limité aux 50 plus récentes) avec accès direct à la séance concernée.
  * Rappels programmés jusqu'à 4 semaines à l'avance (délai de 5, 10, 15 ou 30 min) via `flutter_local_notifications` (avec gestion Android 13+ et reprogrammation au redémarrage). Les rappels suivent la séance même en cas de changement de salle et se suspendent automatiquement si le cours est annulé ou non confirmé.

### Console d'administration
* **Accès sécurisé :** ouverture par un **appui long sur le blason FSO** (écran de sélection ou profil), protégée par un code local chiffré (**SHA-256 salé**), blocage progressif après erreurs et verrouillage automatique après 5 minutes d'inactivité.
* **Gestion complète (5 onglets) :** *Aperçu*, *Filières & Clonage*, *Séances*, *Locaux* et *Système*.
* **Contrôle et traçabilité :** détection des conflits (salles/horaires) en temps réel, journal d'audit des modifications et export/import complet en JSON.

### Expérience utilisateur
* **Interface adaptive (`FsoShell`) :** barre de navigation inférieure sur mobile et barre latérale sur tablette/bureau.
* **Trilingue & Thèmes :** disponible en **Français**, **English** et **العربية** (bascule RTL automatique), avec thèmes *Clair*, *Sombre* et *Système*.

---

## Architecture du projet

Le code suit une séparation en trois couches sous `lib/` :

* **`lib/domain/` :** entités métier (`Seance`, `Selection`, `Alerte`, `LocalSalle`), contrats des dépôts (`repositories.dart`) et logique pure (calcul des statuts en direct, détection de collisions, export `.ics`, identifiants de rappels FNV-1a).
* **`lib/data/` :** persistance locale via **SQLite v6** (`StockagePlanningSqflite`) avec repli sur `SharedPreferences` (desktop/web), gestion de la sécurité administrateur (`admin_code.dart`, `admin_repository.dart`), notifications locales et chargement du jeu de départ ([`assets/data/seed.json`](assets/data/seed.json), généré par `tool/generer_seed.py`). Les données sont des données de démonstration, à remplacer par les emplois du temps officiels.
* **`lib/presentation/` :** 8 écrans, coquille responsive (`FsoShell`), thème (`app_theme.dart`), traductions (`langues.dart`) et gestion d'état via `provider`. La console d'administration (`admin_screen.dart`) est découpée en un fichier par onglet dans `lib/presentation/admin/`.
* **`backend/` :** serveur Go facultatif (API REST, SQLite, session administrateur). Voir [docs/backend.md](docs/backend.md).
* **`tool/generer_seed.py` :** génère `assets/data/seed.json` (6 filières, 30 groupes, 386 séances de démonstration, sans conflit de salle, d'enseignant ou de groupe).

### Polices embarquées
Les polices **Manrope** (400–800) et **IBM Plex Sans Arabic** (400, 700) sont directement intégrées à l'APK via les paquets `bawarii_ui` et `nadeem_font` (aucun téléchargement requis au lancement). Leur déclaration se trouve dans `pubspec.yaml`.

---

## Installation et commandes

```bash
# Installer les dépendances
flutter pub get

# Vérifier l'analyse statique (0 erreur attendue)
flutter analyze

# Lancer la suite de tests
flutter test

# Compiler l'APK de production
flutter build apk --release

# Serveur Go (facultatif)
cd backend && go vet ./... && go test ./...
```

La CI GitHub (`.github/workflows/ci.yml`) lance `flutter analyze`, `flutter test`, `gofmt`, `go vet` et `go test` à chaque push.

---

## Équipe

| Membre | Compte GitHub | Rôle principal | Rapport individuel |
|---|---|---|---|
| Lahady Dine Kamal ISSOUF | `lahadekamal2-sys` | Interface (présentation), tests, Git | [lire](docs/rapport/membre-lahady.md) |
| Abdessamad NOUISSER | `nouisser25` | Données et serveur Go | [lire](docs/rapport/membre-abdessamad.md) |
| Mohamed Nour LOTFI | `LMN-UMP` | Logique métier (domaine) | [lire](docs/rapport/membre-mohamed.md) |

## Déclaration d'usage de l'IA

Des outils d'IA générative ont été utilisés, comme l'autorise le cahier des charges : **Claude (Anthropic)**, via Claude Code, et **GitHub Copilot**. Une autre IA conversationnelle a été consultée uniquement pour des conseils de design (aucun code repris).

| Domaine | Rôle de l'IA | Contrôle humain |
|---|---|---|
| Jeu de départ | script `tool/generer_seed.py` et `seed.json` | structure et créneaux définis par l'équipe, cohérence testée |
| Serveur Go | extension du serveur d'Abdessamad (statuts, `/sync`, 409, 429, import du seed) | revue par PR, tests Go en CI |
| Interface | refonte visuelle itérative, fiche de séance, salles libres, console admin | décisions de design prises par Lahady sur captures réelles |
| Tests, CI, APK | une partie des tests, workflows GitHub Actions, signature de test | CI verte exigée, test sur téléphone |
| Fusion des PR | résolution des conflits (`TypeSeance`, client API) | validation par Lahady |
| Documentation | README et rapports | relecture par chaque membre |

Les commits assistés par l'IA portent la mention `Co-Authored-By: Claude …`. Aucun secret n'est publié : le seul fichier de clé présent est un keystore de **test** public. Chaque membre a relu le code et peut l'expliquer ; la part personnelle de chacun est détaillée dans son rapport individuel et dans le [rapport de projet](docs/rapport/RAPPORT.md#9-déclaration-dusage-de-lia).
