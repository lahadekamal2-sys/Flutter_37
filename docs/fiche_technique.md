# Fiche Technique — Emploi du Temps FSO Oujda

> Référence canonique de l'implémentation. Chaque section correspond à un
> livrable vérifié par la suite de tests (`flutter test` — 74 tests).

## §1. Système de design

### 1.1 Typographie
- **Manrope** (400 → 800) : français et anglais.
- **IBM Plex Sans Arabic** (400 → 700) : arabe (RTL).
- **Chiffres tabulaires** (`FontFeature.tabularFigures`) sur tous les
  horaires, compteurs et dates : les colonnes d'heures s'alignent.
- Hiérarchie : titres d'écrans 22 px w800 ; cartes vedettes 19 px w800 ;
  titres de section 16,5 px w700 ; corps 13,5 px ; sous-titres 12,5 px ;
  labels de navigation 9,5–10 px.

### 1.2 Palette (mode clair / mode sombre)
| Rôle | Clair | Sombre |
|---|---|---|
| Fond (canvas) | `#F5F6F8` | `#090B0F` |
| Carte | `#FFFFFF` | `#11151D` |
| Encart surélevé | `#F8FAFC` | `#161B26` |
| Bande de segments | `#E8ECF2` | `#252C3B` |
| Barre latérale | carte | `#0E1219` |
| Contour / filet | `#E2E8F0` | `#293241` |
| Texte principal | `#0F172A` | `#F1F5F9` |
| Texte secondaire | `#475569` | `#CBD5E1` |
| Texte atténué | `#64748B` | `#94A3B8` |
| Primaire | `#1A73E8` (hover `#1557B0`) | `#60A5FA` |

### 1.3 Couleurs sémantiques des types de séance
| Type | Clair | Sombre |
|---|---|---|
| CM (Cours) | `#1A73E8` | `#60A5FA` |
| TD | `#0D9488` | `#5EEAD4` |
| TP | `#7C3AED` | `#C4B5FD` |

Statuts et alertes : ambre `#D97706` / texte `#B45309`, rouge `#DC2626`,
vert `#16A34A`. L'accent bleu est réservé aux actions ; le rouge aux
suppressions et erreurs ; l'ambre aux modifications de salle.

### 1.4 Géométrie
- Rayons : cartes et encarts vedettes **18 px**, tuiles/listes **16 px**,
  champs et boutons **14 px**, segments **12 px**, puces et badges **99 px**.
- Espacement sur grille de 4 px ; marges d'écran 16 px ; padding de carte 16–18 px.
- Ombre douce (0,05 alpha, flou 14) **uniquement en mode clair** ;
  en mode sombre, séparation par contour 1 px.

## §2. Splash UMP (1650 ms)

Séquence en 4 phases, skippable d'un tap (garde-fou à 1820 ms) :

| Phase | Intervalle | Effet |
|---|---|---|
| 1 | 0 → 34 % | Montée du mortier universitaire (CustomPaint : plateau + calotte + gland doré `#EAB308`) avec rebond `easeOutCubic` puis `easeOutBack`, rotation −0,28 → +0,12 → 0 rad |
| 2 | 34 → 60 % | Révélation en cascade des lettres **U M P** (56 px w800, 80 ms d'écart, translation 20→0, échelle 0,88→1) |
| 3 | 64 → 80 % | Trait bleu horizontal 58 × 4 px, `easeOutCubic` |
| 4 | 74 → 92 % | Fondu du sous-titre « Faculté des Sciences · Oujda » (13,5 px w600) |

Fond : blanc `#FFFFFF` en clair, `#090B0F` en sombre ; la toque suit le mode
(`#18181B` / `#09090B`). À la fin : `SplashScreen` pousse la destination
(Sélection si aucun profil mémorisé, sinon `FsoShell`).

## §3. Coquille de navigation — FsoShell

- **Mobile (< 860 px)** : barre basse fondue bord-à-bord, fond translucide
  (canvas à 94 %) + flou `ImageFilter.blur(16)` + filet supérieur 1 px.
  **Aucune pilule** de surbrillance : l'onglet actif se lit à la couleur
  primaire, à la graisse w700 et à l'icône pleine.
- **Tablette / bureau (≥ 860 px)** : barre latérale fixe de **246 px** :
  en-tête logo 38 px + « FSO Oujda », boutons verticaux à coins 12 px,
  badge d'alertes aligné à droite.
- **5 onglets** : `Aujourd'hui`, `Planning`, `Alertes`, `Profil`,
  `Paramètres`.
- `_MergedDateBadgeIcon` : icône calendrier dessinée sur mesure affichant le
  **numéro du jour réel** (actualisé à minuit) — contour fin quand inactive,
  remplie accent quand active.
- **Langues** : fr / en / ar, bascule instantanée persistée ; l'arabe force
  `TextDirection.rtl` sur toute l'interface. La police bascule
  automatiquement vers IBM Plex Sans Arabic en RTL.

## §4. Les 8 écrans

1. **Sélection** — fond blanc forcé ; logo FSO 88 px (l'**appui long** ouvre
   la console d'administration cachée) ; bulle blanche ajustée
   `university-name-bubble` « Université Mohammed Ier » 16 px w800 ; carte
   unifiée 18 px : filière pleine largeur, ligne 2 en deux colonnes
   Semestre | Groupe séparées par un filet ; chaque ligne ouvre un **tiroir
   du bas avec coches** ; changer de filière réinitialise semestre et
   groupe ; CTA pleine largeur 52 px « CONTINUER ».
2. **Aujourd'hui** — pull-to-refresh ; bannière épurée (logo 60 px +
   « Bienvenue » 28 px w800, rien d'autre) ; segment compact
   `[Tous | Cours | TD | TP]` ; section du jour avec lien « Voir la semaine »
   ; tuiles chronologiques : barre colorée 4 px, horaire accentué,
   **décompte en direct** (« En cours · Reste X min » + barre de progression,
   « Dans X h Y »), titre **barré** si séance annulée, salle/enseignant ou
   bandeau rouge « Salle modifiée · ancienne → nouvelle », tag CM/TD/TP,
   **cloche de rappel rapide** ; état vide « Aucune séance prévue. » ;
   section « Prochaine séance » **en dessous** : badge jour + heure, tag,
   titre 19 px w800, puces Horaire · Salle · Enseignant, bandeau rouge si
   salle modifiée.
3. **Planning** — AppBar épurée : titre « Emploi du temps », loupe, export ;
   champ de recherche intégré avec **normalisation** (accents, casse,
   espaces) filtrant sur matière, enseignant **et salle** ; sélecteur
   `[Jour · Grille · Calendrier]` ; mode Jour : puces Lundi→Samedi sans
   compteurs + liste du jour + état vide avec bouton vers la grille ; mode
   Calendrier : `TableCalendar` avec **marqueurs colorés par type** (3 max,
   rouge si modifiée/annulée) + liste du jour sélectionné ; bandeau
   « Données locales · mises à jour le … » ; export : tiroir de
   prévisualisation du **calendrier RFC 5545 (.ics)** et du résumé texte,
   copie en 1 tap.
4. **Détail séance** — bandeaux conditionnels (annulée en rouge, salle
   modifiée) ; en-tête : tag type, jour + horaire, module 22 px w800 (barré
   si annulée) ; carte d'informations : enseignant, salle,
   **bâtiment & capacité** ; **plan interactif du campus** (`CustomPainter`,
   4 blocs, salle mise en évidence en accent) ; rappel : bouton AppBar +
   interrupteur « Rappel X min avant ».
5. **Alertes** — AppBar : « tout marquer comme lu » (`done_all_rounded`,
   visible si non-lues) + corbeille (`delete_sweep_outlined`) **avec
   confirmation** ; filtres `[Tous | Salles | Annonces]` ; icône et couleur
   par type (salle → ambre `swap_horiz`, annulation → rouge `block`,
   rétablissement → vert `restore`, annonce → bleue `campaign`) ; point
   bleu si non lue ; **clic = marquée lue + détail déplié + « Voir la
   séance »** ; état vide : cloche + « Aucune alerte » ; historique plafonné
   à **50 entrées**.
6. **Profil** — aucun titre ; carte identité : blason 56 px + filière +
   « Modifier » intégré à droite ; ligne Semestre | Groupe ; bilan sur fond
   encart : **Volume/sem. (X h) · Séances (N) · Modules (M)** ; liste « Mes
   modules du semestre » dédoublonnée avec enseignant et types suivis ;
   appui long sur le blason = console d'administration.
7. **Paramètres** — groupes épurés, chaque ligne ouvre un **tiroir coulissant
   depuis le bas** (poignée visible) : Langue (fr/en/ar), Rappels de cours
   (interrupteur + segment de délais **5/10/15/30** + « Tester les
   notifications »), Apparence (Clair/Sombre/Automatique), Centre d'aide
   (FAQ), Confidentialité (100 % local), Support (`mailto:` pré-rempli,
   repli copie), Donner un avis (5 étoiles). Aucun rafraîchissement manuel
   (géré par le pull-to-refresh).
8. **Administration** — accessible uniquement par **appui long** (Sélection
   ou Profil) ; verrou : configuration du code à la première ouverture
   (≥ 4 caractères, double saisie), puis écran de déverrouillage épuré
   (champ + œil) ; blocage progressif **60/120/300 s** après échecs ;
   **verrouillage automatique après 5 min d'inactivité** ; cadenas
   « Verrouiller » ; AppBar « Administration FSO » + retour « Espace
   étudiant » ; `TabBar` à 5 onglets :
   - **Aperçu** : 4 KPI monochromes (Séances, Filières, Locaux, Groupes) +
     carte filières (Nom · X séances) + activité récente (journal),
   - **Filières** : création/suppression de filière, semestres et groupes en
     `InputChip` (ajout/suppression), **clonage** d'un emploi du temps vers
     un autre scope,
   - **Séances** : sélecteurs filière/semestre/groupe (par défaut le scope
     de l'étudiant courant), liste par jour, modifier, **changer de salle**
     (ancienne salle mémorisée), **annuler / rétablir**, supprimer,
     **détection de collisions en temps réel** (même groupe, même salle non
     générique, même enseignant nommé sur des créneaux chevauchants),
   - **Locaux** : ajout/suppression de salles (nom, bâtiment, étage,
     capacité, bloc),
   - **Système** : annonce officielle vers les Alertes, changement du code
     administrateur, **export/import de sauvegarde JSON complète**.

## §5. Règles métier

- **Clé de rappel sans salle** :
  `filière|semestre|groupe|jour|horaire|type|matière` — un changement de
  salle conserve le rappel.
- **Identifiants FNV-1a** : empreinte 32 bits de la clé, `id = empreinte ×
  10 + semaine` — stable et réparti.
- **4 semaines** programmées à l'avance, liste renouvelée à chaque
  ouverture du planning et après chaque modification.
- **Délais autorisés : 5 / 10 / 15 / 30 min** (`avanceRappelPour` refuse
  toute autre valeur).
- **Alertes typées** plafonnées à 50, dédoublonnées à 60 s : changement de
  salle, annulation, rétablissement, annonce, rappel, test. Une salle
  rétablie à sa valeur d'origine efface l'alerte.
- **Analyse `HH:MM`** : `statutHoraire` → `enCours` / `aVenir` / `passee`,
  utilisée par les tuiles en direct ; horaires invalides ou incohérents
  ignorés proprement.
- **maxHeureGrille** : la grille hebdomadaire s'étend au créneau le plus
  tardif réellement présent et s'agrandit quand un jour porte plusieurs
  séances simultanées — aucune séance 17:45–19:15 n'est tronquée.
- **Collisions** : comparaison de tous les plannings enregistrés, même
  groupe / même salle nommée / même enseignant nommé sur des créneaux qui
  se chevauchent ; les valeurs génériques (« À confirmer », « À définir »)
  sont exclues.
- **Séance annulée** : modèle `annulee` persisté (SQLite v4), titre barré,
  bandeau rouge, marqueur rouge au calendrier, **rappels suspendus** puis
  restaurés au rétablissement.
- **Export .ics** : RFC 5545, séances non annulées de la semaine courante,
  échappement conforme, DTSTAMP UTC.

## §6. Sécurité administrateur

- **Aucun mot de passe codé en dur** : le code est configuré localement à
  la première ouverture (≥ 4 caractères, double saisie).
- Stockage **SHA-256 salé** (`crypto`) : sel aléatoire par installation,
  empreinte `SHA-256(sel|code)` dans SharedPreferences.
- **Blocage progressif** après échecs répétés : 60 s, 120 s, 300 s, avec
  compte à rebours affiché ; compteur d'échecs remis à zéro après succès.
- **Verrouillage automatique** après 5 minutes d'inactivité, verrouillage
  manuel par cadenas, changement de code dans l'onglet Système.

## §7. Architecture et données (100 % local)

Trois couches strictes : `presentation/` (écrans + providers) →
`domain/` (entités + règles pures, sans Flutter) → `data/`
(SQLite `sqflite` v5 : plannings, séances, synchronisations, catalogue,
locaux, journal ; repli SharedPreferences sur bureau/web).

- Zéro réseau : **la permission INTERNET a été retirée** du manifeste ;
  aucune dépendance http/connectivity_plus.
- Seed de démonstration chargé seulement si le catalogue local est vide.
- Sauvegarde JSON complète exportable/importable (catalogue + plannings +
  locaux + journal).
