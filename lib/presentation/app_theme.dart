import 'package:material_ui/material_ui.dart';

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
  static const Color darkActivePill = Color(0xFF252C3B);
  static const Color darkOutline = Color(0xFF293241);

  static const Color primary = Color(0xFF1A73E8);
  static const Color primaryHover = Color(0xFF1557B0);
  static const Color primaryDark = Color(0xFF60A5FA);
  static const Color coursAccent = primary;
  static const Color tdAccent = Color(0xFF0D9488);
  static const Color tpAccent = Color(0xFF7C3AED);
  static const Color amberAccent = Color(0xFFD97706);
  static const Color amberText = Color(0xFFB45309);
  static const Color redAccent = Color(0xFFDC2626);
  static const Color greenAccent = Color(0xFF16A34A);

  static const Color textPrimaryLight = Color(0xFF0F172A);
  static const Color textSecondaryLight = Color(0xFF475569);
  static const Color textMutedLight = Color(0xFF64748B);
  static const Color textPrimaryDark = Color(0xFFF1F5F9);
  static const Color textSecondaryDark = Color(0xFFCBD5E1);
  static const Color textMutedDark = Color(0xFF94A3B8);

  static const Color splashBackground = Color(0xFF09090B);
  static const Color splashCap = Color(0xFF18181B);
  static const Color splashGold = Color(0xFFEAB308);
  static const Color splashHighlight = Color(0xFF52525B);
}

class AppMotion {
  static const page = Duration(milliseconds: 200);
}

class AppTheme {
  static final ThemeData light = ThemeData(
    brightness: Brightness.light,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: FsoPalette.primary,
          brightness: Brightness.light,
        ).copyWith(
          surface: FsoPalette.lightCard,
          onSurface: FsoPalette.textPrimaryLight,
          onSurfaceVariant: FsoPalette.textMutedLight,
          outlineVariant: FsoPalette.lightOutline,
        ),
    scaffoldBackgroundColor: FsoPalette.lightCanvas,
    appBarTheme: const AppBarTheme(
      backgroundColor: FsoPalette.lightCanvas,
      foregroundColor: FsoPalette.textPrimaryLight,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: FsoPalette.lightCard,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    useMaterial3: true,
  );

  static final ThemeData dark = ThemeData(
    brightness: Brightness.dark,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: FsoPalette.primaryDark,
          brightness: Brightness.dark,
        ).copyWith(
          surface: FsoPalette.darkCard,
          onSurface: FsoPalette.textPrimaryDark,
          onSurfaceVariant: FsoPalette.textMutedDark,
          outlineVariant: FsoPalette.darkOutline,
        ),
    scaffoldBackgroundColor: FsoPalette.darkCanvas,
    appBarTheme: const AppBarTheme(
      backgroundColor: FsoPalette.darkCanvas,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: FsoPalette.darkCard,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    useMaterial3: true,
  );
}
