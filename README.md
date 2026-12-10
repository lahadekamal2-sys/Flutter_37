# Emploi du temps — FSO

Application Flutter multiplateforme pour consulter et gérer les emplois du
temps de la Faculté des Sciences d’Oujda.

## Architecture

- `lib/domain/` : entités, règles métier et interfaces.
- `lib/data/` : SQLite, API facultative, préférences et notifications.
- `lib/presentation/` : écrans, widgets et gestion d’état avec Provider.
- `backend/` : service Go séparé, avec SQLite.

L’application utilise le stockage local lorsqu’aucune URL serveur n’est
configurée. Au premier lancement sur une base vide, elle crée un catalogue et
des séances d’exemple dans `lib/data/planning_initial_provisoire.dart`. Ces
horaires, salles et groupes sont provisoires, non officiels et à remplacer par
les données validées. Le seed ne remplace jamais une base déjà remplie. Le
backend Go reste vide au premier démarrage et doit être alimenté séparément.

## Développement

```sh
flutter pub get
flutter analyze
flutter test
```

Le serveur facultatif se lance depuis `backend/` avec `go test ./...` puis
`go run .`. Sa base est vide au premier démarrage; les instructions et routes
sont décrites dans [`backend/README.md`](./backend/README.md).

Pour connecter l’application à un serveur local :

```sh
flutter run --dart-define=SCHEDULE_API_URL=http://10.0.2.2:8080
```

`10.0.2.2` désigne la machine hôte depuis l’émulateur Android standard. Un
téléphone physique doit utiliser l’adresse réseau de l’hôte. En production,
configurer une URL HTTPS et garder les secrets exclusivement côté serveur.
