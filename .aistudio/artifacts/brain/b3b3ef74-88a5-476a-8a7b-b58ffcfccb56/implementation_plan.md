# Emploi du temps FSO Oujda — Refonte Complète Google & Universitaire

Refonte complète de l'application autour du cahier des charges **Emploi du temps FSO (Faculté des Sciences d'Oujda — Université Mohammed Ier)** : expérience mobile-first Google Material enrichie de photographies naturelles de campus, fonctionnant hors ligne avec rappels de cours, thème Clair/Sombre/Auto, bascule Français / Arabe (RTL) et espace administrateur à code d'accès rapide.

## User Review & Critical Decisions

> [!IMPORTANT]
> Les choix confirmés lors de la clarification cadrent intégralement la refonte :

- **Périmètre confirmé** : Refonte complète sur le modèle exact **FSO Oujda** (filières *SMI, SMA, SMP, SMC, SVI, STU*, semestres *S1–S6*, groupes *G1–G3*) en remplaçant l'architecture générique précédente par le parcours étudiant FSO en 8 étapes, le mode hors ligne, les rappels locaux et le panneau administrateur dédié.
- **Imagerie naturelle confirmée** : Génération d'un jeu de **4 photographies naturelles et lumineuses** (cour arborée du campus FSO style Oujda, amphithéâtre universitaire baigné de lumière naturelle, bibliothèque calme en bois clair, salle informatique de TP) intégrées en en-tête contextuel, cartes de filières et détails de séance.
- **Langue & Thème confirmés** : Interface en **Français par défaut** avec bascule complète vers l'**Arabe (`dir="rtl"`)**, et sélecteur de thème **Clair / Sombre / Automatique** piloté par tokens CSS et `@custom-variant dark`.
- **Sécurité Administrateur confirmée** : Accès administrateur par **code rapide** (ex. `FSO2026` pré-remplissable en mode démo, sans blocage après tentatives), avec vérification stricte et **refus explicite en cas de conflit de salle** lors de l'édition d'une séance.

---

## 1. Overview & Core Concept

- **Ce que fait l'application** : Offrir aux étudiants de la FSO Oujda un emploi du temps rapide, lisible dès l'ouverture sans connexion réseau, mettant en avant le prochain cours avec compte à rebours temps réel, tout en permettant à l'administration de modifier créneaux, salles ou annulations et de pousser la mise à jour à la synchronisation suivante.
- **Parcours Étudiant complet (8 briques)** :
  1. **Démarrage instantané** : affichage immédiat depuis le cache local embarqué, même hors réseau.
  2. **Sélection initiale unique** : choix guidé de la *Filière* (SMI, SMA, SMP, SMC, SVI, STU), du *Semestre* (S1–S6) et du *Groupe* (G1, G2, G3), modifiable ensuite à tout moment dans les Réglages.
  3. **Onglet Aujourd'hui** : bannière visuelle naturelle de campus, carte prioritaire « Prochain cours » avec compte à rebours en direct (`dans 24 min` / `en cours`), salle, bâtiment et enseignant, suivie de la chronologie des séances du jour.
  4. **Onglet Semaine** : bascule fluide entre vue **Jour**, **Grille** hebdomadaire interactive et **Mois** (calendrier mensuel complet inspiré de `table_calendar` avec pastilles de séances sous les dates).
  5. **Fiche Détail d'une séance** : panneau glissant (*Bottom Sheet* tactile sur mobile, dialogue sur grand écran) affichant module, type (*Cours / TD / TP*), enseignant, salle avec photo naturelle du lieu, et **interrupteur « Me rappeler »** (programmé 5, 15 ou 30 min avant le cours sur 4 semaines).
  6. **Onglet Recherche** : recherche instantanée multi-critères par *module*, *enseignant* ou *salle*, avec filtres rapides par type de séance.
  7. **Onglet Alertes** : journal des changements de salle et des annulations avec statut lu/non-lu et **bouton « Envoyer une notification de test »** déclenchant une alerte locale immédiate + retour visuel.
  8. **Onglet Réglages** : configuration du délai de rappel (`5`, `15` ou `30 min`), sélecteur de thème (`Clair`, `Sombre`, `Automatique`), sélecteur de langue (`Français` / `العربية` avec inversion RTL), bouton **« Synchroniser maintenant »**, simulateur de mode hors ligne, modification filière/semestre/groupe et accès à l'**Espace Administrateur**.

---

## 2. User Experience & Visual Design

### Identité Google & Universitaire Naturelle

- **Esthétique** : Design **Google Material 3 Académique** — surfaces nettes, coins généreux (`rounded-2xl` / `rounded-3xl`), typographie humaniste `Plus Jakarta Sans` + `DM Sans` (et police lisible arabe `Cairo` / `Noto Sans Arabic` chargée pour le mode `ar`), chiffres tabulaires `JetBrains Mono` pour les comptes à rebours et horaires.
- **Intégration photographique naturelle** :
  - *Bannière d'accueil « Aujourd'hui »* : photo lumineuse du campus FSO (architecture claire et végétation méditerranéenne) avec voile dégradé mesuré (`contrast ≥ 4.5:1`) accueillant le prochain cours.
  - *Cartes contextuelles & Fiche Salle* : photos naturelles d'amphithéâtre, de bibliothèque universitaire et de laboratoire TP affichées selon la catégorie de local (`Amphi`, `Salle TD`, `Labo TP`), avec conteneur de secours stylisé si une image échoue.
- **Palette & Double Thème (`Clair` / `Sombre` / `Auto`)** :
  - *Mode Clair* : Toile `#F8FAFD`, surfaces `#FFFFFF`, tonale `#EEF2F9`, texte `#0F172A`, accent Google `#1A73E8`.
  - *Mode Sombre* : Toile `#0B1120`, surfaces `#131C31`, bordures `#1E293B`, texte `#F1F5F9` (compensation optique), accent `#60A5FA`.
  - Règle stricte Tailwind v4 `@custom-variant dark (&:where(.dark, .dark *));` appliquée à chaque composant sans aucune inversion `!important`.
  - Couleurs sémantiques toujours accompagnées d'un libellé : **Cours** (Bleu `#1A73E8`), **TD** (Sarcelle `#0D9488`), **TP** (Indigo `#7C3AED`), **Changement de salle / Alerte** (Ambre `#D97706`), **Annulé / Conflit** (Carmin `#DC2626`).
- **Ergonomie Mobile & Adaptation Desktop** :
  - Sur smartphone (`375px–430px`) : en-tête compact (`52px`), barre de navigation inférieure à 5 onglets dans la zone du pouce (*Aujourd'hui, Semaine, Recherche, Alertes, Réglages*) respectant la limite `≤ 15%` de hauteur fixe, cibles tactiles `≥ 44×44px`, bandeau hors ligne discret et non-alarmant (« Hors ligne · données du 03/12 à 18:30 »).
  - Sur écran large (`≥ 1024px`) : rail latéral Material fixe (`260px`) + grille principale aérée jusqu'à `1280px` pour éviter l'effet « colonne mobile isolée ».
  - Zéro pastille statique autour des métadonnées (séparateurs `·`), zéro bordure gauche épaisse `border-l-4`, animations compositor-only (`≤ 200ms`).

---

## 3. Key Product Decisions & Trade-Offs

- **Architecture Offline-First avec file de synchronisation simulée** :
  - *Approche choisie* : Double état « Données serveur (source admin) » + « Copie locale étudiante » persistés dans `localStorage` avec horodatage de dernière synchronisation. Quand le mode hors ligne est actif, l'application lit exclusivement la copie locale et affiche le bandeau discret « Hors ligne · données du … ». Quand l'admin modifie une séance en ligne, l'étudiant voit le changement dès sa **prochaine synchronisation manuelle** (ou au retour du réseau), déclenchant alors les nouvelles alertes de salle/annulation.
  - *Pourquoi* : Reproduit fidèlement le comportement réel Android (`sqflite` / `shared_preferences` + `SCHEDULE_API_URL`) et permet de démontrer le cycle complet hors-ligne ↔ synchronisation.
- **Rappels locaux programmés sur 4 semaines** :
  - *Approche choisie* : Calcul déterministe des occurrences à venir sur 28 jours selon le délai choisi (`5`, `15` ou `30 min`) et le toggle « Me rappeler » par séance, avec affichage du planning de rappels actifs et déclenchement de notification de test via Web Notifications API (si autorisée) + toast Material in-app garanti.
- **Accès Administrateur par code rapide sans blocage** :
  - *Approche choisie* : Code rapide (`FSO2026`) avec indication visible « Mode démo · Code : FSO2026 » et bouton de remplissage rapide, permettant d'éditer jour/horaire/salle, d'annuler/rétablir une séance et de vérifier immédiatement le **refus clair en cas de conflit de salle**.

---

## 4. Technical Architecture & Data Strategy

### Architecture & Flux Hors-Ligne / Synchronisation

```
┌─────────────────────────────────────────────────────────────────────────┐
│                    FsoStoreProvider (localStorage + i18n + Theme)       │
│                                                                         │
│  [Serveur FSO Simulé] ──(Sync manuelle / En ligne)──▶ [Copie Locale]    │
│   (Modifications Admin)                               (Lecture Offline) │
│                                                                         │
│  [Préférences Étudiant: Filière/Sem/Groupe, Rappel 5/15/30m, Lang, Thème]│
└───────────────────────────────┬─────────────────────────────────────────┘
                                │
     ┌──────────────────────────┼──────────────────────────┐
     ▼                          ▼                          ▼
┌──────────────┐       ┌─────────────────┐        ┌───────────────────┐
│ Onboarding   │       │ Shell FR/AR RTL │        │ Moteur Rappels &  │
│ Filière/Sem/ │       │ & Thème Clair/  │        │ Conflits Salles   │
│ Groupe       │       │ Sombre/Auto     │        │ (Refus collision) │
└──────────────┘       └────────┬────────┘        └───────────────────┘
                                │
   ┌─────────────┬──────────────┼─────────────┬─────────────┬────────────┐
   ▼             ▼              ▼             ▼             ▼            ▼
┌────────┐ ┌──────────┐ ┌─────────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐
│Aujour- │ │Semaine   │ │ Recherche   │ │ Alertes  │ │ Réglages │ │ Espace   │
│d'hui   │ │Jour/     │ │ Module/Prof/│ │ & Notif  │ │ Sync/Lang│ │ Admin    │
│+ Compte│ │Grille/   │ │ Salle       │ │ de test  │ │ Thème/   │ │ Code     │
│à rebours│ │Mois     │ │             │ │          │ │ Rappels  │ │ Rapide   │
└────────┘ └──────────┘ └─────────────┘ └──────────┘ └──────────┘ └──────────┘
```

### Modèle de Données FSO Oujda

- **Référentiel FSO** : `Filiere` (`SMI`, `SMA`, `SMP`, `SMC`, `SVI`, `STU`) ; `Semestre` (`S1` à `S6`) ; `Groupe` (`G1`, `G2`, `G3`, `Section A/B`) ; `Room` (Amphithéâtres FSO *Amphi A*, *Amphi Ibn Al Haytham*, *Salles Bloc B/C*, *Labos TP* associés aux photos naturelles générées).
- **Séances & Alertes** : `FsoSession` (filière, semestre, groupe, module, code module, type `Cours | TD | TP`, enseignant, salle, jour `0..5`, heure début/fin, statut `active | room_changed | cancelled`, ancienne salle si modifiée, interrupteur `reminderEnabled`, liste des 4 prochaines dates calculées). `FsoAlert` (type changement de salle ou annulation, ancien/nouveau détail, date, lu/non-lu).
- **Traductions & Thème** : Dictionnaire complet `fr` / `ar` couvrant chaque libellé d'interface, jours de semaine, types de cours et messages d'état, avec bascule `document.documentElement.dir = 'rtl' | 'ltr'` et classe `.dark` gérée pour `light | dark | auto`.

### Cartographie Interactive des Écrans

- **Démarrage & Onboarding** : Si `hasCompletedSetup === false`, affichage d'un parcours rapide en 3 choix (Filière → Semestre → Groupe) directement utilisable hors ligne ; bouton « Valider mon emploi du temps » enregistrant la sélection.
- **Aujourd'hui** : Calcul en temps réel (rafraîchi toutes les 30s) du prochain cours du jour (ou de la semaine) avec compte à rebours `tabular-nums`, carte hero naturelle FSO, puis liste des séances du jour cliquables vers le *Bottom Sheet*.
- **Semaine (Jour / Grille / Mois)** : Sélecteur segmenté `Jour | Grille | Mois` ; la vue Mois reproduit le calendrier académique interactif (`table_calendar`) où chaque jour sélectionné affiche ses séances juste dessous.
- **Détail d'une séance (*Bottom Sheet*)** : Photo naturelle du type de salle, fiche complète, et interrupteur « Me rappeler (X min avant) » recalculant instantanément les rappels sur 4 semaines.
- **Recherche, Alertes & Réglages** : Barre de recherche filtrant en direct par module, enseignant ou salle ; liste d'alertes + bouton « Tester une notification » ; réglages complets (rappel `5/15/30 min`, thème `Clair/Sombre/Auto`, langue `FR/AR`, mode hors ligne, synchronisation manuelle avec comparaison serveur/copie locale, accès Admin).
- **Espace Administrateur** : Saisie du code rapide (`FSO2026`), sélecteur de mode (`Démo intégré` vs `Serveur SCHEDULE_API_URL` simulé), modification de toute séance (salle, jour, créneau, annulation/rétablissement) avec **rejet immédiat et message explicite en cas de conflit de salle** sur le même jour et créneau horaire.
