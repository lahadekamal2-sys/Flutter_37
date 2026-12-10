# Emploi du temps — FSO

Application mobile Flutter **100 % hors ligne** pour consulter et gérer les
emplois du temps de la Faculté des Sciences d’Oujda. Aucun serveur distant :
les données sont embarquées puis stockées localement sur l’appareil.

## Architecture en couches

- `lib/domain/` : entités (`Seance`, `Selection`, `Alerte`), règles métier
  (détection de changement de salle, conflits d’horaires) et contrats
  (`repositories.dart`).
- `lib/data/` : implémentations concrètes — `StockagePlanningSqflite`
  (SQLite), `StockagePlanningPreferences` (web/desktop), catalogue,
  notifications locales et `planning_initial_provisoire.dart` (données de
  départ embarquées, provisoires et à remplacer par les données officielles).
- `lib/presentation/` : écrans, widgets et gestion d’état avec `Provider`.

Le paquet `provider` notifie l’UI lors d’un changement de filière, de thème
ou de salle sans reconstruire toute l’application.

## Fonctionnement hors ligne (offline-first)

1. Au premier lancement, les données initiales de
   `planning_initial_provisoire.dart` sont écrites dans la base SQLite
   locale si celle-ci est vide.
2. Toutes les lectures et écritures (consultation, modifications admin,
   changements de salle) passent par le stockage local.
3. La bannière du planning affiche la date de dernière mise à jour locale.

## Fonctionnalités

- Sélection filière → semestre → groupe au premier lancement.
- Calendrier hebdomadaire interactif (`table_calendar`) et grille horaire.
- Notifications locales programmées 15 minutes avant la séance
  (`flutter_local_notifications`, permission Android 13+
  `POST_NOTIFICATIONS`, reprogrammation après redémarrage).
- Indicateur visuel (bordure rouge + alerte) pour les salles modifiées.
- Mode administrateur local protégé par un code fourni à la compilation.
- Thème clair/sombre/automatique et animations de splash.

## Développement

```sh
flutter pub get
flutter analyze
flutter test
```

Pour lancer l’app avec un code administrateur :

```sh
flutter run --dart-define=ADMIN_CODE=mon-code
```

Générer l’APK Android :

```sh
flutter build apk --release
```
