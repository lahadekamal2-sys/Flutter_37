# Emploi du temps FSO

[![CI](https://github.com/lahadekamal2-sys/flutter_37/actions/workflows/ci.yml/badge.svg)](https://github.com/lahadekamal2-sys/flutter_37/actions/workflows/ci.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Go](https://img.shields.io/badge/Go-backend%20optionnel-00ADD8?logo=go&logoColor=white)
![Plateforme](https://img.shields.io/badge/Android-APK-3DDC84?logo=android&logoColor=white)

Application mobile pour consulter l'emploi du temps de la **Faculté des Sciences d'Oujda** par filière, semestre et groupe, être alerté des changements de salle et des annulations, et programmer des rappels avant chaque séance.

**Fonctionne entièrement hors ligne** : les données sont embarquées et stockées sur le téléphone. Aucune connexion réseau n'est ouverte tant qu'aucun serveur n'est configuré.

> Les données incluses (6 filières, 30 groupes, 386 séances) sont des **données de démonstration inventées**, à remplacer par les emplois du temps officiels.

## Captures d'écran

| Sélection du profil | Aujourd'hui | Fiche de séance |
|---|---|---|
| ![Sélection du profil](docs/captures/01-selection.png) | ![Écran Aujourd'hui](docs/captures/02-aujourdhui.png) | ![Fiche de séance](docs/captures/03-fiche-seance.png) |

| Grille de la semaine | Alertes | Console d'administration |
|---|---|---|
| ![Grille](docs/captures/04-grille.png) | ![Alertes](docs/captures/05-alertes.png) | ![Administration](docs/captures/06-admin.png) |

## Télécharger

Dernier APK Android : **[Releases → app-release.apk](https://github.com/lahadekamal2-sys/flutter_37/releases/latest)**

Ouvrir le fichier sur le téléphone et autoriser l'installation depuis cette source. Les mises à jour s'installent par-dessus la version précédente.

## Fonctionnalités

**Étudiant**
- **Profil** : sélection guidée Filière → Semestre → Groupe, mémorisable pour accéder directement au planning.
- **Aujourd'hui** : séance en cours avec temps restant, prochaine séance, filtres *Tous / Cours / TD / TP* avec compteurs, salles libres en ce moment.
- **Planning** : vues **Jour**, **Grille** de la semaine et **Calendrier** (`table_calendar`), recherche (matière, enseignant, salle), export `.ics`, partage de la grille.
- **Fiche de séance** : un appui sur une séance, où que ce soit, ouvre une fiche avec matière, type, horaire, salle (et ancienne salle si elle a changé), enseignant et bouton de rappel.
- **Alertes** : historique des changements de salle, annulations et annonces, avec accès à la séance concernée et au plan du campus.
- **Rappels** : notifications locales 5, 10, 15 ou 30 minutes avant une séance, programmées jusqu'à 4 semaines à l'avance, mises à jour si la séance change ou est annulée.
- **Personnalisation** : français, anglais, arabe (interface en droite-gauche), thèmes clair, sombre ou automatique.

**Administration**
- Accès par appui long sur le blason FSO, protégé par un code (haché SHA-256 salé, blocage progressif après erreurs, verrouillage après 5 minutes d'inactivité).
- Gestion des filières, séances et locaux, détection des conflits de salle, d'enseignant et de groupe, journal d'audit, annonces, export et import JSON.

**Horaires** : 8h15–9h45, 10h–11h45, 14h15–15h45, 16h–17h45 (le dernier créneau est affiché jusqu'à 18h aux étudiants).

## Comment ça fonctionne

```
 ┌──────────────────────────── lib/ ─────────────────────────────┐
 │  presentation   écrans, thème, langues, état (Provider)       │
 │        │                                                      │
 │        ▼                                                      │
 │  domain         entités + règles métier en Dart pur           │
 │        ▲        (planning, collisions, rappels, recherche)    │
 │        │                                                      │
 │  data           SQLite (sqflite) · SharedPreferences ·        │
 │                 jeu de départ · client API (optionnel)        │
 └───────────────────────────────────────────────────────────────┘
                                   │ optionnel
                                   ▼
                       backend/  serveur Go + SQLite
```

1. **Premier lancement** : le jeu de départ `assets/data/seed.json` est importé dans la base SQLite locale.
2. **Utilisation** : les écrans lisent le planning via des fournisseurs d'état (`Provider`) qui s'appuient sur des dépôts définis dans le domaine ; la logique (séance en cours, prochaine séance, salles libres, collisions) est du Dart pur, testé sans interface.
3. **Changements** : quand un planning est rechargé, l'ancienne et la nouvelle version sont comparées ; une salle modifiée ou une séance annulée génère une alerte et met à jour les rappels.
4. **Serveur facultatif** : avec `--dart-define=SCHEDULE_API_URL=http://<ip>:8080`, l'application utilise l'API Go (avec cache hors ligne) pour partager les modifications de l'administration entre appareils. Voir [docs/backend.md](docs/backend.md).

### Structure du dépôt

| Dossier | Contenu |
|---|---|
| `lib/domain/` | entités, contrats des dépôts, règles métier |
| `lib/data/` | SQLite, jeu de départ, notifications, client API |
| `lib/presentation/` | écrans, widgets, thème, traductions, console d'administration |
| `backend/` | serveur Go facultatif (API REST, SQLite, sessions) |
| `assets/data/seed.json` | jeu de départ, généré par `tool/generer_seed.py` |
| `test/` | tests unitaires, de widgets et de données |
| `.github/workflows/` | CI et construction de l'APK de test |

## Qualité et preuves

- **Intégration continue** à chaque push : `flutter analyze` et `flutter test`, puis `gofmt`, `go vet` et `go test` pour le serveur. Le badge en tête de page indique l'état courant.
- Plus de 150 tests Flutter et une vingtaine de tests Go : règles métier, stockage, client API, écrans, console d'administration, cohérence du jeu de départ (aucun conflit de salle, d'enseignant ou de groupe).
- Preuves d'exécution : [docs/validation.md](docs/validation.md).
- **Confidentialité** : aucune donnée personnelle collectée, profil conservé sur l'appareil. Aucun secret dans le dépôt ; l'APK de test est signé avec une clé de test publique.

## Lancer le projet

```bash
flutter pub get
flutter analyze
flutter test
flutter run                     # appareil ou émulateur
flutter build apk --release     # APK de production

# Serveur Go (facultatif)
cd backend && go vet ./... && go test ./...
```

Pour régénérer les données de démonstration : `python3 tool/generer_seed.py`.

## Rapports

- [Rapport de projet (PDF)](docs/rapport/RAPPORT.pdf) · [version Markdown](docs/rapport/RAPPORT.md)
- Rapports individuels : [Lahady](docs/rapport/individuels/lahady.pdf) · [Abdessamad](docs/rapport/individuels/abdessamad.pdf) · [Mohamed](docs/rapport/individuels/mohamed.pdf)

## Équipe

Projet du module *Développement Mobile* (Licence IA / DI, S5 — FSO Oujda), encadré par Pr. Aissa KERKOUR EL MIAD.

| Membre | Rôle |
|---|---|
| Lahady Dine Kamal ISSOUF ([@lahadekamal2-sys](https://github.com/lahadekamal2-sys)) | Interface, tests, Git |
| Abdessamad NOUISSER ([@nouisser25](https://github.com/nouisser25)) | Données et serveur Go |
| Mohamed Nour LOTFI ([@LMN-UMP](https://github.com/LMN-UMP)) | Logique métier |

*Des outils d'IA générative (Claude, GitHub Copilot) ont été utilisés et sont déclarés ; les commits concernés portent la mention `Co-Authored-By`.*
