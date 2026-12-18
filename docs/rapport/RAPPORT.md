---
title: "Emploi du temps FSO — Rapport de projet"
subtitle: "Module Développement Mobile · Licence IA / DI · Semestre 5 · Sujet 20"
author: "Équipe 37 — Lahady Dine Kamal ISSOUF, Abdessamad NOUISSER, Mohamed Nour LOTFI"
date: "Faculté des Sciences d'Oujda — Université Mohammed Ier — Encadrant : Pr. Aissa KERKOUR EL MIAD"
---

# Résumé

Ce rapport présente **Emploi du temps FSO**, une application mobile Flutter qui permet aux étudiants de la Faculté des Sciences d'Oujda de consulter leur emploi du temps par filière, semestre et groupe, d'être alertés des changements de salle et des annulations, et de programmer des rappels avant chaque séance. Elle répond au sujet 20 du module Développement Mobile (filières/groupes, changements de salle, notifications, calendrier avec `table_calendar`).

Trois choix structurent le projet :

1. **Hors ligne d'abord.** L'application fonctionne sans connexion : un jeu de départ embarqué est copié dans une base SQLite locale au premier lancement. Aucune requête réseau n'est émise tant qu'aucun serveur n'est configuré.
2. **Architecture en trois couches** (domaine pur, données, présentation) qui permet de tester la logique métier sans interface et de répartir le travail entre trois personnes sans conflits.
3. **Serveur Go facultatif** pour partager les modifications de l'administration entre appareils (API REST, SQLite, session administrateur, synchronisation).

Les données affichées sont **des données de démonstration inventées** (6 filières, 30 groupes, 386 séances sans conflit) : elles seront remplacées par les emplois du temps officiels. Le projet est vérifié par une intégration continue (analyse statique, 156 tests Flutter, tests Go) et livré avec un APK installable.

# 1. Introduction

## 1.1 Contexte et problème

À la FSO, les emplois du temps sont publiés sous forme d'affiches ou de documents que l'on retrouve difficilement, et les changements de dernière minute (salle modifiée, séance annulée, enseignant absent) circulent par des messages dispersés. L'étudiant doit donc chercher sa filière, son groupe puis la bonne ligne du tableau, chaque jour, et risque de manquer un changement.

## 1.2 Objectifs

| Objectif | Traduction dans l'application |
|---|---|
| Trouver son planning vite | Sélection guidée Filière → Semestre → Groupe, profil mémorisé |
| Savoir ce qui se passe maintenant | Écran *Aujourd'hui* : séance en cours, prochaine séance, salles libres |
| Voir la semaine d'un coup d'œil | Planning en vues Jour, Grille et Calendrier |
| Ne pas rater un changement | Alertes (changement de salle, annulation, annonce) et rappels locaux |
| Fonctionner partout | Mode 100 % hors ligne, serveur optionnel |
| Gérer les données | Console d'administration protégée par code |

## 1.3 Contraintes du cahier des charges

* Framework Flutter, composant `table_calendar` ;
* dépôt Git avec au moins 15 commits significatifs (environ 5 par membre), chaque membre poussant depuis son propre compte via des Pull Requests ;
* README avec captures d'écran, APK installable, rapport de 15 à 25 pages, vidéo de 3 à 5 minutes, diaporama ;
* usage des outils d'IA autorisé **à condition d'être déclaré** ; chaque membre doit pouvoir expliquer l'ensemble du code à l'oral.

## 1.4 Organisation de l'équipe

| Membre | Responsabilité | Couche principale |
|---|---|---|
| Lahady Dine Kamal ISSOUF | Interface, tests, gestion Git, intégration continue | `lib/presentation/`, `test/`, `.github/` |
| Abdessamad NOUISSER | Données et serveur Go | `backend/`, `lib/data/api_*` |
| Mohamed Nour LOTFI | Logique métier | `lib/domain/` |

Le travail a été fait sur des branches personnelles puis fusionné dans `main` par Pull Request (PR #7 pour le domaine, PR #8 pour le serveur, PR #9 pour les types et la validation), ce qui a produit un historique lisible.

# 2. Présentation de l'application

## 2.1 Parcours de l'étudiant

1. **Écran d'ouverture** animé (logo FSO), passable d'un tap.
2. **Sélection du profil** : filière, semestre, groupe ; la case « Mémoriser mon profil » permet d'arriver directement sur le planning aux lancements suivants.
3. **Aujourd'hui** : bannière (logo, `IA · S5 · G1`, date), filtres *Tous / Cours / TD / TP*, séances du jour, carte *Prochaine séance* et carte *Salles libres maintenant*.
4. **Planning** : vues Jour, Grille (semaine complète, samedi inclus) et Calendrier (`table_calendar`), recherche instantanée, export `.ics` et partage de la grille.
5. **Alertes** : historique des changements avec accès direct à la séance, rappels programmés.
6. **Profil** et **Paramètres** : langue (français, anglais, arabe avec bascule droite-gauche), thème clair/sombre/système, rappels, aide, confidentialité, à propos.

Un appui sur n'importe quelle séance (Aujourd'hui, Jour, Grille, Calendrier) ouvre une **fiche rapide** qui monte du bas de l'écran : matière, type (CM/TD/TP), jour et horaire, salle (avec l'ancienne salle barrée en cas de changement), enseignant et bouton de rappel.

*Figure 1 – Parcours de l'étudiant (captures de l'application installée sur téléphone).*

<table class="fig"><tr><td><img src="../captures/01-selection.png" style="width:100%"><br><small>Sélection du profil</small></td><td><img src="../captures/02-aujourdhui.png" style="width:100%"><br><small>Aujourd'hui</small></td><td><img src="../captures/03-fiche-seance.png" style="width:100%"><br><small>Fiche de séance</small></td></tr></table>

<table class="fig"><tr><td><img src="../captures/04-grille.png" style="width:100%"><br><small>Grille de la semaine</small></td><td><img src="../captures/05-alertes.png" style="width:100%"><br><small>Alertes</small></td><td><img src="../captures/08-salles-libres.png" style="width:100%"><br><small>Salles libres</small></td></tr></table>

<table class="fig"><tr><td><img src="../captures/09-calendrier.png" style="width:100%"><br><small>Calendrier</small></td><td><img src="../captures/11-profil.png" style="width:100%"><br><small>Profil</small></td><td><img src="../captures/06-admin.png" style="width:100%"><br><small>Console d'administration</small></td></tr></table>

## 2.2 Fonctionnalités détaillées

**Séance en cours, prochaine séance et salles libres.** Les règles « quelle est la séance en cours », « quelle est la prochaine », « quelles salles sont libres » sont du code pur (`regles_planning.dart`), testé indépendamment de l'écran. Sur l'écran *Aujourd'hui*, une ligne « Salles libres » ouvre un écran dédié qui regroupe les locaux par bâtiment (Amphithéâtres, Bloc C, Bloc D…) : les salles libres sont en couleur, les occupées estompées. Hors des heures de cours, toutes les salles sont libres.

**Changement de salle et annulation.** Une séance porte une `ancienneSalle` quand sa salle a changé et un drapeau `annulee`. L'interface les signale par une teinte rouge discrète et un badge ; une séance annulée n'entre plus dans la détection de collisions et ses rappels sont suspendus.

**Rappels locaux.** `flutter_local_notifications` programme un rappel 5, 10, 15 ou 30 minutes avant la séance, jusqu'à quatre semaines à l'avance. Les identifiants sont calculés par hachage FNV-1a pour retrouver et annuler un rappel précis ; les rappels sont reprogrammés au redémarrage du téléphone (Android 13 et plus inclus).

**Horaires officiels.** Les quatre créneaux quotidiens sont 8h15–9h45, 10h–11h45, 14h15–15h45 et 16h–17h45. Comme certains enseignants dépassent, la fin du dernier créneau est **affichée « 18h »** aux étudiants (fonction `horaireAffiche`), alors que la console d'administration conserve l'heure réelle 17h45.

**Console d'administration.** Ouverte par un appui long sur le blason FSO (écran de sélection ou profil), elle est protégée par un code local conservé sous forme de **hachage SHA-256 salé**, avec blocage progressif après erreurs et verrouillage automatique après cinq minutes d'inactivité. Cinq onglets : *Aperçu* (indicateurs animés, activité récente), *Filières*, *Séances*, *Locaux* et *Système* (annonces, changement du code, export/import JSON). Chaque modification est inscrite dans un journal d'audit, et les conflits de salle, d'enseignant et de groupe sont détectés avant l'enregistrement.

**Interface.** Les cartes de séances sont légèrement translucides, les sélecteurs (filtres Tous/Cours/TD/TP, vues Jour/Grille/Calendrier, onglets des alertes) utilisent une pastille qui glisse d'un choix à l'autre, et les éléments d'un écran apparaissent en cascade (260 ms, décalage de 45 ms). La bascule entre onglets est instantanée afin de rester fluide.

**Accessibilité et personnalisation.** Trois langues (dont l'arabe en écriture de droite à gauche), trois thèmes, polices embarquées (Manrope et IBM Plex Sans Arabic) donc rendu identique hors ligne, interface adaptative (barre inférieure sur mobile, latérale sur tablette).

# 3. Conception

## 3.1 Architecture en trois couches

```
lib/
├── domain/          ← Dart pur, aucune dépendance Flutter
│   ├── entities/      Seance, Selection, Alerte, LocalSalle, TypeSeance, JourSemaine
│   ├── regles/        planning, validation, recherche, rappels, export
│   └── repositories.dart   (contrats)
├── data/            ← persistance et réseau
│   ├── SQLite (sqflite) + repli SharedPreferences
│   ├── jeu_de_depart.dart  (import de assets/data/seed.json)
│   └── api_*_repository.dart, schedule_api_client.dart  (serveur optionnel)
└── presentation/    ← écrans, thème, traductions, Provider
    ├── accueil / planning / profil / notifications / paramètres
    ├── admin/ (un fichier par onglet)
    └── widgets/ (fiche de séance, salles libres, logo…)
```

**Règle de dépendance :** la présentation dépend du domaine et des contrats, jamais l'inverse. Les dépôts (`CatalogueRepository`, `PlanningRepository`…) sont des interfaces du domaine ; la couche données fournit des implémentations locales (SQLite) et réseau (API). Le choix entre les deux se fait dans `main.dart` : si l'adresse `SCHEDULE_API_URL` est définie à la compilation, on utilise l'API (avec cache hors ligne) ; sinon, le stockage local.

Cette séparation a eu un bénéfice direct pour l'équipe : Mohamed pouvait écrire et tester les règles de validation sans écran, Abdessamad le serveur sans toucher à l'interface, et l'interface consommait des contrats stables.

## 3.2 Modèle de données

| Entité | Champs principaux |
|---|---|
| `Selection` | filière, semestre, groupe (clé de planning) |
| `Seance` | id, jour (0 = lundi … 5 = samedi), type (`CM`, `Cours`, `TD`, `TP`), matière, enseignant, horaire (`HH:mm - HH:mm`), salle, ancienneSalle, annulee, provisoire |
| `LocalSalle` | id, noms fr/en/ar, bâtiment, étage, capacité, type, position sur le plan |
| `Alerte` | type (salle, annulation, rétablissement, annonce), séance concernée, date, lue |
| `TypeSeance` | énumération `cm`, `cours`, `td`, `tp` avec la propriété `estCours` (CM ou Cours) |

Le planning d'un groupe est une table `jour → liste de séances` (`PlanningParJour`). Les horaires sont stockés au format texte `HH:mm - HH:mm` ; la fonction `lireHoraire` accepte tout horaire bien formé afin de ne jamais rejeter une donnée existante, tandis que `creneauxProposes` ne sert qu'à proposer des choix dans le formulaire.

## 3.3 Persistance

* **SQLite (version 6)** via `sqflite` : tables de plannings, catalogue, locaux, alertes, journal d'audit.
* **Repli `SharedPreferences`** sur les plateformes sans SQLite (bureau, web).
* **Jeu de départ** : au premier lancement, `assets/data/seed.json` est importé de façon atomique dans le stockage local. Le fichier est produit par `tool/generer_seed.py`, un générateur **déterministe** qui garantit qu'aucune salle, aucun enseignant et aucun groupe n'est utilisé deux fois au même créneau. Si le placement échoue avec un paramètre de décalage, le script en essaie un autre jusqu'à trouver un planning sans conflit.
* **Stockage sécurisé** (`flutter_secure_storage`) pour les secrets de session côté API.

## 3.4 Gestion d'état

Le paquet `provider` expose des `ChangeNotifier` : `PlanningProvider` (planning du groupe, recherche, détection des changements), `RappelsProvider` (alertes et notifications locales), un fournisseur de réglages (langue, thème, préférences) et un fournisseur d'administration. Les écrans ne parlent qu'aux fournisseurs, qui parlent aux dépôts du domaine.

## 3.5 Interface et design

La charte repose sur peu d'éléments : fond du thème (clair ou sombre) sans cartes superposées, typographie Manrope en graisse forte pour les titres, et une seule couleur d'accent par type de séance (CM, TD, TP) appliquée à l'étiquette uniquement. Les blocs de la grille sont neutres, fusionnés avec le fond ; seules les séances modifiées ou annulées portent une teinte rouge. Les animations (ouverture, apparition en cascade, compteurs de l'administration) sont courtes (de l'ordre de 300 à 1 050 ms) pour rester discrètes.

Le design a été itéré à partir de captures d'écran réelles de l'application installée sur téléphone : suppression des textes redondants (« Bienvenue », date déjà présente dans la navigation), horaires sur une seule ligne, compteurs sur les filtres, bannière sans carte.

# 4. Construire l'application pas à pas

Cette partie décrit, dans l'ordre où nous l'avons réalisé, comment l'application est construite, avec les extraits de code qui comptent le plus. Elle sert aussi de guide de lecture pour l'oral.

## 4.1 Étape 1 — Créer le projet et poser la structure

```bash
flutter create emploi_du_temps
```

On crée immédiatement les trois dossiers `lib/domain`, `lib/data`, `lib/presentation`, et le dossier `assets/data/` pour le jeu de départ. Les dépendances importantes déclarées dans `pubspec.yaml` :

| Paquet | Usage |
|---|---|
| `provider` | gestion d'état |
| `table_calendar` | vue Calendrier (exigence du sujet) |
| `sqflite`, `shared_preferences` | stockage local (SQLite et repli) |
| `flutter_local_notifications`, `timezone` | rappels programmés |
| `intl`, `flutter_localizations` | dates et langues, y compris l'arabe |
| `crypto` | hachage SHA-256 du code administrateur |
| `http`, `flutter_secure_storage` | client du serveur optionnel et secrets de session |
| `share_plus` | partage de la grille |

## 4.2 Étape 2 — Écrire le domaine (Dart pur)

On commence par les **entités** (`Seance`, `Selection`, `LocalSalle`, `Alerte`) puis par les **règles**, sans aucune dépendance à Flutter, pour pouvoir les tester en quelques millisecondes.

**Lecture d'un horaire et chevauchement.** Tout repose sur la conversion de `"08:15 - 09:45"` en minutes depuis minuit :

```dart
bool horairesSeChevauchent(String a, String b) {
  final x = lireHoraire(a);
  final y = lireHoraire(b);
  if (x == null || y == null) return a == b;
  return x.debut < y.fin && y.debut < x.fin;
}
```

Deux intervalles se chevauchent si chacun commence avant que l'autre ne finisse. Cette seule fonction sert à la détection de collisions dans l'administration, dans le serveur (version Go équivalente) et dans le test du jeu de départ.

**Séances en cours et salles libres.** La logique de l'écran *Aujourd'hui* tient en deux fonctions pures :

```dart
Iterable<Seance> seancesEnCours(plannings, DateTime maintenant) sync* {
  final jour = indiceJourPlanning(maintenant);
  if (jour == null) return;                    // dimanche : rien
  final minute = maintenant.hour * 60 + maintenant.minute;
  for (final planning in plannings) {
    for (final seance in planning[jour] ?? const <Seance>[]) {
      if (seance.annulee) continue;            // annulée : ignorée
      final h = lireHoraire(seance.horaire);
      if (h != null && h.debut <= minute && minute < h.fin) yield seance;
    }
  }
}
```

`sallesLibres` retire de la liste des locaux ceux qu'occupe une séance en cours. Comme elle prend l'heure en paramètre (`maintenant`), les tests peuvent simuler n'importe quel instant sans attendre.

**Détection des changements de salle.** Quand un planning est rechargé, `detecterChangementsSalle` compare l'ancienne et la nouvelle version : chaque séance est identifiée par une clé (son `id`, sinon jour + type + matière + enseignant + horaire) et, si la salle diffère, un changement est produit et transformé en alerte.

**Identifiant de rappel stable.** Pour annuler précisément un rappel, il faut un identifiant qui ne change jamais pour une même séance. On le calcule par hachage FNV-1a de la clé de la séance :

```dart
int idNotification(String cle, int semaine) {
  var empreinte = 0x811c9dc5;
  for (final unite in cle.codeUnits) {
    empreinte = ((empreinte ^ unite) * 0x01000193) & 0xffffffff;
  }
  return (empreinte % 100000000) * 10 + semaine;
}
```

## 4.3 Étape 3 — Données : stockage local et jeu de départ

La couche données implémente les contrats du domaine :

1. `StockagePlanningSqflite` écrit les plannings dans SQLite ; `StockagePlanningPreferences` fait de même avec `SharedPreferences` quand SQLite n'est pas disponible.
2. Au premier lancement, `initialiserJeuDeDepartSiNecessaire` lit `assets/data/seed.json` et remplit catalogue, plannings et locaux **en une seule opération** ; les lancements suivants ne refont rien.
3. `main.dart` choisit les dépôts : si `SCHEDULE_API_URL` est défini, dépôts API avec cache ; sinon dépôts locaux.

```dart
const apiUrl = String.fromEnvironment('SCHEDULE_API_URL');
// vide  → stockage local uniquement, aucune connexion réseau
// rempli → ApiCatalogueRepository / ApiPlanningRepository (+ cache hors ligne)
```

## 4.4 Étape 4 — Fournisseurs d'état

Chaque `ChangeNotifier` encapsule un dépôt et expose un état simple à l'interface (liste de séances, chargement, erreur). Exemple de flux : l'utilisateur tire l'écran vers le bas → `AccueilScreen` appelle `planning.charger(selection)` → le fournisseur lit le dépôt → compare à l'ancien planning → crée des alertes si une salle a changé → `notifyListeners()` → l'écran se redessine.

## 4.5 Étape 5 — Écrans

* **Sélection** : trois listes liées (filière → semestres → groupes) et case de mémorisation.
* **Aujourd'hui** : `Column` d'une bannière, d'un segment de filtres avec compteurs, de tuiles (`TuileSeance`) et de cartes (*Prochaine séance*, *Salles libres*). Un `Timer` actualise l'heure chaque minute pour que la séance en cours et la durée restante restent justes.
* **Planning** : trois vues sur les mêmes données — liste par jour, grille hebdomadaire (colonnes = jours, lignes = créneaux officiels) et `TableCalendar` pour naviguer sur ±5 ans.
* **Fiche de séance** : un seul composant, `ouvrirFeuilleSeance`, appelé de **tous** les écrans. Le fait de n'avoir qu'un point d'entrée garantit le même comportement partout.
* **Alertes**, **Profil**, **Paramètres**, **Administration**.

## 4.6 Étape 6 — Rappels

`RappelsProvider` programme, pour une séance, les `N` prochaines occurrences (jusqu'à quatre semaines) avec `flutter_local_notifications` ; il annule les rappels d'une séance annulée, les décale quand l'horaire change, et les reprogramme au redémarrage du téléphone. Sur Android 13 et plus, l'autorisation de notification est demandée au moment utile.

## 4.7 Étape 7 — Langues, thèmes, accessibilité

Les traductions vivent dans `langues.dart` (fonction `t(context, 'texte')`). Choisir l'arabe bascule automatiquement toute l'interface en droite-gauche. Les thèmes clair et sombre dérivent d'un seul schéma de couleurs (`app_theme.dart`) ; un thème « système » suit le réglage du téléphone.

## 4.8 Étape 8 — Tests, CI, APK

On écrit les tests **en même temps** que le code (règles d'abord, écrans ensuite), puis on branche la CI, puis le workflow d'APK de test. Chaque Pull Request doit être verte avant fusion.

## 4.9 Étape 9 — Serveur Go

Voir le chapitre suivant.

# 5. Le serveur Go (facultatif)

## 5.1 Rôle

Le serveur permet à l'administration de publier des changements visibles sur tous les téléphones. Il n'est **pas nécessaire** au fonctionnement de l'application, ce qui garantit qu'une panne réseau ne casse jamais la consultation.

## 5.2 Caractéristiques

* API REST JSON (`/api/v1/catalog`, `/schedules`, `/sync`, `/admin/login`…), stockage **SQLite** (pilote `modernc`, sans CGO) ;
* **session administrateur** par jeton Bearer ; le compte est créé au démarrage à partir de variables d'environnement, jamais dans le code ;
* validation stricte des entrées (`DisallowUnknownFields`, formats d'horaire, jours, types) ;
* **détection de conflits** de salle, d'enseignant et de groupe : réponse 409 `schedule_conflict` ;
* **contrôle de version optimiste** : `baseUpdatedAt` périmé → 409 `stale_schedule`, pour ne pas écraser la modification d'un autre administrateur ;
* **limitation de débit** par IP et sur les connexions → 429 avec `Retry-After` ;
* **`/sync?since=`** pour ne transférer que les plannings modifiés ;
* **import atomique du jeu de départ** si la base est vide, avec vérification de l'absence de chevauchement ;
* **statut** d'une séance (`scheduled`, `room_changed`, `cancelled`) calculé côté serveur et refusé s'il est incohérent.

La documentation complète (variables, routes, codes d'erreur, HTTPS derrière un proxy inverse) est dans `docs/backend.md`.

## 5.3 Côté application

`ScheduleApiClient` appelle l'API ; `ApiPlanningRepository` et `ApiCatalogueRepository` implémentent les contrats du domaine avec un **cache hors ligne** : en cas d'échec réseau, la dernière version connue est servie. L'activation se fait par `--dart-define=SCHEDULE_API_URL=http://<ip>:8080`.

**Limite connue :** le client n'utilise pas encore la route `/sync` ni `baseUpdatedAt`, et affiche les erreurs 409 et 429 comme des erreurs génériques. C'est une amélioration prévue, non bloquante puisque l'application fonctionne entièrement hors ligne.

# 6. Qualité, tests et intégration continue

## 6.1 Stratégie de test

| Niveau | Ce qui est testé | Exemples |
|---|---|---|
| Unitaire (domaine) | règles pures | prochaine séance, séances en cours, salles libres, collisions, formats d'horaire, validation, types de séance, jours de la semaine |
| Données | dépôts et stockage | persistance des plannings, catalogue local, client API, dépôt API, jeu de départ |
| Widget | écrans et parcours | sélection du profil, fiche de séance, rappel depuis la fiche, alertes, console d'administration, changement de langue et de thème |
| Backend | API Go | authentification, conflits, versions périmées, limitation de débit, import du seed |

Le projet compte **156 tests Flutter** et **18 tests Go**. Le jeu de départ est lui-même testé : chaque horaire est valide et dans la plage 8h15–19h15, aucun groupe n'a deux séances qui se chevauchent, aucune salle ni enseignant n'est utilisé deux fois au même moment.

## 6.2 Intégration continue

Le fichier `.github/workflows/ci.yml` s'exécute à chaque *push* et *pull request* :

* job **flutter** : `flutter pub get`, `flutter analyze`, `flutter test` ;
* job **backend** : `gofmt` (échec s'il reste du code non formaté), `go vet`, `go test`.

L'analyse est stricte : une variable ou un import inutilisé fait échouer la CI. Un second workflow, `apk-test.yml`, construit un **APK de test** téléchargeable depuis les artefacts de l'exécution, ce qui a permis de tester chaque version sur un vrai téléphone sans installer Flutter localement.

## 6.3 Signature de l'APK

L'APK de test est signé avec un **keystore de test public** (`android/app/apk-test.p12`) volontairement fixe : Android refuse une mise à jour signée avec une autre clé, et une clé fixe permet d'installer chaque nouvelle version par-dessus la précédente (`adb install -r`). Ce keystore ne protège rien ; la clé de publication réelle reste uniquement en local (`key.properties`, ignoré par Git) et n'est jamais publiée.

# 7. Sécurité et confidentialité

* **Aucun secret dans le dépôt** : mots de passe et code administrateur passent par l'environnement ou sont saisis à l'exécution ; `.env` est ignoré par Git.
* **Code administrateur local** : haché (SHA-256 avec sel), jamais stocké en clair ; blocage progressif après erreurs ; verrouillage après inactivité.
* **Serveur** : sessions à jeton, limitation de débit, validation stricte, HTTPS à terminer sur un proxy inverse.
* **Confidentialité** : l'application ne collecte aucune donnée personnelle ; le profil (filière, semestre, groupe) reste sur l'appareil ; aucune requête réseau sans serveur configuré.
* **Données** : toutes les données de démonstration sont inventées et signalées comme telles.

# 8. Déroulement du projet

| Période | Étape |
|---|---|
| 20–30 nov. | Initialisation, maquettes, écrans d'accueil, planning, profil, notifications, administration ; premier serveur (Abdessamad) |
| 1–4 déc. | Séances du samedi, recherche et rappels configurables (Mohamed) |
| 10 déc. | Passage au stockage local hors ligne, thème, polices embarquées, multilingue ; noyau du serveur Go SQLite |
| 11–13 déc. | Sécurisation de l'API, client REST avec cache ; règles de planification et détection de collisions (PR #7) ; jeu de départ complet ; intégration continue |
| 13–15 déc. | Animations, mode sombre, APK de test signé, finitions d'interface à partir de captures réelles |
| 16 déc. | Fusion des PR #8 (serveur) et #9 (types et validation) |
| 17 déc. | Fiche de séance, créneaux officiels, revue de code et finalisation |
| 18 déc. | Cartes translucides, sélecteurs coulissants, lisibilité du texte, fluidité des animations et des changements d'onglet |

L'historique Git comporte plus de 60 commits. Les messages des contributions humaines suivent la convention `feat:`/`fix:` ; les commits assistés par l'IA portent la mention `Co-Authored-By`.

# 9. Déclaration d'usage de l'IA

## 9.1 Outils utilisés

* **Claude (Anthropic)**, via Claude Code : génération et modification de code, revue, mise en place de la CI, rédaction de documents ;
* **GitHub Copilot** : complétion de code pendant l'écriture ;
* une autre IA conversationnelle a été consultée uniquement pour des **conseils de design** (palette, typographie), sans reprise de code.

## 9.2 Ce que l'IA a fait

| Domaine | Contribution de l'IA | Contrôle humain |
|---|---|---|
| Jeu de départ | écriture du générateur `tool/generer_seed.py` et production du `seed.json` | l'équipe a défini la structure (filières, groupes, créneaux officiels) et vérifié la cohérence |
| Serveur Go | extension du serveur d'Abdessamad : statuts, `/sync`, 409 sur version périmée, 429, import du seed | revue et fusion par PR ; les tests Go passent en CI |
| Interface | refonte visuelle itérative (accueil, grille, profil, paramètres, console admin), fiche de séance, salles libres, partage de la grille | décisions de design prises par Lahady à partir de captures d'écran réelles |
| Tests | une partie des tests Flutter et Go | exécution en CI |
| CI et APK | workflows GitHub Actions, signature de test | validation sur téléphone |
| Fusion | résolution des conflits entre les PR #8 et #9 et la branche d'interface | la décision de conserver le code le plus complet a été validée par Lahady |
| Documentation | README, ce rapport, rapports individuels | relecture par chaque membre |

## 9.3 Ce que l'équipe a fait

* Choix du sujet, du périmètre, de l'architecture en trois couches et de la répartition du travail ;
* écriture personnelle de plusieurs briques : écrans initiaux, sécurisation de l'accès administrateur, stockage local (Lahady) ; noyau du serveur SQLite, validation et sessions, client REST avec cache (Abdessamad) ; recherche, rappels configurables, règles de planification, détection de collisions, types de séance, validation (Mohamed) ;
* tests de l'application sur téléphone, retours visuels (une trentaine de captures commentées) et arbitrage de chaque choix de design ;
* gestion Git : branches, Pull Requests, fusions.

## 9.4 Méthode de contrôle

1. Aucune ligne n'est acceptée sans que **la CI soit verte** (analyse + tests).
2. Chaque PR est relue avant fusion.
3. L'IA n'a pas le droit de publier des secrets : le dépôt est exempt de mots de passe, et le seul secret de signature présent est un keystore de test public, documenté comme tel.
4. Chaque membre relit le code et doit pouvoir l'expliquer ; la section individuelle de chacun précise ses propres contributions.

# 10. Difficultés rencontrées et solutions

| Difficulté | Cause | Solution |
|---|---|---|
| « Application non installée » sur le téléphone | un ancien APK signé avec une autre clé était déjà présent | clé de signature de test fixe + désinstallation propre une fois |
| Anciennes versions installées par erreur | fichiers APK multiples téléchargés | commande unique `adb install -r` sur un fichier nommé |
| Conflits de fusion entre PR | deux versions de `TypeSeance` et du client API | fusion manuelle conservant la version la plus complète, tests mis à jour |
| Échecs d'analyse en CI | variable inutilisée | correction et rappel de la règle stricte |
| Test fragile de la console admin | listes paresseuses non construites hors écran | cartes de hauteur fixe et défilement simple |
| Horaires tronqués dans la tuile du jour | texte trop long | format compact `14h15–15h45`, durée sans « min » quand il y a des heures |
| Générateur de seed impossible avec 4 créneaux | placement glouton bloqué | décalage de départ ajusté automatiquement |

# 11. Limites et perspectives

**Limites actuelles**

* Données de démonstration, à remplacer par les emplois du temps officiels (`tool/generer_seed.py`, `docs/`) ;
* le client n'exploite pas encore `/sync` ni les erreurs 409/429 de façon dédiée ;
* pages d'aide et « à propos » en français uniquement ;
* le plan interactif du campus n'est accessible que depuis l'écran Alertes ;
* les polices embarquées demandent une vérification de licence avant publication publique.

**Perspectives** : calendrier académique officiel, import CSV, notifications poussées en temps réel, widget Android, export `.ics` ciblé, tutoriel d'accueil, chargement par squelettes, fichier de configuration pour adapter l'application à un autre établissement.

# 12. Conclusion

Le projet livre une application complète et testée : consultation des plannings par filière et groupe, alertes de changement, rappels, administration sécurisée et serveur facultatif. Les choix d'architecture (trois couches, hors ligne d'abord) ont rendu le travail à trois fluide et le code vérifiable à chaque changement par la CI. L'usage de l'IA, important, est déclaré dans ce rapport, dans le README et dans l'historique Git ; il a accéléré l'exécution mais chaque décision de produit et chaque vérification sur téléphone ont été prises par l'équipe.

# Annexe A — Installation et exécution

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
cd backend && go vet ./... && go test ./...
```

Installation de l'APK de test sous Windows (PowerShell) :

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb install -r "C:\chemin\app-release.apk"
```

# Annexe B — Routes de l'API

| Route | Description |
|---|---|
| `GET /healthz` | état du serveur |
| `GET /api/v1/catalog` | filières, semestres, groupes |
| `GET /api/v1/schedules` | un planning |
| `GET /api/v1/sync?since=` | plannings modifiés depuis une date |
| `PUT /api/v1/schedules` | remplace un planning (administrateur) |
| `POST /api/v1/admin/login`, `logout` | session administrateur |

# Annexe C — Créneaux horaires

| Créneau stocké | Affiché aux étudiants |
|---|---|
| 08:15 - 09:45 | 8h15 - 9h45 |
| 10:00 - 11:45 | 10h - 11h45 |
| 14:15 - 15:45 | 14h15 - 15h45 |
| 16:00 - 17:45 | 16h - 18h |

# Annexe D — Rapports individuels

Chaque membre a rédigé sa part ; les rapports individuels sont dans le dossier `individuels/` du dépôt.
