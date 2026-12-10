# Polices de la fiche technique — Manrope + IBM Plex Sans Arabic

La fiche exige **Manrope** (400–800) pour le français et l'anglais et
**IBM Plex Sans Arabic** (400 et 700) pour l'arabe (§1.1), avec des chiffres
tabulaires. Elles sont **embarquées dans l'APK** via deux paquets qui
déclarent les fichiers TTF :

| Police | Paquet | Graisses |
|---|---|---|
| Manrope | `bawarii_ui` | 400, 500, 600, 700, 800 |
| IBM Plex Sans Arabic | `nadeem_font` | 400, 700 |

## Comment ça marche

1. Les paquets déclarent les polices dans leur propre `pubspec.yaml` ; le
   générateur d'assets de Flutter les copie dans l'APK et les inscrit dans
   `FontManifest.json` sous des noms **préfixés par le paquet** :
   `packages/bawarii_ui/Manrope` et `packages/nadeem_font/IBMPlexSansArabic`.
2. `FsoTypographie` (app_theme.dart) référence ces noms préfixés dans
   `famille` / `familleArabe` ; tous les écrans passent par là.
3. Le test « Les polices de la fiche sont embarquées » lit
   `FontManifest.json` et échoue si l'une des deux familles disparaît.

## Pourquoi ce choix

- **Aucune dépendance réseau** : `google_fonts` a été retiré du
  `pubspec.yaml` parce qu'il télécharge les polices à l'exécution — contraire
  à l'exigence « 100 % local » de la fiche (§7).
- **Aucun binaire dans ce dépôt** : les TTF vivent dans les paquets
  (suivis par `pubspec.lock`), le dépôt reste léger et diffable.
- **Rien à faire à la main** : `flutter pub get` suffit, aucune étape de
  téléchargement ni de renommage.

Les chiffres tabulaires (`FontFeature.tabularFigures()`) sont appliqués dans
le code sur tous les horaires, compteurs et dates (§1.1) : les colonnes
d'heures restent alignées dans les deux sens de lecture.
