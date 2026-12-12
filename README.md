# Emploi du temps — FSO Oujda

Application mobile Flutter **hors ligne par défaut** permettant de consulter et gérer les emplois du temps de la Faculté des Sciences d'Oujda (Université Mohammed Ier).  
Sans configuration, l'application n'ouvre **aucune connexion réseau** : le jeu de départ embarqué est copié dans une base **SQLite** locale au premier lancement. Un serveur Go est **facultatif** (voir [docs/backend.md](docs/backend.md)).

> Projet de module *Développement Mobile* (Licence IA / DI, S5) encadré par Pr. Aissa KERKOUR EL MIAD — sujet 20 : filières et groupes, changements de salle, notifications, calendrier (`table_calendar`). Preuves de vérification : [docs/validation.md](docs/validation.md).

## Aperçu

> **À COMPLÉTER avant le rendu :** captures d'écran prises sur téléphone, à placer dans `docs/captures/` puis à lier ici (sélection filière/groupe, planning du jour, détail d'une séance avec changement de salle, alertes, console admin).

## Installer l'application

> **À COMPLÉTER :** lien de téléchargement de l'APK signé (onglet *Releases* du dépôt) une fois `flutter build apk --release` testé sur un téléphone.

---

## Fonctionnalités

### Espace Étudiant
* **Profil académique :** sélection guidée (`Filière → Semestre → Groupe`) après l'écran d'accueil animé (passable d'un tap). L'option *« Mémoriser mon profil »* permet d'accéder directement au planning aux lancements suivants.
* **Vue *Aujourd'hui* :** suivi en direct de la séance en cours (temps restant) et de la prochaine séance, filtrage par type (`Tous | Cours | TD | TP`), alerte visuelle en cas de changement de salle et indication des séances provisoires.
* **Planning complet :** navigation par **Jour**, **Grille** ou **Calendrier** (sur ±5 ans), recherche instantanée (matière, enseignant, salle), export au format **`.ics`** (RFC 5545) et copie du résumé texte.
* **Détail des salles :** affichage du bâtiment, de la capacité d'accueil et d'un **plan interactif du campus**.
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

| Membre | Rôle principal |
|---|---|
| Lahady Dine Kamal ISSOUF | Interface (présentation), tests, Git |
| Abdessamad NOUISSER | Données et serveur Go |
| Mohamed Nour LOTFI | Logique métier (domaine) |

## Déclaration d'usage de l'IA

Des outils d'IA générative ont été utilisés pendant ce projet, comme l'autorise le cahier des charges : **Claude (Anthropic)** et **GitHub Copilot**. Ils ont servi à : générer le jeu de départ et son script, écrire une partie des tests, mettre en place l'intégration continue, étendre le serveur Go (statut des séances, synchronisation, contrôle de version, limitation de débit) et découper la console d'administration.

Chaque membre a relu le code et doit pouvoir l'expliquer à l'oral. **À COMPLÉTER par chaque membre :** les parties qu'il a écrites lui-même et celles où l'IA l'a aidé (voir aussi l'historique Git : les commits assistés par l'IA portent la mention `Co-Authored-By`).
