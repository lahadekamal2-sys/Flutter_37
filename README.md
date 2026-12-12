# Emploi du temps — FSO Oujda

Application mobile Flutter **100 % hors ligne** permettant de consulter et gérer les emplois du temps de la Faculté des Sciences d'Oujda (Université Mohammed Ier).  
L'application ne nécessite aucune permission réseau ni serveur distant : toutes les données sont embarquées puis stockées localement sur l'appareil via **SQLite**.

> Projet validé et stabilisé après un audit d'incohérences documenté dans [docs/diagnostic.md](docs/diagnostic.md).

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
* **`lib/presentation/` :** 8 écrans, coquille responsive (`FsoShell`), thème (`app_theme.dart`), traductions (`langues.dart`) et gestion d'état via `provider`.

### Polices embarquées
Les polices **Manrope** (400–800) et **IBM Plex Sans Arabic** (400, 700) sont directement intégrées à l'APK via les paquets `bawarii_ui` et `nadeem_font` (aucun téléchargement requis au lancement). Détails dans [docs/polices.md](docs/polices.md).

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
