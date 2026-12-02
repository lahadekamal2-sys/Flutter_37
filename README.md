# Emploi du temps — FSO

Application Flutter multiplateforme pour consulter et gérer les emplois du
temps de la Faculté des Sciences d'Oujda.

## Architecture

Le code Flutter est organisé en trois couches :

| Couche | Responsabilité |
| --- | --- |
| [`lib/domain/`](./lib/domain/) | Entités, règles métier et contrats |
| [`lib/data/`](./lib/data/) | API, stockage local, préférences et notifications |
| [`lib/presentation/`](./lib/presentation/) | Écrans, widgets et providers |

Le service Go de [`backend/`](./backend/) est un processus serveur distinct,
pas une quatrième couche Flutter. Les dossiers `android/`, `ios/`, `web/`,
`linux/`, `macos/` et `windows/` sont les cibles de compilation Flutter.
`build/` et `.dart_tool/` sont générés et peuvent être recréés.

## Démarrage Flutter

Prérequis : Flutter installé. À la racine du dépôt :

```sh
flutter pub get
flutter run --dart-define-from-file=.env
```

L’application utilise les données de démonstration locales par défaut. Pour
activer la connexion administrateur de cette bêta, le fichier `.env` privé doit
contenir `ADMIN_CODE=<code-local>`. Ce fichier est ignoré par Git. Sa valeur
est intégrée au binaire lors de la compilation : ce mécanisme est réservé au
développement local, jamais à une version publiée.

Pour exécuter les tests automatisés :

```sh
flutter test
flutter analyze
```

Résultat vérifié le 2 décembre 2026 : **33 tests Flutter réussis**. `flutter
analyze` ne rapporte pas d’erreur de code, mais signale 15 avis de dépréciation
Material.

Sur un téléphone Android connecté, remplacer `DEVICE_ID` par l’identifiant
affiché par `flutter devices`, puis exécuter :

```sh
flutter test --device-id DEVICE_ID --no-uninstall --dart-define-from-file=.env integration_test/app_smoke_test.dart
flutter test --device-id DEVICE_ID --no-uninstall integration_test/notifications_smoke_test.dart
```

Les deux tests d’intégration ont réussi sur un téléphone Android A059 (API 37) :
le premier vérifie la connexion admin locale, le second demande l’autorisation
Android puis envoie une notification immédiate. Les rappels de séance sont
programmés 15 minutes avant le cours et renouvelés sur quatre semaines.
L’activation des notifications est désactivée par défaut ; l’utilisateur doit
l’activer et accorder l’autorisation du système.

## Backend et données

Le backend Go utilise SQLite comme source de vérité et expose le catalogue et
les emplois du temps. Les administrateurs peuvent ajouter, modifier et
supprimer des séances après authentification ; les changements sont conservés
dans la base SQLite.

Au premier démarrage, le serveur charge les 359 séances présentes dans le jeu
Flutter actuel. Certaines valeurs sont encore des données de bêta (par exemple
des enseignants fictifs et des horaires de démonstration) : elles ne doivent
pas être présentées comme les données officielles de la faculté avant
validation.

Pour connecter Flutter au backend, lancer l'application avec :

```sh
flutter run --dart-define=USE_DEMO_DATA=false --dart-define=SCHEDULE_API_URL=http://10.0.2.2:8080
```

`10.0.2.2` est l'adresse de l'hôte depuis l'émulateur Android standard. Un
téléphone physique doit utiliser l'adresse LAN de l'ordinateur serveur. En
production, utiliser une URL HTTPS. Les instructions détaillées du serveur,
de ses variables d'environnement et de son API sont dans
[`backend/README.md`](./backend/README.md).

## Preuves et blocages avant publication

Les journaux des tests Flutter et Go, les essais d’intégration sur téléphone
et les captures d’écran sont regroupés dans [`docs/README.md`](./docs/README.md).
Le rapport de projet PDF de 9 pages sera transmis séparément à l’enseignant.
Les champs personnels de la page de garde restent à compléter avant l’envoi.

Les essais locaux ne prouvent pas que l’application est prête pour une
publication. Avant de produire l’AAB final, conserver et vérifier les preuves
suivantes :

- **Données** : validation écrite par la faculté du planning, des groupes, des
  horaires, des enseignants et des salles. Le jeu actuel contient des valeurs
  fictives de bêta.
- **Backend** : URL HTTPS déployée, réponse `/healthz`, lecture du catalogue
  depuis un téléphone et essai admin complet en environnement de staging.
  Vérifier qu’une modification reste présente après redémarrage du serveur.
- **Sécurité et persistance** : `ADMIN_CODE` d’au moins 16 caractères stocké
  dans le gestionnaire de secrets du serveur, liste CORS de production,
  limitation des tentatives de connexion, validation des conflits côté serveur,
  volume SQLite persistant et preuve de restauration d’une sauvegarde. Ces
  points doivent être traités avant toute exposition publique.
- **Android** : identifiant d’application définitif (l’identifiant actuel est
  provisoire), nom et icône définitifs, version de publication et signature
  release dédiée. La configuration actuelle signe encore la release avec la
  clé debug : elle ne doit pas servir à publier.
- **Notifications et conformité** : test sur appareils réels, autorisation
  accordée, rappel programmé puis reçu, comportement après redémarrage,
  justification de l’usage des alarmes exactes selon les règles Google Play,
  politique de confidentialité et déclaration Data safety.
- **Livrable** : nouvel AAB release construit avec `USE_DEMO_DATA=false` et
  l’URL HTTPS de production ; vérifier sa signature et l’absence de secrets
  dans l’artefact.

Le backend de production n’est pas encore déployé/configuré dans l’application.
Pour préparer l’AAB, seulement après résolution des blocages :

```sh
flutter build appbundle --release --dart-define=USE_DEMO_DATA=false --dart-define=SCHEDULE_API_URL=https://<url-api-de-production>
```

Ne jamais transmettre le code local de bêta ni intégrer un secret serveur dans
un build de publication.

## Aperçu de la maquette version 1 :

<img width="780" height="1688" alt="1 · Profil" src="https://github.com/user-attachments/assets/ff2fd121-95d8-40f5-8b39-c6cb108f867c" />
<img width="780" height="1688" alt="4 · Notifications" src="https://github.com/user-attachments/assets/01745234-2c40-41c1-a037-344bf38c6423" />
<img width="780" height="1688" alt="3 · Détail séance" src="https://github.com/user-attachments/assets/d0c0249c-a6a8-4d97-a860-7243ec13f24c" />
<img width="780" height="1688" alt="2 · Planning" src="https://github.com/user-attachments/assets/87eb77f7-a90b-490f-af06-23f4a18ef274" />




