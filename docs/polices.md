# Polices de la fiche technique — Manrope + IBM Plex Sans Arabic

La fiche technique exige **Manrope** (400–800) pour le français et
l'anglais et **IBM Plex Sans Arabic** (400–700) pour l'arabe, avec des
chiffres tabulaires. L'application référence ces familles par leur nom
(`FsoTypographie.famille` / `familleArabe`) : tant que les fichiers TTF ne
sont pas embarqués, le moteur Flutter **replie silencieusement** sur la
police système — l'application fonctionne, la typo exacte demande l'étape
ci-dessous (2 minutes, 100 % hors ligne ensuite).

## Embarquer les polices (recommandé)

1. **Créer le dossier** `assets/fonts/` à la racine du projet.
2. **Télécharger les 9 fichiers** TTF depuis fonts.google.com :

   | Police | Fichiers |
   |---|---|
   | Manrope | `Manrope-Regular.ttf` → renommer `Manrope-400.ttf`, `Manrope-Medium.ttf` → `Manrope-500.ttf`, `Manrope-SemiBold.ttf` → `Manrope-600.ttf`, `Manrope-Bold.ttf` → `Manrope-700.ttf`, `Manrope-ExtraBold.ttf` → `Manrope-800.ttf` |
   | IBM Plex Sans Arabic | `IBMPlexSansArabic-Regular.ttf`, `IBMPlexSansArabic-Medium.ttf`, `IBMPlexSansArabic-SemiBold.ttf`, `IBMPlexSansArabic-Bold.ttf` |

   Liens directs : <https://fonts.google.com/specimen/Manrope> et
   <https://fonts.google.com/specimen/IBM+Plex+Sans+Arabic>.
3. **Décommenter** le bloc `fonts:` prêt dans `pubspec.yaml` (section
   flutter, marqué « POLICES DE LA FICHE TECHNIQUE »).
4. Relancer l'application : aucune autre modification n'est nécessaire —
   `AppTheme`, `FsoTypographie` et tous les écrans utilisent déjà les
   familles `Manrope` et `IBMPlexSansArabic`.

Les chiffres tabulaires (`FontFeature.tabularFigures`) sont déjà appliqués
dans le code : ils s'activent automatiquement dès que Manrope est chargée.

## Pourquoi ce choix ?

- Aucun binaire dans le dépôt (il reste léger et diffable).
- Aucune dépendance réseau : `google_fonts` a été retiré du `pubspec.yaml`
  précisément parce qu'il télécharge à l'exécution, contraire à
  l'exigence « 100 % local » de la fiche.
- Le repli système est silencieux : aucun crash, aucune erreur d'analyse.
