# Rapport individuel — Lahady Dine Kamal ISSOUF

**Projet :** Emploi du temps FSO (Équipe 37) · **Rôle :** interface (présentation), tests, Git, intégration continue · **Compte GitHub :** `lahadekamal2-sys`

> Ce rapport est rédigé à partir de l'historique Git et des échanges de travail. À relire et à ajuster pour que chaque phrase reflète ce que j'ai réellement fait et que je peux expliquer.

## 1. Ma part du projet

J'ai lancé le dépôt (initialisation du projet Flutter, structure des dossiers, maquettes) puis construit la couche **présentation** : écran d'ouverture, sélection du profil, écran *Aujourd'hui*, planning (jour, grille, calendrier), profil, alertes, paramètres et console d'administration. J'ai aussi assuré la **gestion Git** de l'équipe (branches, Pull Requests, fusions de `main`) et la **validation sur téléphone** de chaque version.

## 2. Contributions principales

| Domaine | Détail |
|---|---|
| Structure et écrans initiaux | création du projet, dossiers `domain/data/presentation`, écrans d'accueil, de planning, de profil, de notifications et d'administration |
| Sécurité de l'accès admin | accès par appui long sur le blason, code local, nettoyage des imports |
| Séances du samedi | ajout du samedi dans la grille et préparation de la version bêta |
| Fonctionnement hors ligne | passage au stockage local (SQLite), suppression des dépendances réseau |
| Thème et langues | nouveau thème, polices embarquées, trois langues dont l'arabe en droite-gauche, mode sombre |
| Finitions | grille neutre fusionnée avec le fond, badges, durées, bannière, paramètres, fiche de séance |
| Git | revue et fusion des PR #7 (domaine), #8 (serveur) et #9 (types et validation) |
| Tests | tests de widgets : sélection, fiche de séance, alertes, console admin, thèmes et langues |

## 3. Comment j'ai travaillé avec l'IA

J'ai utilisé **Claude (Claude Code)** pour accélérer l'interface et les finitions. La méthode était toujours la même :

1. je testais l'application sur mon téléphone et j'envoyais des **captures d'écran commentées** ;
2. je décidais du design (ce qu'il faut garder, supprimer, simplifier) ;
3. l'IA proposait et écrivait le code correspondant ;
4. la **CI** vérifiait (analyse + tests), puis je testais l'APK produit avant de valider.

| L'IA a aidé pour | Mes décisions |
|---|---|
| écrire une partie du code des écrans et des composants (fiche de séance, carte salles libres, aperçu admin animé) | la direction visuelle : sobre, fond du thème, une couleur par type de séance, pas de texte inutile |
| la CI, l'APK de test et sa signature | le choix d'un APK installable en mise à jour sur mon téléphone |
| la fusion des PR de mes camarades | garder le code le plus complet et vérifier que rien ne soit perdu |
| une partie des tests et la documentation | relecture et validation |

L'IA a donc écrit du code, mais **je suis l'auteur des choix de produit** et je n'ai fusionné que des versions dont la CI était verte et que j'avais testées sur téléphone.

## 4. Ce que je dois pouvoir expliquer à l'oral

* **Les trois couches** et pourquoi la présentation ne dépend que du domaine.
* **Le flux d'un écran** : action de l'utilisateur → fournisseur (`Provider`) → dépôt → `notifyListeners()` → reconstruction de l'écran.
* **`AccueilScreen`** : le `Timer` d'une minute, les filtres et leurs compteurs, la carte *Prochaine séance*, la carte *Salles libres*.
* **`ouvrirFeuilleSeance`** : un seul composant utilisé par tous les écrans.
* **`horaireAffiche`** : pourquoi 17h45 s'affiche « 18h » aux étudiants mais pas dans l'administration.
* **Accès admin** : appui long, code haché (SHA-256 salé), blocage progressif, verrouillage après inactivité.
* **La CI et l'APK** : ce que vérifie chaque étape, pourquoi la clé de signature de test est fixe et publique, et pourquoi la vraie clé n'est jamais dans Git.
* **Le workflow Git** : une branche par personne, Pull Request, CI verte avant fusion.

## 5. Difficultés et ce que j'en retiens

* **APK « non installé »** : une ancienne version signée avec une autre clé bloquait l'installation. Solution : signature fixe, désinstallation propre une fois, puis `adb install -r`.
* **Versions mélangées sur le téléphone** : j'avais installé un ancien fichier. Leçon : nommer et dater les APK.
* **Fusion de trois contributions** : les conflits étaient surtout sur `TypeSeance` et le client API. Leçon : s'accorder sur les contrats (domaine) avant d'écrire l'interface.

## 6. Commits significatifs (exemples)

* « Initialisation du projet Flutter et structure des dossiers »
* « Ajout des écrans planning, profil, notifications et administration »
* « Sécurisation de l'accès admin et nettoyage des imports »
* « Passage au stockage local et fonctionnement hors ligne »
* « Nouveau thème, polices embarquées, multilingue et panneau admin »
* Pull Requests #7, #8, #9 fusionnées
