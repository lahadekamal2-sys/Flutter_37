# Emploi du temps — FSO Oujda

Application mobile Flutter **100 % hors ligne** pour consulter et gérer les
emplois du temps de la Faculté des Sciences d'Oujda (Université Mohammed
Ier). Aucun serveur distant, aucune permission réseau : les données sont
embarquées puis stockées localement sur l'appareil (SQLite).

Implémentée conformément à la **Fiche Technique Complète** — voir
[`docs/fiche_technique.md`](docs/fiche_technique.md) — après un audit
d'incohérences documenté dans
[`docs/diagnostic.md`](docs/diagnostic.md).

## Fonctionnalités

- **Splash FSO** animé 1650 ms (mortier universitaire en `CustomPaint`,
  cascade F S O, sans sous-titre ni barre décorative, skippable d'un tap).
- **Sélection** filière → semestre → groupe (tiroirs du bas à coches,
  cascade de réinitialisation). La sélection est proposée après le splash
  tant que « Mémoriser mon profil » n'est pas activé; sinon le planning s'ouvre
  directement après l'animation.
- **Coquille `FsoShell`** responsive : barre basse fondue translucide
  (< 860 px, flou 16, sans pilule) avec une icône calendrier ; barre latérale
  246 px sur tablette/bureau.
- **Aujourd'hui** : tuiles en direct (décompte « En cours · Reste X min »),
  accents distincts pour les cours, TD et TP, segment `[Tous | Cours | TD | TP]`,
  cloche de rappel rapide, carte
  « Prochaine séance », bandeau rouge si salle modifiée et mention des
  séances estimées (sans rappel avant confirmation).
- **Planning** : modes Jour · Grille · Calendrier, recherche instantanée
  normalisée (matière, enseignant, salle), marqueurs colorés par type,
  calendrier navigable sur une fenêtre de cinq ans avant/après l'année
  courante, **export `.ics`** (RFC 5545) + résumé copiable.
- **Alertes typées** (changement de salle, annulation, rétablissement,
  annonce) plafonnées à 50, filtres, « Voir la séance ».
- **Rappels** programmés 4 semaines à l'avance, délais 5/10/15/30 min,
  identifiants **FNV-1a**, clé **sans salle** (un changement de salle garde
  le rappel), suspension automatique des séances annulées ou estimées.
- **Détail** avec bâtiment & capacité et **plan du campus** (`CustomPainter`).
- **Console d'administration cachée** (appui long sur le blason) :
  code local **SHA-256 salé**, blocage progressif, verrouillage auto 5 min,
  5 onglets (Aperçu, Filières & Clonage, Séances, Locaux, Système),
  détection de collisions en temps réel, journal d'audit, sauvegarde JSON
  complète.
- **Trilingue** français / English / العربية avec RTL automatique.
- Thème clair / sombre / automatique (palette exacte de la fiche).
- Notifications locales (`flutter_local_notifications`, permission Android
  13+ `POST_NOTIFICATIONS`, reprogrammation après redémarrage).

## Architecture en couches

- `lib/domain/` : entités (`Seance`, `Selection`, `Alerte`, `LocalSalle`),
  règles métier pures (horaires, statuts en direct, collisions, export
  `.ics`, rappels) et contrats (`repositories.dart`).
- `lib/data/` : implémentations — SQLite v6 (`StockagePlanningSqflite` :
  plannings, séances, synchronisations, catalogue, locaux, journal), repli
  SharedPreferences (bureau/web), verrou administrateur (`admin_code.dart`),
  dépôt d'administration (`admin_repository.dart`), notifications locales,
  données provisoires IA S5 chargées depuis
  [`assets/data/planning_ia_s5.json`](assets/data/planning_ia_s5.json).
  Les séances estimées restent signalées jusqu'à confirmation par
  l'administration; l'initialisation ne remplace un planning existant que
  lorsqu'il correspond encore exactement à l'ancien brouillon.
- `lib/presentation/` : écrans (8), `FsoShell`, design system
  (`app_theme.dart`), langues (`langues.dart`), widgets partagés et
  gestion d'état avec `provider`.

## Polices (fiche §1)

`Manrope` (400–800) et `IBM Plex Sans Arabic` (400 et 700) sont **embarquées
dans l'APK** via les paquets `bawarii_ui` et `nadeem_font` (aucun
téléchargement au lancement, aucun binaire dans ce dépôt) et vérifiées par
un test dédié. Détails : [`docs/polices.md`](docs/polices.md).

## Développement

```sh
flutter pub get
flutter analyze   # 0 erreur
flutter test      # suite complète
flutter build apk --release
```

La console d'administration s'ouvre par un **appui long sur le blason**
(écran de sélection ou profil) : le code est configuré localement à la
première ouverture — rien à passer à la compilation.
