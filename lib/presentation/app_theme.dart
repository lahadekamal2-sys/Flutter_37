import 'package:material_ui/material_ui.dart';
import '../domain/entities/type_seance.dart';

/// Palette exacte de la fiche technique — mode clair et mode sombre.
class FsoPalette {
  static const Color lightCanvas = Color(0xFFF5F6F8);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightElevated = Color(0xFFF8FAFC);
  static const Color lightSegmentBg = Color(0xFFE8ECF2);
  static const Color lightOutline = Color(0xFFE2E8F0);

  static const Color darkCanvas = Color(0xFF090B0F);
  static const Color darkCard = Color(0xFF11151D);
  static const Color darkElevated = Color(0xFF161B26);
  static const Color darkSidebar = Color(0xFF0E1219);
  static const Color darkSegmentBg = Color(0xFF252C3B);
  static const Color darkOutline = Color(0xFF293241);

  static const Color primary = Color(0xFF1A73E8);
  static const Color primaryHover = Color(0xFF1557B0);
  static const Color primaryDark = Color(0xFF60A5FA);
  static const Color coursAccent = primary;
  static const Color coursAccentDark = primaryDark;
  static const Color tdAccent = Color(0xFF0D9488);
  static const Color tdAccentDark = Color(0xFF5EEAD4);
  static const Color tpAccent = Color(0xFF7C3AED);
  static const Color tpAccentDark = Color(0xFFC4B5FD);
  static const Color amberAccent = Color(0xFFD97706);
  static const Color amberText = Color(0xFFB45309);
  static const Color redAccent = Color(0xFFDC2626);
  static const Color greenAccent = Color(0xFF16A34A);

  static const Color textPrimaryLight = Color(0xFF0F172A);
  static const Color textSecondaryLight = Color(0xFF475569);
  static const Color textMutedLight = Color(0xFF4B5667);
  static const Color textPrimaryDark = Color(0xFFF1F5F9);
  static const Color textSecondaryDark = Color(0xFFCBD5E1);
  static const Color textMutedDark = Color(0xFFB6C1D1);

  static const Color splashBackgroundLight = Color(0xFFFFFFFF);
  static const Color splashBackgroundDark = Color(0xFF090B0F);
  static const Color splashCap = Color(0xFF18181B);
  static const Color splashCapDark = Color(0xFF09090B);
  static const Color splashGold = Color(0xFFEAB308);
  static const Color splashHighlight = Color(0xFF52525B);

  /// Accent du type de séance : CM bleu, TD sarcelle, TP violet.
  static Color couleurType(String type, {bool sombre = false}) =>
      switch (TypeSeance.depuis(type)) {
        TypeSeance.cm ||
        TypeSeance.cours => sombre ? coursAccentDark : coursAccent,
        TypeSeance.td => sombre ? tdAccentDark : tdAccent,
        TypeSeance.tp => sombre ? tpAccentDark : tpAccent,
        null => sombre ? primaryDark : primary,
      };

  /// Ombre douce, affichée uniquement en mode clair (fiche §1).
  static List<BoxShadow> ombreDouce(
    Brightness luminosite, {
    double blur = 14,
  }) => luminosite == Brightness.light
      ? [
          BoxShadow(
            color: FsoPalette.textPrimaryLight.withValues(alpha: 0.05),
            blurRadius: blur,
            offset: const Offset(0, 3),
          ),
        ]
      : const [];
}

/// Typographie unifiée de la fiche technique.
///
/// Manrope pour le français et l'anglais, IBM Plex Sans Arabic pour l'arabe ;
/// les chiffres utilisent des figures tabulaires pour aligner les horaires.
class FsoTypographie {
  static const String famille = 'packages/bawarii_ui/Manrope';

  /// Déclarée par le paquet `nadeem_font` (400 et 700).
  static const String familleArabe = 'packages/nadeem_font/IBMPlexSansArabic';

  static const List<FontFeature> chiffresTabulaires = [
    FontFeature.tabularFigures(),
  ];

  /// Police adaptée à la langue courante (arabe → IBM Plex Sans Arabic).
  static String famillePour(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? familleArabe : famille;
}

/// Durées d'animation partagées.
class AppMotion {
  static const page = Duration(milliseconds: 200);
}

class AppTheme {
  static ThemeData _construire(Brightness luminosite) {
    final clair = luminosite == Brightness.light;
    final palette = clair
        ? (
            canvas: FsoPalette.lightCanvas,
            carte: FsoPalette.lightCard,
            encart: FsoPalette.lightElevated,
            segment: FsoPalette.lightSegmentBg,
            contour: FsoPalette.lightOutline,
            texte: FsoPalette.textPrimaryLight,
            texteSecondaire: FsoPalette.textSecondaryLight,
            texteDiscret: FsoPalette.textMutedLight,
            primaire: FsoPalette.primary,
          )
        : (
            canvas: FsoPalette.darkCanvas,
            carte: FsoPalette.darkCard,
            encart: FsoPalette.darkElevated,
            segment: FsoPalette.darkSegmentBg,
            contour: FsoPalette.darkOutline,
            texte: FsoPalette.textPrimaryDark,
            texteSecondaire: FsoPalette.textSecondaryDark,
            texteDiscret: FsoPalette.textMutedDark,
            primaire: FsoPalette.primaryDark,
          );

    final scheme =
        ColorScheme.fromSeed(
          seedColor: clair ? FsoPalette.primary : FsoPalette.primaryDark,
          brightness: luminosite,
        ).copyWith(
          primary: palette.primaire,
          surface: palette.carte,
          onSurface: palette.texte,
          onSurfaceVariant: palette.texteDiscret,
          outlineVariant: palette.contour,
          secondaryContainer: palette.segment,
          onSecondaryContainer: palette.texte,
          surfaceContainerLowest: palette.canvas,
          surfaceContainerLow: palette.encart,
          surfaceContainer: palette.segment,
          surfaceContainerHigh: palette.encart,
          surfaceContainerHighest: palette.segment,
        );

    final texteCouleur = palette.texte;

    TextTheme construireTexte() => TextTheme(
      // Titres d'écrans et cartes vedettes : 22 px, w800.
      headlineSmall: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: texteCouleur,
        letterSpacing: -0.5,
        fontFeatures: FsoTypographie.chiffresTabulaires,
      ),
      // Titres de cartes vedettes : 19 px, w800.
      titleLarge: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w800,
        color: texteCouleur,
        letterSpacing: -0.35,
        fontFeatures: FsoTypographie.chiffresTabulaires,
      ),
      // Titres de section : 16.5 px, w700.
      titleMedium: TextStyle(
        fontSize: 16.5,
        fontWeight: FontWeight.w700,
        color: texteCouleur,
        letterSpacing: -0.3,
        fontFeatures: FsoTypographie.chiffresTabulaires,
      ),
      titleSmall: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: texteCouleur,
        fontFeatures: FsoTypographie.chiffresTabulaires,
      ),
      // Corps / sous-titres : 12.5–14 px, w400–w600.
      bodyLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: texteCouleur,
        fontFeatures: FsoTypographie.chiffresTabulaires,
      ),
      bodyMedium: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        color: palette.texteSecondaire,
        fontFeatures: FsoTypographie.chiffresTabulaires,
      ),
      bodySmall: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
        color: palette.texteDiscret,
        fontFeatures: FsoTypographie.chiffresTabulaires,
      ),
      labelLarge: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: texteCouleur,
        fontFeatures: FsoTypographie.chiffresTabulaires,
      ),
      labelMedium: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        color: palette.texteDiscret,
        fontFeatures: FsoTypographie.chiffresTabulaires,
      ),
      // Labels de navigation : 9.5–10 px.
      labelSmall: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        color: palette.texteDiscret,
        fontFeatures: FsoTypographie.chiffresTabulaires,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: luminosite,
      colorScheme: scheme,
      fontFamily: FsoTypographie.famille,
      scaffoldBackgroundColor: palette.canvas,
      textTheme: construireTexte(),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.canvas,
        foregroundColor: palette.texte,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: FsoTypographie.famille,
          fontSize: 16.5,
          fontWeight: FontWeight.w700,
          color: palette.texte,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.carte,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: palette.contour),
        ),
      ),
      dividerTheme: DividerThemeData(color: palette.contour, thickness: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        // Aucune pilule de surbrillance : l'onglet actif est signalé par la
        // couleur primaire et la graisse du texte uniquement (fiche §3).
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((etats) {
          final actif = etats.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: FsoTypographie.famille,
            fontSize: 9.5,
            fontWeight: actif ? FontWeight.w700 : FontWeight.w500,
            color: actif ? palette.primaire : palette.texteDiscret,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: clair ? palette.carte : FsoPalette.darkSidebar,
        indicatorColor: Colors.transparent,
        labelType: NavigationRailLabelType.all,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.carte,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.contour),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.contour),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.primaire, width: 1.5),
        ),
        labelStyle: TextStyle(color: palette.texteDiscret),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: FsoPalette.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: FsoTypographie.famille,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.primaire,
          side: BorderSide(color: palette.contour),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.segment,
        side: BorderSide(color: palette.contour),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
        labelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: palette.texteSecondaire,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.carte,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: clair
            ? FsoPalette.textPrimaryLight
            : FsoPalette.darkCard,
        contentTextStyle: TextStyle(
          fontFamily: FsoTypographie.famille,
          color: clair ? Colors.white : FsoPalette.textPrimaryDark,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (etats) => etats.contains(WidgetState.selected)
              ? Colors.white
              : palette.texteDiscret,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (etats) => etats.contains(WidgetState.selected)
              ? palette.primaire
              : palette.segment,
        ),
      ),
      splashFactory: InkRipple.splashFactory,
    );
  }

  static final ThemeData light = _construire(Brightness.light);
  static final ThemeData dark = _construire(Brightness.dark);
}
