# Diagnostic des incohérences — Fiche technique ↔ projet

Audit réalisé sur la branche `test` (commit `9543776`) puis adaptation
complète. Chaque ligne : incohérence constatée → correction livrée.

## Design system (fiche §1)

| # | Incohérence constatée | Correction |
|---|---|---|
| 1 | Splash en `GoogleFonts.plusJakartaSans` 64 px — la fiche exige Manrope 56 px w800 ; aucun réglage de police dans le thème (Roboto partout) ; `google_fonts` télécharge à l'exécution (contraire au 100 % local) | Familles Manrope + IBM Plex Sans Arabic centralisées dans `FsoTypographie` (chiffres tabulaires partout) ; bloc `fonts:` prêt à décommenter dans `pubspec.yaml` (procédure 2 min, voir `docs/polices.md`) ; `google_fonts` retiré |
| 2 | Thème dérivé de `ColorScheme.fromSeed` : palette de la fiche non appliquée aux composants | `AppTheme` complet clair/sombre construit sur `FsoPalette` (toutes les valeurs hex de la fiche), styles de texte, rayons, segments, dialogues, snackbars, switches |
| 3 | Rayon des cartes 16 px ; ombres présentes aussi en mode sombre | Rayons 18/16/14/12 px ; ombre douce **uniquement en clair** (contour en sombre) |
| 4 | Import parasite `material_ui` mal compris + hack `legacy_material` | `material_ui` conservé (bibliothèque Material du SDK courant) ; imports unifiés, hack supprimé sauf au-dessus de `TableCalendar` (exigé par son `InkWell` interne) |

## Splash (fiche §2)

| # | Incohérence | Correction |
|---|---|---|
| 5 | Montée du mortier sur 56 % (fiche : 0→34 %), lettres dès 56 %, pas de sous-titre, fond blanc forcé même en mode sombre | Timings exacts 34/60/64-80/74-92 %, cascade 80 ms, sous-titre « Faculté des Sciences · Oujda », fond et toque adaptés au mode clair/sombre |

## Navigation (fiche §3)

| # | Incohérence | Correction |
|---|---|---|
| 6 | `NavigationBar` Material 3 avec pilule d'indicateur ; seuil bureau 900 px ; rail 80/220 px variable | Barre basse fondue translucide 94 % + flou 16 + filet 1 px, sans pilule ; seuil **860 px** ; barre latérale fixe **246 px** avec logo + boutons 12 px |
| 7 | Icônes génériques ; libellés « Accueil » et « Réglages » | `_MergedDateBadgeIcon` avec numéro du jour réel ; libellés « Aujourd'hui » / « Paramètres » |
| 8 | Locales fr/en/ar déclarées mais **aucune traduction, aucun réglage, pas de RTL** | `langues.dart` : dictionnaires complets fr/en/ar, réglage persisté, direction RTL forcée en arabe, police arabe |

## Écrans (fiche §4)

| # | Incohérence | Correction |
|---|---|---|
| 9 | **Sélection** : 3 `DropdownButtonFormField` empilés, case « Mémoriser », badge superflu, pas d'accès admin caché | Carte unifiée filière + Semestre|Groupe, tiroirs du bas à coches, cascade de réinitialisation, bulle `university-name-bubble`, CTA 52 px, fond blanc forcé, **appui long logo → console admin** |
| 10 | **Aujourd'hui** : photo de campus en fond (interdite), carte hero en haut, aucune section du jour, `ChoiceChip` au lieu du segment, tuiles sans décompte live ni cloche | Photo supprimée ; bannière épurée ; segment `[Tous|Cours|TD|TP]` ; tuiles avec décompte en direct, barre de progression, cloche de rappel, barré si annulée ; « Prochaine séance » en dessous |
| 11 | **Planning** : titre = filière·semestre·groupe, recherche par `SearchDelegate` plein écran, 2 modes seulement, marqueurs monochromes, bouton « Recharger » manuel | Titre « Emploi du temps », recherche intégrée normalisée (matière/enseignant/salle), modes **Jour · Grille · Calendrier**, marqueurs colorés par type (rouge si modifiée/annulée), pull-to-refresh uniquement, **export .ics + résumé copiable** |
| 12 | **Détail** : pas de bandeau d'annulation (le statut n'existait pas), pas de bâtiment/capacité, pas de plan de campus | Bandeaux conditionnels, `annulee` persisté, bâtiment & capacité, plan campus `CustomPainter`, bouton rappel AppBar |
| 13 | **Alertes** : pas de filtres, pas d'icônes par type, clic ne marque pas « lue », corbeille sans confirmation, carte « 0 rappel(s) » hors fiche | Filtres `[Tous|Salles|Annonces]`, icônes/couleurs typées, clic = lue + déplié + « Voir la séance », corbeille confirmée, état vide cloche, historique ≤ 50 |
| 14 | **Profil** : titre « Mon profil étudiant », stats Filière/Semestre/Groupe, section « Compte et préférences » | Sans titre ; carte identité avec Modifier intégré ; Semestre|Groupe ; bilan **Volume/sem · Séances · Modules** ; Mes modules |
| 15 | **Paramètres** : `DropdownButton` en ligne au lieu de tiroirs ; pas de langue ; délais 5/15/30 ; bouton « Recharger le planning » (interdit) ; accès admin visible | Groupes en tiroirs du bas à poignée ; langue fr/en/ar ; délais **5/10/15/30** ; retrait du rechargement manuel ; FAQ, Confidentialité, Support `mailto:`, Avis 5 étoiles |
| 16 | **Administration** : écran unique liste du groupe, code en clair via `--dart-define`, pas d'annulation, pas de collisions globales, pas de clonage/locaux/journal/JSON | Console **5 onglets** (Aperçu, Filières & Clonage, Séances, Locaux, Système), **SHA-256 salé** + blocage progressif + auto-lock 5 min, annuler/rétablir, collisions temps réel, clonage, locaux CRUD, journal d'audit, export/import JSON |

## Règles métier (fiche §5)

| # | Incohérence | Correction |
|---|---|---|
| 17 | Délais `[5, 15, 30]` | `[5, 10, 15, 30]` validés par `avanceRappelPour` |
| 18 | Alertes sans type ni lien séance ; seul le changement de salle était signalé | `TypeAlerte` (salle/annulation/rétablissement/annonce/rappel/test) + rattachement à la séance + `detecterModifications` |
| 19 | Recherche limitée matière + enseignant | + **salle** (hint « Matière, enseignant ou salle... ») |
| 20 | Pas de statut en direct formalisé | `statutHoraire` (enCours/aVenir/passee) alimentant les tuiles |
| 21 | Rappels maintenus sur séance annulée | Rappels suspendus à l'annulation, restaurés au rétablissement |
| 22 | Aucun export | `regles_export.dart` : `.ics` RFC 5545 + résumé texte |

## Données & projet

| # | Incohérence | Correction |
|---|---|---|
| 23 | SQLite sans statut `annulee`, sans locaux, sans journal, sans énumération des plannings | Schéma **v5** (colonne `annulee`, tables `locaux` et `journal`) + `StockagePlanningGlobal.listerPlannings` |
| 24 | `LocalAdminAuthorizer` mort après la migration SHA-256 | Supprimé |
| 25 | Permission `INTERNET` déclarée sur une app 100 % locale ; pas de requête mailto | Permission retirée ; `<queries>` mailto ajoutée pour le support |
| 26 | Suite de tests cassée (imports du dernier commit) et muette sur les nouvelles règles | Réparée et étendue : **74 tests verts** (statuts, collisions, annulations, FNV-1a, export, langue, verrou admin, sauvegarde JSON) |
| 27 | Polices binaires absentes du dépôt | Procédure documentée + bloc `fonts:` prêt (`docs/polices.md`) ; repli silencieux sur la police système |

## Hors périmètre conservé

- Les vraies tables calendrier/grille (`TableCalendar`, `GrilleHebdoWidget`)
  et les modèles/DAO SQLite existants ont été **conservés** et étendus,
  conformément à la fiche.
- Les images `assets/splash/logo-fso.jpg` et `assets/campus/campus-esplanade.jpg`
  sont conservées (logo fonctionnel ; la photo de campus n'est plus affichée
  en fond des écrans courants).
