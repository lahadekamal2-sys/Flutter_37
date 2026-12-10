# Application Flutter complète — FSO Oujda Emploi du temps

Ce document contient l’intégralité du projet Flutter (`pubspec.yaml` + `lib/main.dart`, 100 % complet sans aucune coupure) reproduisant fidèlement le design, les animations (écran de lancement UMP avec lancer du chapeau, fondus photo, transitions natives Google Android & Apple iOS), les thèmes (Clair / Sombre / Auto + Material 3 & Cupertino adaptatifs), les langues FR / EN / AR (avec support RTL complet), l’export `.ics`, la carte du campus et le mode Administration caché.

## 1. Installation rapide

1. Créez un nouveau projet Flutter :
   ```bash
   flutter create fso_oujda_timetable
   cd fso_oujda_timetable
   ```
2. Copiez les 7 images du campus depuis `src/assets/images/` (du projet web) vers `assets/images/` dans votre projet Flutter :
   - `fso_crest_logo_1796355050685.jpg`
   - `fso_campus_gate_1796355051810.jpg`
   - `fso_campus_esplanade_1796355052804.jpg`
   - `fso_modern_amphi_1796355053931.jpg`
   - `fso_td_room_1796356986847.jpg`
   - `fso_science_lab_1796355054668.jpg`
   - `fso_science_atrium_1796355053572.jpg`
3. Remplacez `pubspec.yaml` et `lib/main.dart` par les codes ci-dessous, puis exécutez :
   ```bash
   flutter pub get
   flutter run
   ```

> **Accès Administration caché (sans aucun indice dans l’interface étudiante)** :
> - Sur l’écran d’accueil ou dans **Profil**, appuyez **5 fois rapidement** (ou maintenez ~0,7 s) sur l’emblème **FSO** en haut ou sur la mention **« FSO Oujda »** en bas de la page Profil.
> - Sur ordinateur : maintenez ~0,7 s sur le blason en haut de la barre latérale ou utilisez `Ctrl + Shift + A` (`Cmd + Shift + A` sur macOS).
> - Code d’accès par défaut : `FSO2026` (modifiable depuis l’onglet *Annonces & Système*).

---

## 2. `pubspec.yaml`

```yaml
name: fso_oujda_timetable
description: Emploi du temps officiel de la Faculté des Sciences d'Oujda (Université Mohammed Ier).
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: '>=3.4.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  flutter_localizations:
    sdk: flutter
  cupertino_icons: ^1.0.8
  google_fonts: ^6.2.1
  shared_preferences: ^2.3.2

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^4.0.0

flutter:
  uses-material-design: true
  assets:
    - assets/images/fso_crest_logo_1796355050685.jpg
    - assets/images/fso_campus_gate_1796355051810.jpg
    - assets/images/fso_campus_esplanade_1796355052804.jpg
    - assets/images/fso_modern_amphi_1796355053931.jpg
    - assets/images/fso_td_room_1796356986847.jpg
    - assets/images/fso_science_lab_1796355054668.jpg
    - assets/images/fso_science_atrium_1796355053572.jpg
```

---

## 3. `lib/main.dart` (Code complet)

```dart
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const FsoOujdaApp());
}

// ============================================================================
// 1. DESIGN TOKENS & GOOGLE / iOS ADAPTIVE THEMING
// ============================================================================

class FsoPalette {
  static const Color lightCanvas = Color(0xFFF5F6F8);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightElevated = Color(0xFFF8FAFC);
  static const Color lightSegmentBg = Color(0xFFE8ECF2);

  static const Color darkCanvas = Color(0xFF090B0F);
  static const Color darkCard = Color(0xFF11151D);
  static const Color darkElevated = Color(0xFF161B26);
  static const Color darkSidebar = Color(0xFF0E1219);
  static const Color darkActivePill = Color(0xFF252C3B);

  static const Color primary = Color(0xFF1A73E8);
  static const Color primaryHover = Color(0xFF1557B0);
  static const Color primaryDark = Color(0xFF60A5FA);

  static const Color textPrimaryLight = Color(0xFF0F172A);
  static const Color textSecondaryLight = Color(0xFF475569);
  static const Color textMutedLight = Color(0xFF64748B);

  static const Color textPrimaryDark = Color(0xFFF1F5F9);
  static const Color textSecondaryDark = Color(0xFFCBD5E1);
  static const Color textMutedDark = Color(0xFF94A3B8);

  static const Color coursAccent = Color(0xFF1A73E8);
  static const Color tdAccent = Color(0xFF0D9488);
  static const Color tpAccent = Color(0xFF7C3AED);
  static const Color amberAccent = Color(0xFFD97706);
  static const Color amberText = Color(0xFFB45309);
  static const Color redAccent = Color(0xFFDC2626);
  static const Color greenAccent = Color(0xFF16A34A);
}

class FsoAssets {
  static const String crestLogo = 'assets/images/fso_crest_logo_1796355050685.jpg';
  static const String campusGate = 'assets/images/fso_campus_gate_1796355051810.jpg';
  static const String campusEsplanade = 'assets/images/fso_campus_esplanade_1796355052804.jpg';
  static const String modernAmphi = 'assets/images/fso_modern_amphi_1796355053931.jpg';
  static const String tdRoom = 'assets/images/fso_td_room_1796356986847.jpg';
  static const String scienceLab = 'assets/images/fso_science_lab_1796355054668.jpg';
  static const String scienceAtrium = 'assets/images/fso_science_atrium_1796355053572.jpg';
}

TextStyle fsoDisplayStyle(
  BuildContext context, {
  double fontSize = 20,
  FontWeight fontWeight = FontWeight.w700,
  Color? color,
  AppLanguage lang = AppLanguage.fr,
  double? height,
  TextDecoration? decoration,
}) {
  final isAr = lang == AppLanguage.ar;
  final base = isAr
      ? GoogleFonts.ibmPlexSansArabic(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
          decoration: decoration,
        )
      : GoogleFonts.plusJakartaSans(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          letterSpacing: -0.02 * fontSize,
          height: height,
          decoration: decoration,
        );
  return base;
}

TextStyle fsoBodyStyle(
  BuildContext context, {
  double fontSize = 14,
  FontWeight fontWeight = FontWeight.w400,
  Color? color,
  AppLanguage lang = AppLanguage.fr,
  double? height,
  TextDecoration? decoration,
}) {
  final isAr = lang == AppLanguage.ar;
  return isAr
      ? GoogleFonts.ibmPlexSansArabic(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height ?? 1.55,
          decoration: decoration,
        )
      : GoogleFonts.dmSans(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
          height: height,
          decoration: decoration,
        );
}

TextStyle fsoMonoStyle({
  double fontSize = 12,
  FontWeight fontWeight = FontWeight.w600,
  Color? color,
  double? height,
}) {
  return GoogleFonts.jetBrainsMono(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    height: height,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

ThemeData buildFsoTheme(Brightness brightness, AppLanguage lang) {
  final isDark = brightness == Brightness.dark;
  final canvas = isDark ? FsoPalette.darkCanvas : FsoPalette.lightCanvas;
  final card = isDark ? FsoPalette.darkCard : FsoPalette.lightCard;
  final primary = isDark ? FsoPalette.primaryDark : FsoPalette.primary;
  final onBg = isDark ? FsoPalette.textPrimaryDark : FsoPalette.textPrimaryLight;

  final baseText = lang == AppLanguage.ar
      ? GoogleFonts.ibmPlexSansArabicTextTheme()
      : GoogleFonts.dmSansTextTheme();

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: canvas,
    primaryColor: primary,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: isDark ? FsoPalette.darkCanvas : Colors.white,
      secondary: FsoPalette.tdAccent,
      onSecondary: Colors.white,
      error: FsoPalette.redAccent,
      onError: Colors.white,
      surface: card,
      onSurface: onBg,
    ),
    textTheme: baseText.apply(bodyColor: onBg, displayColor: onBg),
    cupertinoOverrideTheme: CupertinoThemeData(
      brightness: brightness,
      primaryColor: primary,
      scaffoldBackgroundColor: canvas,
      barBackgroundColor: card.withValues(alpha: 0.9),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
      },
    ),
    dividerColor: isDark
        ? Colors.white.withValues(alpha: 0.07)
        : Colors.black.withValues(alpha: 0.06),
    cardColor: card,
  );
}

// ============================================================================
// 2. DOMAIN MODELS & SERIALIZATION
// ============================================================================

enum FsoSessionType { cours, td, tp }

enum FsoSessionStatus { active, roomChanged, cancelled }

enum ThemePreference { light, dark, auto }

enum AppLanguage { fr, ar, en }

enum FsoTab { today, week, alerts, profile, settings, admin }

enum WeekViewMode { day, grid, month }

FsoSessionType parseSessionType(String? raw) {
  switch (raw) {
    case 'TD':
      return FsoSessionType.td;
    case 'TP':
      return FsoSessionType.tp;
    default:
      return FsoSessionType.cours;
  }
}

String sessionTypeToJson(FsoSessionType t) {
  switch (t) {
    case FsoSessionType.cours:
      return 'Cours';
    case FsoSessionType.td:
      return 'TD';
    case FsoSessionType.tp:
      return 'TP';
  }
}

FsoSessionStatus parseSessionStatus(String? raw) {
  switch (raw) {
    case 'room_changed':
      return FsoSessionStatus.roomChanged;
    case 'cancelled':
      return FsoSessionStatus.cancelled;
    default:
      return FsoSessionStatus.active;
  }
}

String sessionStatusToJson(FsoSessionStatus s) {
  switch (s) {
    case FsoSessionStatus.roomChanged:
      return 'room_changed';
    case FsoSessionStatus.cancelled:
      return 'cancelled';
    case FsoSessionStatus.active:
      return 'active';
  }
}

class FiliereInfo {
  final String code;
  final String nameFr;
  final String nameEn;
  final String nameAr;
  final String departmentFr;
  final String departmentEn;
  final String departmentAr;

  const FiliereInfo({
    required this.code,
    required this.nameFr,
    required this.nameEn,
    required this.nameAr,
    required this.departmentFr,
    required this.departmentEn,
    required this.departmentAr,
  });

  factory FiliereInfo.fromJson(Map<String, dynamic> j) => FiliereInfo(
        code: (j['code'] ?? '').toString(),
        nameFr: (j['nameFr'] ?? '').toString(),
        nameEn: (j['nameEn'] ?? j['nameFr'] ?? '').toString(),
        nameAr: (j['nameAr'] ?? j['nameFr'] ?? '').toString(),
        departmentFr: (j['departmentFr'] ?? '').toString(),
        departmentEn: (j['departmentEn'] ?? j['departmentFr'] ?? '').toString(),
        departmentAr: (j['departmentAr'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'code': code,
        'nameFr': nameFr,
        'nameEn': nameEn,
        'nameAr': nameAr,
        'departmentFr': departmentFr,
        'departmentEn': departmentEn,
        'departmentAr': departmentAr,
      };
}

class FsoRoom {
  final String id;
  final String name;
  final String? nameEn;
  final String nameAr;
  final String building;
  final String? buildingEn;
  final String buildingAr;
  final String category; // 'amphi' | 'td' | 'labo'
  final int capacity;
  final String imageUrl;
  final double mapX;
  final double mapY;

  const FsoRoom({
    required this.id,
    required this.name,
    this.nameEn,
    required this.nameAr,
    required this.building,
    this.buildingEn,
    required this.buildingAr,
    required this.category,
    required this.capacity,
    required this.imageUrl,
    required this.mapX,
    required this.mapY,
  });

  factory FsoRoom.fromJson(Map<String, dynamic> j) => FsoRoom(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        nameEn: j['nameEn']?.toString(),
        nameAr: (j['nameAr'] ?? j['name'] ?? '').toString(),
        building: (j['building'] ?? '').toString(),
        buildingEn: j['buildingEn']?.toString(),
        buildingAr: (j['buildingAr'] ?? j['building'] ?? '').toString(),
        category: (j['category'] ?? 'td').toString(),
        capacity: (j['capacity'] as num?)?.toInt() ?? 40,
        imageUrl: (j['imageUrl'] ?? FsoAssets.tdRoom).toString(),
        mapX: (j['mapX'] as num?)?.toDouble() ?? 50,
        mapY: (j['mapY'] as num?)?.toDouble() ?? 45,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'nameEn': nameEn,
        'nameAr': nameAr,
        'building': building,
        'buildingEn': buildingEn,
        'buildingAr': buildingAr,
        'category': category,
        'capacity': capacity,
        'imageUrl': imageUrl,
        'mapX': mapX,
        'mapY': mapY,
      };
}

class FsoSession {
  final String id;
  final String filiere;
  final String semestre;
  final String groupe;
  final String moduleCode;
  final String moduleFr;
  final String? moduleEn;
  final String moduleAr;
  final FsoSessionType type;
  final String teacher;
  final String roomId;
  final int dayIndex; // 0=Lundi .. 5=Samedi
  final double startHour;
  final double endHour;
  final FsoSessionStatus status;
  final String? previousRoomId;
  final bool reminderEnabled;
  final String updatedAt;

  const FsoSession({
    required this.id,
    required this.filiere,
    required this.semestre,
    required this.groupe,
    required this.moduleCode,
    required this.moduleFr,
    this.moduleEn,
    required this.moduleAr,
    required this.type,
    required this.teacher,
    required this.roomId,
    required this.dayIndex,
    required this.startHour,
    required this.endHour,
    required this.status,
    this.previousRoomId,
    required this.reminderEnabled,
    required this.updatedAt,
  });

  FsoSession copyWith({
    String? id,
    String? filiere,
    String? semestre,
    String? groupe,
    String? moduleCode,
    String? moduleFr,
    String? moduleEn,
    String? moduleAr,
    FsoSessionType? type,
    String? teacher,
    String? roomId,
    int? dayIndex,
    double? startHour,
    double? endHour,
    FsoSessionStatus? status,
    String? previousRoomId,
    bool? reminderEnabled,
    String? updatedAt,
  }) =>
      FsoSession(
        id: id ?? this.id,
        filiere: filiere ?? this.filiere,
        semestre: semestre ?? this.semestre,
        groupe: groupe ?? this.groupe,
        moduleCode: moduleCode ?? this.moduleCode,
        moduleFr: moduleFr ?? this.moduleFr,
        moduleEn: moduleEn ?? this.moduleEn,
        moduleAr: moduleAr ?? this.moduleAr,
        type: type ?? this.type,
        teacher: teacher ?? this.teacher,
        roomId: roomId ?? this.roomId,
        dayIndex: dayIndex ?? this.dayIndex,
        startHour: startHour ?? this.startHour,
        endHour: endHour ?? this.endHour,
        status: status ?? this.status,
        previousRoomId: previousRoomId ?? this.previousRoomId,
        reminderEnabled: reminderEnabled ?? this.reminderEnabled,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  factory FsoSession.fromJson(Map<String, dynamic> j) => FsoSession(
        id: (j['id'] ?? '').toString(),
        filiere: (j['filiere'] ?? 'SMI').toString(),
        semestre: (j['semestre'] ?? 'S5').toString(),
        groupe: (j['groupe'] ?? 'G1').toString(),
        moduleCode: (j['moduleCode'] ?? '').toString(),
        moduleFr: (j['moduleFr'] ?? '').toString(),
        moduleEn: j['moduleEn']?.toString(),
        moduleAr: (j['moduleAr'] ?? j['moduleFr'] ?? '').toString(),
        type: parseSessionType(j['type']?.toString()),
        teacher: (j['teacher'] ?? '').toString(),
        roomId: (j['roomId'] ?? 'amphi_a').toString(),
        dayIndex: (j['dayIndex'] as num?)?.toInt() ?? 0,
        startHour: (j['startHour'] as num?)?.toDouble() ?? 8.5,
        endHour: (j['endHour'] as num?)?.toDouble() ?? 10.5,
        status: parseSessionStatus(j['status']?.toString()),
        previousRoomId: j['previousRoomId']?.toString(),
        reminderEnabled: j['reminderEnabled'] == true,
        updatedAt: (j['updatedAt'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'filiere': filiere,
        'semestre': semestre,
        'groupe': groupe,
        'moduleCode': moduleCode,
        'moduleFr': moduleFr,
        'moduleEn': moduleEn,
        'moduleAr': moduleAr,
        'type': sessionTypeToJson(type),
        'teacher': teacher,
        'roomId': roomId,
        'dayIndex': dayIndex,
        'startHour': startHour,
        'endHour': endHour,
        'status': sessionStatusToJson(status),
        'previousRoomId': previousRoomId,
        'reminderEnabled': reminderEnabled,
        'updatedAt': updatedAt,
      };
}

class FsoAlert {
  final String id;
  final String kind; // 'room_changed' | 'cancelled' | 'restored' | 'info'
  final String? sessionId;
  final String titleFr;
  final String? titleEn;
  final String titleAr;
  final String detailFr;
  final String? detailEn;
  final String detailAr;
  final String timestamp;
  final bool read;

  const FsoAlert({
    required this.id,
    required this.kind,
    this.sessionId,
    required this.titleFr,
    this.titleEn,
    required this.titleAr,
    required this.detailFr,
    this.detailEn,
    required this.detailAr,
    required this.timestamp,
    required this.read,
  });

  FsoAlert copyWith({bool? read}) => FsoAlert(
        id: id,
        kind: kind,
        sessionId: sessionId,
        titleFr: titleFr,
        titleEn: titleEn,
        titleAr: titleAr,
        detailFr: detailFr,
        detailEn: detailEn,
        detailAr: detailAr,
        timestamp: timestamp,
        read: read ?? this.read,
      );

  factory FsoAlert.fromJson(Map<String, dynamic> j) => FsoAlert(
        id: (j['id'] ?? '').toString(),
        kind: (j['kind'] ?? 'info').toString(),
        sessionId: j['sessionId']?.toString(),
        titleFr: (j['titleFr'] ?? '').toString(),
        titleEn: j['titleEn']?.toString(),
        titleAr: (j['titleAr'] ?? j['titleFr'] ?? '').toString(),
        detailFr: (j['detailFr'] ?? '').toString(),
        detailEn: j['detailEn']?.toString(),
        detailAr: (j['detailAr'] ?? j['detailFr'] ?? '').toString(),
        timestamp: (j['timestamp'] ?? '').toString(),
        read: j['read'] == true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'sessionId': sessionId,
        'titleFr': titleFr,
        'titleEn': titleEn,
        'titleAr': titleAr,
        'detailFr': detailFr,
        'detailEn': detailEn,
        'detailAr': detailAr,
        'timestamp': timestamp,
        'read': read,
      };
}

class AdminAuditEntry {
  final String id;
  final String actionFr;
  final String? actionEn;
  final String actionAr;
  final String target;
  final String timestamp;

  const AdminAuditEntry({
    required this.id,
    required this.actionFr,
    this.actionEn,
    required this.actionAr,
    required this.target,
    required this.timestamp,
  });

  factory AdminAuditEntry.fromJson(Map<String, dynamic> j) => AdminAuditEntry(
        id: (j['id'] ?? '').toString(),
        actionFr: (j['actionFr'] ?? '').toString(),
        actionEn: j['actionEn']?.toString(),
        actionAr: (j['actionAr'] ?? j['actionFr'] ?? '').toString(),
        target: (j['target'] ?? '').toString(),
        timestamp: (j['timestamp'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'actionFr': actionFr,
        'actionEn': actionEn,
        'actionAr': actionAr,
        'target': target,
        'timestamp': timestamp,
      };
}

class StudentPrefs {
  final bool hasCompletedSetup;
  final bool rememberProfile;
  final String filiere;
  final String semestre;
  final String groupe;
  final int reminderMinutes; // 5 | 15 | 30
  final ThemePreference theme;
  final AppLanguage language;

  const StudentPrefs({
    required this.hasCompletedSetup,
    required this.rememberProfile,
    required this.filiere,
    required this.semestre,
    required this.groupe,
    required this.reminderMinutes,
    required this.theme,
    required this.language,
  });

  StudentPrefs copyWith({
    bool? hasCompletedSetup,
    bool? rememberProfile,
    String? filiere,
    String? semestre,
    String? groupe,
    int? reminderMinutes,
    ThemePreference? theme,
    AppLanguage? language,
  }) =>
      StudentPrefs(
        hasCompletedSetup: hasCompletedSetup ?? this.hasCompletedSetup,
        rememberProfile: rememberProfile ?? this.rememberProfile,
        filiere: filiere ?? this.filiere,
        semestre: semestre ?? this.semestre,
        groupe: groupe ?? this.groupe,
        reminderMinutes: reminderMinutes ?? this.reminderMinutes,
        theme: theme ?? this.theme,
        language: language ?? this.language,
      );

  factory StudentPrefs.fromJson(Map<String, dynamic> j) {
    final th = j['theme'] == 'light'
        ? ThemePreference.light
        : j['theme'] == 'dark'
            ? ThemePreference.dark
            : ThemePreference.auto;
    final lg = j['language'] == 'ar'
        ? AppLanguage.ar
        : j['language'] == 'en'
            ? AppLanguage.en
            : AppLanguage.fr;
    return StudentPrefs(
      hasCompletedSetup: j['hasCompletedSetup'] == true,
      rememberProfile: j['rememberProfile'] == true,
      filiere: (j['filiere'] ?? 'SMI').toString(),
      semestre: (j['semestre'] ?? 'S5').toString(),
      groupe: (j['groupe'] ?? 'G1').toString(),
      reminderMinutes: (j['reminderMinutes'] as num?)?.toInt() ?? 15,
      theme: th,
      language: lg,
    );
  }

  Map<String, dynamic> toJson() => {
        'hasCompletedSetup': hasCompletedSetup,
        'rememberProfile': rememberProfile,
        'filiere': filiere,
        'semestre': semestre,
        'groupe': groupe,
        'reminderMinutes': reminderMinutes,
        'theme': theme.name,
        'language': language.name,
      };
}

// ============================================================================
// 3. LOCALIZATION & TRANSLATION HELPERS (FR / EN / AR)
// ============================================================================

String tr(AppLanguage lang, String fr, String en, String ar) {
  if (lang == AppLanguage.ar) return ar;
  if (lang == AppLanguage.en) return en;
  return fr;
}

const Map<AppLanguage, List<String>> kDaysI18n = {
  AppLanguage.fr: ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi'],
  AppLanguage.ar: ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'],
  AppLanguage.en: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'],
};

const Map<AppLanguage, List<String>> kDaysShortI18n = {
  AppLanguage.fr: ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam'],
  AppLanguage.ar: ['إثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت'],
  AppLanguage.en: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'],
};

String getRoomLabel(FsoRoom? room, AppLanguage lang) {
  if (room == null) return '';
  if (lang == AppLanguage.ar) return room.nameAr;
  if (lang == AppLanguage.en) return room.nameEn ?? room.name;
  return room.name;
}

String getRoomBuildingLabel(FsoRoom? room, AppLanguage lang) {
  if (room == null) return '';
  if (lang == AppLanguage.ar) return room.buildingAr;
  if (lang == AppLanguage.en) return room.buildingEn ?? room.building;
  return room.building;
}

String getModuleLabel(FsoSession s, AppLanguage lang) {
  if (lang == AppLanguage.ar) return s.moduleAr;
  if (lang == AppLanguage.en) return s.moduleEn ?? s.moduleFr;
  return s.moduleFr;
}

String getFiliereLabel(FiliereInfo info, AppLanguage lang) {
  if (lang == AppLanguage.ar) return info.nameAr;
  if (lang == AppLanguage.en) return info.nameEn;
  return info.nameFr;
}

String getFiliereDeptLabel(FiliereInfo info, AppLanguage lang) {
  if (lang == AppLanguage.ar) return info.departmentAr;
  if (lang == AppLanguage.en) return info.departmentEn;
  return info.departmentFr;
}

String getAlertTitle(FsoAlert al, AppLanguage lang) {
  if (lang == AppLanguage.ar) return al.titleAr;
  if (lang == AppLanguage.en) return al.titleEn ?? al.titleFr;
  return al.titleFr;
}

String getAlertDetail(FsoAlert al, AppLanguage lang) {
  if (lang == AppLanguage.ar) return al.detailAr;
  if (lang == AppLanguage.en) return al.detailEn ?? al.detailFr;
  return al.detailFr;
}

String getAuditAction(AdminAuditEntry entry, AppLanguage lang) {
  if (lang == AppLanguage.ar) return entry.actionAr;
  if (lang == AppLanguage.en) return entry.actionEn ?? entry.actionFr;
  return entry.actionFr;
}

String getSessionTypeLabel(FsoSessionType type, AppLanguage lang) {
  switch (type) {
    case FsoSessionType.cours:
      return tr(lang, 'Cours', 'Lecture', 'محاضرة');
    case FsoSessionType.td:
      return tr(lang, 'TD', 'TD', 'أشغال موجهة');
    case FsoSessionType.tp:
      return tr(lang, 'TP', 'TP', 'أشغال تطبيقية');
  }
}

// ============================================================================
// 4. TIME, SCHEDULE & iCAL HELPERS
// ============================================================================

String formatFsoHour(double hour) {
  final h = hour.floor();
  final m = ((hour - h) * 60).round();
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}

bool hoursOverlap(double aStart, double aEnd, double bStart, double bEnd) =>
    aStart < bEnd && bStart < aEnd;

int getTodayDayIndex([DateTime? now]) {
  final d = (now ?? DateTime.now()).weekday; // 1=Mon..7=Sun
  return d == DateTime.sunday ? -1 : d - 1;
}

double getCurrentHourFloat([DateTime? now]) {
  final dt = now ?? DateTime.now();
  return dt.hour + dt.minute / 60.0;
}

String formatCountdown(int minutesTotal, AppLanguage lang) {
  final clamped = math.max(0, minutesTotal);
  final hrs = clamped ~/ 60;
  final mins = clamped % 60;
  if (hrs > 0) {
    return lang == AppLanguage.ar
        ? '$hrs س $mins د'
        : '${hrs}h ${mins.toString().padLeft(2, '0')} min';
  }
  return lang == AppLanguage.ar ? '$mins دقيقة' : '$mins min';
}

enum NextSessionState { current, upcomingToday, upcomingWeek, none }

class NextSessionResult {
  final FsoSession? session;
  final NextSessionState state;
  final int minutesDelta;

  const NextSessionResult({
    required this.session,
    required this.state,
    required this.minutesDelta,
  });
}

NextSessionResult getNextOrCurrentSession(List<FsoSession> sessions, [DateTime? now]) {
  final current = now ?? DateTime.now();
  final active = sessions.where((s) => s.status != FsoSessionStatus.cancelled).toList();
  if (active.isEmpty) {
    return const NextSessionResult(session: null, state: NextSessionState.none, minutesDelta: 0);
  }

  final todayIdx = getTodayDayIndex(current);
  final nowHour = getCurrentHourFloat(current);

  if (todayIdx >= 0) {
    final todaySessions = active.where((s) => s.dayIndex == todayIdx).toList()
      ..sort((a, b) => a.startHour.compareTo(b.startHour));

    for (final s in todaySessions) {
      if (nowHour >= s.startHour && nowHour < s.endHour) {
        return NextSessionResult(
          session: s,
          state: NextSessionState.current,
          minutesDelta: ((s.endHour - nowHour) * 60).round(),
        );
      }
    }

    for (final s in todaySessions) {
      if (s.startHour > nowHour) {
        return NextSessionResult(
          session: s,
          state: NextSessionState.upcomingToday,
          minutesDelta: ((s.startHour - nowHour) * 60).round(),
        );
      }
    }
  }

  final baseIdx = todayIdx < 0 ? 0 : (todayIdx + 1) % 6;
  for (int offset = 0; offset < 6; offset++) {
    final checkDay = (baseIdx + offset) % 6;
    final dayMatches = active.where((s) => s.dayIndex == checkDay).toList()
      ..sort((a, b) => a.startHour.compareTo(b.startHour));
    if (dayMatches.isNotEmpty) {
      final target = dayMatches.first;
      final daysAhead = todayIdx < 0 ? checkDay + 1 : offset + 1;
      final minsAhead = ((daysAhead * 24 - nowHour + target.startHour) * 60).round();
      return NextSessionResult(
        session: target,
        state: NextSessionState.upcomingWeek,
        minutesDelta: minsAhead,
      );
    }
  }

  return const NextSessionResult(session: null, state: NextSessionState.none, minutesDelta: 0);
}

List<String> getNextFourWeeksReminders(
  FsoSession session,
  int reminderMinutes,
  AppLanguage lang,
) {
  final dates = <String>[];
  final today = DateTime.now();
  final currentWeekday = today.weekday; // 1=Mon..7=Sun
  final targetWeekday = session.dayIndex + 1; // 1..6

  int deltaDays = targetWeekday - currentWeekday;
  if (deltaDays < 0) deltaDays += 7;

  final shortDays = kDaysShortI18n[lang]!;
  for (int week = 0; week < 4; week++) {
    final dt = today.add(Duration(days: deltaDays + week * 7));
    final totalMinutes = (session.startHour * 60).round() - reminderMinutes;
    final remH = totalMinutes ~/ 60;
    final remM = totalMinutes % 60;
    final dayStr = dt.weekday <= 6 ? shortDays[dt.weekday - 1] : '';
    final datePart =
        '$dayStr ${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}';
    dates.add(
      '$datePart · ${remH.toString().padLeft(2, '0')}:${remM.toString().padLeft(2, '0')}',
    );
  }
  return dates;
}

String buildFsoICalString(List<FsoSession> sessions, List<FsoRoom> rooms, AppLanguage lang) {
  final now = DateTime.now();
  final diffToMonday = 1 - now.weekday;
  final monday = DateTime(now.year, now.month, now.day).add(Duration(days: diffToMonday));

  String toIcsDate(int dayIdx, double hourFloat) {
    final dt = monday.add(Duration(days: dayIdx));
    final h = hourFloat.floor();
    final m = ((hourFloat - h) * 60).round();
    return '${dt.year}${dt.month.toString().padLeft(2, '0')}${dt.day.toString().padLeft(2, '0')}T'
        '${h.toString().padLeft(2, '0')}${m.toString().padLeft(2, '0')}00';
  }

  final lines = <String>[
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//FSO Oujda//Emploi du temps//${lang.name.toUpperCase()}',
    'CALSCALE:GREGORIAN',
  ];

  for (final s in sessions.where((e) => e.status != FsoSessionStatus.cancelled)) {
    final room = rooms.where((r) => r.id == s.roomId).firstOrNull;
    final typeLabel = getSessionTypeLabel(s.type, lang);
    final moduleLabel = getModuleLabel(s, lang);
    final loc = room != null
        ? '${getRoomLabel(room, lang)} - ${getRoomBuildingLabel(room, lang)}'
        : 'FSO Oujda';

    lines.addAll([
      'BEGIN:VEVENT',
      'UID:${s.id}@fso.ump.ma',
      'SUMMARY:[$typeLabel] $moduleLabel',
      'LOCATION:$loc',
      'DESCRIPTION:${s.moduleCode} · ${s.teacher} · ${formatFsoHour(s.startHour)}-${formatFsoHour(s.endHour)}',
      'DTSTART:${toIcsDate(s.dayIndex, s.startHour)}',
      'DTEND:${toIcsDate(s.dayIndex, s.endHour)}',
      'RRULE:FREQ=WEEKLY;COUNT=12',
      'END:VEVENT',
    ]);
  }
  lines.add('END:VCALENDAR');
  return lines.join('\r\n');
}

// ============================================================================
// 5. OFFICIAL FSO OUJDA SEED DATA & CURRICULUM GENERATOR
// ============================================================================

const List<FiliereInfo> kFsoFilieres = [
  FiliereInfo(
    code: 'SMI',
    nameFr: 'Sciences Mathématiques et Informatique',
    nameEn: 'Mathematical & Computer Sciences',
    nameAr: 'العلوم الرياضية والمعلوميات',
    departmentFr: 'Département d’Informatique',
    departmentEn: 'Department of Computer Science',
    departmentAr: 'شعبة المعلوميات',
  ),
  FiliereInfo(
    code: 'SMA',
    nameFr: 'Sciences Mathématiques et Applications',
    nameEn: 'Mathematical Sciences & Applications',
    nameAr: 'العلوم الرياضية والتطبيقات',
    departmentFr: 'Département de Mathématiques',
    departmentEn: 'Department of Mathematics',
    departmentAr: 'شعبة الرياضيات',
  ),
  FiliereInfo(
    code: 'SMP',
    nameFr: 'Sciences de la Matière Physique',
    nameEn: 'Physical Matter Sciences',
    nameAr: 'علوم المادة الفيزيائية',
    departmentFr: 'Département de Physique',
    departmentEn: 'Department of Physics',
    departmentAr: 'شعبة الفيزياء',
  ),
  FiliereInfo(
    code: 'SMC',
    nameFr: 'Sciences de la Matière Chimie',
    nameEn: 'Chemical Matter Sciences',
    nameAr: 'علوم المادة الكيميائية',
    departmentFr: 'Département de Chimie',
    departmentEn: 'Department of Chemistry',
    departmentAr: 'شعبة الكيمياء',
  ),
  FiliereInfo(
    code: 'SVI',
    nameFr: 'Sciences de la Vie',
    nameEn: 'Life Sciences',
    nameAr: 'علوم الحياة',
    departmentFr: 'Département de Biologie',
    departmentEn: 'Department of Biology',
    departmentAr: 'شعبة البيولوجيا',
  ),
  FiliereInfo(
    code: 'STU',
    nameFr: 'Sciences de la Terre et de l’Univers',
    nameEn: 'Earth & Universe Sciences',
    nameAr: 'علوم الأرض والكون',
    departmentFr: 'Département de Géologie',
    departmentEn: 'Department of Geology',
    departmentAr: 'شعبة الجيولوجيا',
  ),
];

const List<String> kFsoSemestres = ['S1', 'S2', 'S3', 'S4', 'S5', 'S6'];
const List<String> kFsoGroupes = ['G1', 'G2', 'G3'];

const List<FsoRoom> kFsoRooms = [
  FsoRoom(
    id: 'amphi_a',
    name: 'Amphi A (Ibn Khaldoun)',
    nameEn: 'Lecture Hall A (Ibn Khaldoun)',
    nameAr: 'المدرج أ (ابن خلدون)',
    building: 'Pôle Amphithéâtres',
    buildingEn: 'Lecture Halls Wing',
    buildingAr: 'قطب المدرجات',
    category: 'amphi',
    capacity: 220,
    imageUrl: FsoAssets.modernAmphi,
    mapX: 25,
    mapY: 30,
  ),
  FsoRoom(
    id: 'amphi_b',
    name: 'Amphi B (Al Khawarizmi)',
    nameEn: 'Lecture Hall B (Al Khawarizmi)',
    nameAr: 'المدرج ب (الخوارزمي)',
    building: 'Pôle Amphithéâtres',
    buildingEn: 'Lecture Halls Wing',
    buildingAr: 'قطب المدرجات',
    category: 'amphi',
    capacity: 180,
    imageUrl: FsoAssets.modernAmphi,
    mapX: 30,
    mapY: 36,
  ),
  FsoRoom(
    id: 'amphi_haytham',
    name: 'Amphi Ibn Al Haytham',
    nameEn: 'Ibn Al Haytham Lecture Hall',
    nameAr: 'مدرج ابن الهيثم',
    building: 'Bloc Central FSO',
    buildingEn: 'Central Building FSO',
    buildingAr: 'الجناح المركزي',
    category: 'amphi',
    capacity: 160,
    imageUrl: FsoAssets.modernAmphi,
    mapX: 48,
    mapY: 42,
  ),
  FsoRoom(
    id: 'salle_b12',
    name: 'Salle B12',
    nameEn: 'Room B12',
    nameAr: 'القاعة B12',
    building: 'Bloc B · 1er étage',
    buildingEn: 'Block B · 1st Floor',
    buildingAr: 'الجناح ب · الطابق 1',
    category: 'td',
    capacity: 45,
    imageUrl: FsoAssets.tdRoom,
    mapX: 60,
    mapY: 28,
  ),
  FsoRoom(
    id: 'salle_c04',
    name: 'Salle C04',
    nameEn: 'Room C04',
    nameAr: 'القاعة C04',
    building: 'Bloc C · RDC',
    buildingEn: 'Block C · Ground Floor',
    buildingAr: 'الجناح ج · الطابق الأرضي',
    category: 'td',
    capacity: 42,
    imageUrl: FsoAssets.tdRoom,
    mapX: 65,
    mapY: 56,
  ),
  FsoRoom(
    id: 'salle_c11',
    name: 'Salle C11',
    nameEn: 'Room C11',
    nameAr: 'القاعة C11',
    building: 'Bloc C · 1er étage',
    buildingEn: 'Block C · 1st Floor',
    buildingAr: 'الجناح ج · الطابق 1',
    category: 'td',
    capacity: 40,
    imageUrl: FsoAssets.tdRoom,
    mapX: 68,
    mapY: 60,
  ),
  FsoRoom(
    id: 'labo_info1',
    name: 'Labo Info 1 (Linux)',
    nameEn: 'CS Lab 1 (Linux)',
    nameAr: 'مختبر المعلوميات 1',
    building: 'Centre de Calcul FSO',
    buildingEn: 'Computing Center FSO',
    buildingAr: 'مركز الحسابات',
    category: 'labo',
    capacity: 28,
    imageUrl: FsoAssets.scienceLab,
    mapX: 78,
    mapY: 34,
  ),
  FsoRoom(
    id: 'labo_info2',
    name: 'Labo Info 2 (Réseaux)',
    nameEn: 'CS Lab 2 (Networks)',
    nameAr: 'مختبر الشبكات 2',
    building: 'Centre de Calcul FSO',
    buildingEn: 'Computing Center FSO',
    buildingAr: 'مركز الحسابات',
    category: 'labo',
    capacity: 28,
    imageUrl: FsoAssets.scienceLab,
    mapX: 82,
    mapY: 38,
  ),
  FsoRoom(
    id: 'labo_phys',
    name: 'Labo TP Sciences P3',
    nameEn: 'Science Lab P3',
    nameAr: 'مختبر الأشغال التطبيقية P3',
    building: 'Bloc Laboratoires',
    buildingEn: 'Laboratories Wing',
    buildingAr: 'جناح المختبرات',
    category: 'labo',
    capacity: 24,
    imageUrl: FsoAssets.scienceLab,
    mapX: 42,
    mapY: 68,
  ),
];

const List<FsoSession> kInitialFsoSessions = [
  FsoSession(
    id: 'fso_1',
    filiere: 'SMI',
    semestre: 'S5',
    groupe: 'G1',
    moduleCode: 'SMI-M29',
    moduleFr: 'Bases de Données Relationnelles',
    moduleEn: 'Relational Databases',
    moduleAr: 'قواعد البيانات العلائقية',
    type: FsoSessionType.cours,
    teacher: 'Pr. M. El Amrani',
    roomId: 'amphi_b',
    dayIndex: 0,
    startHour: 8.5,
    endHour: 10.5,
    status: FsoSessionStatus.active,
    reminderEnabled: true,
    updatedAt: '03/12/2026 · 08:00',
  ),
  FsoSession(
    id: 'fso_2',
    filiere: 'SMI',
    semestre: 'S5',
    groupe: 'G1',
    moduleCode: 'SMI-M30',
    moduleFr: 'Compilation & Théorie des Langages',
    moduleEn: 'Compilers & Language Theory',
    moduleAr: 'الترجمة ونظرية اللغات',
    type: FsoSessionType.td,
    teacher: 'Pr. S. Benali',
    roomId: 'salle_b12',
    dayIndex: 0,
    startHour: 10.75,
    endHour: 12.75,
    status: FsoSessionStatus.roomChanged,
    previousRoomId: 'salle_c04',
    reminderEnabled: true,
    updatedAt: '03/12/2026 · 09:15',
  ),
  FsoSession(
    id: 'fso_3',
    filiere: 'SMI',
    semestre: 'S5',
    groupe: 'G1',
    moduleCode: 'SMI-M31',
    moduleFr: 'Réseaux Informatiques & Protocoles',
    moduleEn: 'Computer Networks & Protocols',
    moduleAr: 'الشبكات المعلوماتية والبروتوكولات',
    type: FsoSessionType.tp,
    teacher: 'Pr. K. Rahmani',
    roomId: 'labo_info2',
    dayIndex: 0,
    startHour: 14.5,
    endHour: 16.5,
    status: FsoSessionStatus.active,
    reminderEnabled: true,
    updatedAt: '03/12/2026 · 08:00',
  ),
  FsoSession(
    id: 'fso_4',
    filiere: 'SMI',
    semestre: 'S5',
    groupe: 'G1',
    moduleCode: 'SMI-M32',
    moduleFr: 'Génie Logiciel & Conception UML',
    moduleEn: 'Software Engineering & UML Design',
    moduleAr: 'هندسة البرمجيات وتصميم UML',
    type: FsoSessionType.cours,
    teacher: 'Pr. N. Tazi',
    roomId: 'amphi_haytham',
    dayIndex: 1,
    startHour: 9,
    endHour: 11,
    status: FsoSessionStatus.active,
    reminderEnabled: true,
    updatedAt: '03/12/2026 · 08:00',
  ),
  FsoSession(
    id: 'fso_5',
    filiere: 'SMI',
    semestre: 'S5',
    groupe: 'G1',
    moduleCode: 'SMI-M29',
    moduleFr: 'Bases de Données Relationnelles',
    moduleEn: 'Relational Databases',
    moduleAr: 'قواعد البيانات العلائقية',
    type: FsoSessionType.tp,
    teacher: 'Pr. M. El Amrani',
    roomId: 'labo_info1',
    dayIndex: 1,
    startHour: 14.5,
    endHour: 16.5,
    status: FsoSessionStatus.active,
    reminderEnabled: false,
    updatedAt: '03/12/2026 · 08:00',
  ),
  FsoSession(
    id: 'fso_6',
    filiere: 'SMI',
    semestre: 'S5',
    groupe: 'G1',
    moduleCode: 'SMI-M33',
    moduleFr: 'Recherche Opérationnelle & Optimisation',
    moduleEn: 'Operations Research & Optimization',
    moduleAr: 'بحوث العمليات والأمثلية',
    type: FsoSessionType.cours,
    teacher: 'Pr. A. Chraibi',
    roomId: 'amphi_b',
    dayIndex: 2,
    startHour: 8.5,
    endHour: 10.5,
    status: FsoSessionStatus.cancelled,
    reminderEnabled: true,
    updatedAt: '03/12/2026 · 10:30',
  ),
  FsoSession(
    id: 'fso_7',
    filiere: 'SMI',
    semestre: 'S5',
    groupe: 'G1',
    moduleCode: 'SMI-M34',
    moduleFr: 'Programmation Orientée Objet Java',
    moduleEn: 'Object-Oriented Programming in Java',
    moduleAr: 'البرمجة كائنية التوجه جافا',
    type: FsoSessionType.td,
    teacher: 'Pr. H. Berrada',
    roomId: 'salle_c04',
    dayIndex: 2,
    startHour: 14.5,
    endHour: 16.5,
    status: FsoSessionStatus.active,
    reminderEnabled: true,
    updatedAt: '03/12/2026 · 08:00',
  ),
  FsoSession(
    id: 'fso_8',
    filiere: 'SMI',
    semestre: 'S5',
    groupe: 'G1',
    moduleCode: 'SMI-M31',
    moduleFr: 'Réseaux Informatiques & Protocoles',
    moduleEn: 'Computer Networks & Protocols',
    moduleAr: 'الشبكات المعلوماتية والبروتوكولات',
    type: FsoSessionType.cours,
    teacher: 'Pr. K. Rahmani',
    roomId: 'amphi_a',
    dayIndex: 3,
    startHour: 10.5,
    endHour: 12.5,
    status: FsoSessionStatus.active,
    reminderEnabled: true,
    updatedAt: '03/12/2026 · 08:00',
  ),
  FsoSession(
    id: 'fso_9',
    filiere: 'SMI',
    semestre: 'S5',
    groupe: 'G1',
    moduleCode: 'SMI-M32',
    moduleFr: 'Génie Logiciel & Conception UML',
    moduleEn: 'Software Engineering & UML Design',
    moduleAr: 'هندسة البرمجيات وتصميم UML',
    type: FsoSessionType.td,
    teacher: 'Pr. N. Tazi',
    roomId: 'salle_c11',
    dayIndex: 4,
    startHour: 8.5,
    endHour: 10.5,
    status: FsoSessionStatus.active,
    reminderEnabled: true,
    updatedAt: '03/12/2026 · 08:00',
  ),
  FsoSession(
    id: 'fso_10',
    filiere: 'SMI',
    semestre: 'S5',
    groupe: 'G1',
    moduleCode: 'SMI-M34',
    moduleFr: 'Programmation Orientée Objet Java',
    moduleEn: 'Object-Oriented Programming in Java',
    moduleAr: 'البرمجة كائنية التوجه جافا',
    type: FsoSessionType.tp,
    teacher: 'Pr. H. Berrada',
    roomId: 'labo_info1',
    dayIndex: 4,
    startHour: 15,
    endHour: 17,
    status: FsoSessionStatus.active,
    reminderEnabled: true,
    updatedAt: '03/12/2026 · 08:00',
  ),
  FsoSession(
    id: 'fso_11',
    filiere: 'SMI',
    semestre: 'S5',
    groupe: 'G1',
    moduleCode: 'SMI-M33',
    moduleFr: 'Recherche Opérationnelle & Optimisation',
    moduleEn: 'Operations Research & Optimization',
    moduleAr: 'بحوث العمليات والأمثلية',
    type: FsoSessionType.td,
    teacher: 'Pr. A. Chraibi',
    roomId: 'salle_b12',
    dayIndex: 5,
    startHour: 9,
    endHour: 11,
    status: FsoSessionStatus.active,
    reminderEnabled: false,
    updatedAt: '03/12/2026 · 08:00',
  ),
];

const List<FsoAlert> kInitialFsoAlerts = [
  FsoAlert(
    id: 'al_1',
    kind: 'room_changed',
    sessionId: 'fso_2',
    titleFr: 'Changement de salle : Compilation & Théorie des Langages',
    titleEn: 'Room changed: Compilers & Language Theory',
    titleAr: 'تغيير القاعة: الترجمة ونظرية اللغات',
    detailFr: 'Séance TD déplacée de Salle C04 vers Salle B12 (Bloc B · 1er étage).',
    detailEn: 'TD session moved from Room C04 to Room B12 (Block B · 1st Floor).',
    detailAr: 'تم نقل حصة الأشغال الموجهة من القاعة C04 إلى القاعة B12 (الجناح ب).',
    timestamp: '03/12 · 09:15',
    read: false,
  ),
  FsoAlert(
    id: 'al_2',
    kind: 'cancelled',
    sessionId: 'fso_6',
    titleFr: 'Séance annulée : Recherche Opérationnelle',
    titleEn: 'Session cancelled: Operations Research',
    titleAr: 'إلغاء الحصة: بحوث العمليات والأمثلية',
    detailFr: 'Le cours magistral de mercredi 08:30 (Amphi B) est annulé cette semaine.',
    detailEn: 'Wednesday 08:30 lecture (Lecture Hall B) is cancelled this week.',
    detailAr: 'تم إلغاء المحاضرة ليوم الأربعاء على الساعة 08:30 بالمدرج ب.',
    timestamp: '03/12 · 10:30',
    read: false,
  ),
];

class _ModuleSpec {
  final String code;
  final String fr;
  final String en;
  final String ar;
  final String teacher;
  final String amphi;
  final String tdRoom;
  final String tpRoom;

  const _ModuleSpec(
    this.code,
    this.fr,
    this.en,
    this.ar,
    this.teacher,
    this.amphi,
    this.tdRoom,
    this.tpRoom,
  );
}

const Map<String, Map<String, List<_ModuleSpec>>> kFsoCurriculum = {
  'SMI': {
    'lower': [
      _ModuleSpec('SMI-M01', 'Analyse Mathématique I', 'Mathematical Analysis I', 'التحليل الرياضي 1', 'Pr. M. Benkaddour', 'amphi_a', 'salle_b12', 'labo_info1'),
      _ModuleSpec('SMI-M02', 'Algèbre Linéaire & Structures', 'Linear Algebra & Algebraic Structures', 'الجبر الخطي والبنيات الجبرية', 'Pr. F. Ziane', 'amphi_b', 'salle_c04', 'labo_info1'),
      _ModuleSpec('SMI-M03', 'Algorithmique & Programmation C', 'Algorithms & C Programming', 'الخوارزميات والبرمجة بلغة C', 'Pr. S. Benali', 'amphi_haytham', 'salle_c11', 'labo_info1'),
      _ModuleSpec('SMI-M04', 'Architecture des Ordinateurs', 'Computer Architecture', 'بنية الحواسيب', 'Pr. K. Rahmani', 'amphi_a', 'salle_b12', 'labo_info2'),
    ],
    'mid': [
      _ModuleSpec('SMI-M15', 'Structures de Données en C', 'Data Structures in C', 'بنيات المعطيات بلغة C', 'Pr. H. Berrada', 'amphi_b', 'salle_b12', 'labo_info1'),
      _ModuleSpec('SMI-M16', 'Systèmes d’Exploitation Linux', 'Linux Operating Systems', 'أنظمة التشغيل لينكس', 'Pr. K. Rahmani', 'amphi_haytham', 'salle_c04', 'labo_info2'),
      _ModuleSpec('SMI-M17', 'Probabilités & Statistiques', 'Probability & Statistics', 'الاحتمالات والإحصاء', 'Pr. A. Chraibi', 'amphi_a', 'salle_c11', 'labo_info1'),
      _ModuleSpec('SMI-M18', 'Développement Web & PHP', 'Web Development & PHP', 'تطوير الويب وقواعد PHP', 'Pr. N. Tazi', 'amphi_b', 'salle_b12', 'labo_info2'),
    ],
    'upper': [
      _ModuleSpec('SMI-M29', 'Bases de Données Relationnelles', 'Relational Databases', 'قواعد البيانات العلائقية', 'Pr. M. El Amrani', 'amphi_b', 'salle_b12', 'labo_info1'),
      _ModuleSpec('SMI-M30', 'Compilation & Théorie des Langages', 'Compilers & Language Theory', 'الترجمة ونظرية اللغات', 'Pr. S. Benali', 'amphi_a', 'salle_c04', 'labo_info1'),
      _ModuleSpec('SMI-M31', 'Réseaux Informatiques & Protocoles', 'Computer Networks & Protocols', 'الشبكات المعلوماتية والبروتوكولات', 'Pr. K. Rahmani', 'amphi_a', 'salle_c11', 'labo_info2'),
      _ModuleSpec('SMI-M32', 'Génie Logiciel & Conception UML', 'Software Engineering & UML Design', 'هندسة البرمجيات وتصميم UML', 'Pr. N. Tazi', 'amphi_haytham', 'salle_b12', 'labo_info1'),
    ],
  },
  'SMA': {
    'lower': [
      _ModuleSpec('SMA-M01', 'Analyse Réelle & Suites Numériques', 'Real Analysis & Numerical Sequences', 'التحليل الحقيقي والمتتاليات العددية', 'Pr. F. Ziane', 'amphi_a', 'salle_b12', 'labo_info1'),
      _ModuleSpec('SMA-M02', 'Algèbre Générale & Polynômes', 'General Algebra & Polynomials', 'الجبر العام والحدوديات', 'Pr. Y. Bennis', 'amphi_b', 'salle_c04', 'labo_info1'),
      _ModuleSpec('SMA-M03', 'Mécanique Rationnelle', 'Rational Mechanics', 'الميكانيك العقلاني', 'Pr. R. Kadiri', 'amphi_haytham', 'salle_c11', 'labo_phys'),
      _ModuleSpec('SMA-M04', 'Informatique Scientifique Python', 'Scientific Computing with Python', 'المعلوميات العلمية بايثون', 'Pr. S. Benali', 'amphi_b', 'salle_b12', 'labo_info1'),
    ],
    'mid': [
      _ModuleSpec('SMA-M15', 'Analyse Numérique & Algèbre Linéaire', 'Numerical Analysis & Linear Algebra', 'التحليل العددي والجبر الخطي', 'Pr. F. Ziane', 'amphi_a', 'salle_b12', 'labo_info1'),
      _ModuleSpec('SMA-M16', 'Calcul Différentiel & Intégral', 'Differential & Integral Calculus', 'الحساب التفاضلي والتكاملي', 'Pr. Y. Bennis', 'amphi_b', 'salle_c04', 'labo_info1'),
      _ModuleSpec('SMA-M17', 'Topologie Générale', 'General Topology', 'الطوبولوجيا العامة', 'Pr. A. Mokhtari', 'amphi_haytham', 'salle_c11', 'labo_info2'),
      _ModuleSpec('SMA-M18', 'Équations Différentielles', 'Differential Equations', 'المعادلات التفاضلية', 'Pr. A. Chraibi', 'amphi_a', 'salle_b12', 'labo_info1'),
    ],
    'upper': [
      _ModuleSpec('SMA-M27', 'Topologie & Espaces Normés', 'Topology & Normed Spaces', 'الطوبولوجيا والفضاءات المنظمة', 'Pr. A. Mokhtari', 'amphi_a', 'salle_c04', 'labo_info1'),
      _ModuleSpec('SMA-M28', 'Intégration & Théorie de la Mesure', 'Integration & Measure Theory', 'التكامل ونظرية القياس', 'Pr. F. Ziane', 'amphi_b', 'salle_b12', 'labo_info1'),
      _ModuleSpec('SMA-M29', 'Calcul Scientifique & Éléments Finis', 'Scientific Computing & Finite Elements', 'الحساب العلمي والعناصر المنتهية', 'Pr. Y. Bennis', 'amphi_haytham', 'salle_c11', 'labo_info2'),
      _ModuleSpec('SMA-M30', 'Statistique Inférentielle', 'Inferential Statistics', 'الإحصاء الاستدلالي', 'Pr. A. Chraibi', 'amphi_a', 'salle_b12', 'labo_info1'),
    ],
  },
  'SMP': {
    'lower': [
      _ModuleSpec('SMP-M01', 'Mécanique du Point & Optique', 'Particle Mechanics & Optics', 'ميكانيك النقطة والبصريات', 'Pr. R. Kadiri', 'amphi_haytham', 'salle_b12', 'labo_phys'),
      _ModuleSpec('SMP-M02', 'Thermodynamique I', 'Thermodynamics I', 'الديناميكا الحرارية 1', 'Pr. O. El Ouardi', 'amphi_a', 'salle_c04', 'labo_phys'),
      _ModuleSpec('SMP-M03', 'Électrostatique & Magnétostatique', 'Electrostatics & Magnetostatics', 'الكهروستاتيك والمغنطوستاتيك', 'Pr. H. Zerhouni', 'amphi_b', 'salle_c11', 'labo_phys'),
      _ModuleSpec('SMP-M04', 'Mathématiques pour la Physique', 'Mathematics for Physics', 'الرياضيات للفيزياء', 'Pr. F. Ziane', 'amphi_a', 'salle_b12', 'labo_info1'),
    ],
    'mid': [
      _ModuleSpec('SMP-M15', 'Électromagnétisme dans le Vide', 'Electromagnetism in Vacuum', 'الكهرومغناطيسية في الفراغ', 'Pr. H. Zerhouni', 'amphi_haytham', 'salle_c04', 'labo_phys'),
      _ModuleSpec('SMP-M16', 'Électronique Analogique', 'Analog Electronics', 'الإلكترونيك التناظري', 'Pr. R. Kadiri', 'amphi_b', 'salle_c11', 'labo_phys'),
      _ModuleSpec('SMP-M17', 'Optique Physique & Ondes', 'Physical Optics & Waves', 'البصريات الفيزيائية والموجات', 'Pr. O. El Ouardi', 'amphi_a', 'salle_b12', 'labo_phys'),
      _ModuleSpec('SMP-M18', 'Mécanique du Solide', 'Rigid Body Mechanics', 'ميكانيك الجسم الصلب', 'Pr. A. Tlemçani', 'amphi_haytham', 'salle_c04', 'labo_phys'),
    ],
    'upper': [
      _ModuleSpec('SMP-M28', 'Mécanique Quantique', 'Quantum Mechanics', 'الميكانيك الكمي', 'Pr. O. El Ouardi', 'amphi_a', 'salle_b12', 'labo_phys'),
      _ModuleSpec('SMP-M29', 'Physique Statistique', 'Statistical Physics', 'الفيزياء الإحصائية', 'Pr. R. Kadiri', 'amphi_b', 'salle_c04', 'labo_phys'),
      _ModuleSpec('SMP-M30', 'Physique Nucléaire & Subatomique', 'Nuclear & Subatomic Physics', 'الفيزياء النووية ودون الذرية', 'Pr. H. Zerhouni', 'amphi_haytham', 'salle_c11', 'labo_phys'),
      _ModuleSpec('SMP-M31', 'Traitement du Signal', 'Signal Processing', 'معالجة الإشارة', 'Pr. A. Tlemçani', 'amphi_b', 'salle_b12', 'labo_info2'),
    ],
  },
  'SMC': {
    'lower': [
      _ModuleSpec('SMC-M01', 'Atomistique & Liaison Chimique', 'Atomic Structure & Chemical Bonding', 'الذرية والرابطة الكيميائية', 'Pr. M. Haddouchi', 'amphi_a', 'salle_b12', 'labo_phys'),
      _ModuleSpec('SMC-M02', 'Thermochimie & Équilibres', 'Thermochemistry & Equilibria', 'الديناميكا الكيميائية والتوازنات', 'Pr. N. El Azzouzi', 'amphi_b', 'salle_c04', 'labo_phys'),
      _ModuleSpec('SMC-M03', 'Chimie des Solutions Aqueuses', 'Aqueous Solution Chemistry', 'كيمياء المحاليل المائية', 'Pr. S. Hammouti', 'amphi_haytham', 'salle_c11', 'labo_phys'),
      _ModuleSpec('SMC-M04', 'Chimie Organique Générale', 'General Organic Chemistry', 'الكيمياء العضوية العامة', 'Pr. K. Bougrin', 'amphi_a', 'salle_b12', 'labo_phys'),
    ],
    'mid': [
      _ModuleSpec('SMC-M15', 'Chimie Organique Fonctionnelle', 'Functional Organic Chemistry', 'الكيمياء العضوية الوظيفية', 'Pr. K. Bougrin', 'amphi_b', 'salle_c04', 'labo_phys'),
      _ModuleSpec('SMC-M16', 'Cristallochimie & Solides', 'Crystal Chemistry & Solids', 'كيمياء البلورات والأجسام الصلبة', 'Pr. M. Haddouchi', 'amphi_a', 'salle_b12', 'labo_phys'),
      _ModuleSpec('SMC-M17', 'Électrochimie & Cinétique', 'Electrochemistry & Kinetics', 'الكيمياء الكهربائية والحركية', 'Pr. S. Hammouti', 'amphi_haytham', 'salle_c11', 'labo_phys'),
      _ModuleSpec('SMC-M18', 'Méthodes Spectroscopiques', 'Spectroscopic Methods', 'الطرق الطيفية للتحليل', 'Pr. N. El Azzouzi', 'amphi_b', 'salle_c04', 'labo_phys'),
    ],
    'upper': [
      _ModuleSpec('SMC-M28', 'Chimie Quantique & Symétrie', 'Quantum Chemistry & Symmetry', 'الكيمياء الكمية والتماثل', 'Pr. M. Haddouchi', 'amphi_a', 'salle_b12', 'labo_phys'),
      _ModuleSpec('SMC-M29', 'Synthèse Organique Avancée', 'Advanced Organic Synthesis', 'الاصطناع العضوي المتقدم', 'Pr. K. Bougrin', 'amphi_b', 'salle_c04', 'labo_phys'),
      _ModuleSpec('SMC-M30', 'Chimie des Matériaux & Polymères', 'Materials & Polymer Chemistry', 'كيمياء المواد والبوليمرات', 'Pr. S. Hammouti', 'amphi_haytham', 'salle_c11', 'labo_phys'),
      _ModuleSpec('SMC-M31', 'Analyse Instrumentale & Chromatographie', 'Instrumental Analysis & Chromatography', 'التحليل الآلي والكروماتوغرافيا', 'Pr. N. El Azzouzi', 'amphi_a', 'salle_b12', 'labo_phys'),
    ],
  },
  'SVI': {
    'lower': [
      _ModuleSpec('SVI-M01', 'Biologie Cellulaire & Histologie', 'Cell Biology & Histology', 'بيولوجيا الخلية وعلم الأنسجة', 'Pr. L. Mansouri', 'amphi_a', 'salle_b12', 'labo_phys'),
      _ModuleSpec('SVI-M02', 'Biologie Végétale & Botanique', 'Plant Biology & Botany', 'البيولوجيا النباتية وعلم النبات', 'Pr. Z. El Yazidi', 'amphi_b', 'salle_c04', 'labo_phys'),
      _ModuleSpec('SVI-M03', 'Biologie Animale & Zoologie', 'Animal Biology & Zoology', 'البيولوجيا الحيوانية وعلم الحيوان', 'Pr. B. Melhaoui', 'amphi_haytham', 'salle_c11', 'labo_phys'),
      _ModuleSpec('SVI-M04', 'Biochimie Structurale', 'Structural Biochemistry', 'الكيمياء الحيوية البنيوية', 'Pr. N. Saidi', 'amphi_a', 'salle_b12', 'labo_phys'),
    ],
    'mid': [
      _ModuleSpec('SVI-M15', 'Biochimie Métabolique & Enzymologie', 'Metabolic Biochemistry & Enzymology', 'الكيمياء الحيوية الأيضية والإنزيمات', 'Pr. N. Saidi', 'amphi_b', 'salle_c04', 'labo_phys'),
      _ModuleSpec('SVI-M16', 'Génétique Fondamentale', 'Fundamental Genetics', 'علم الوراثة الأساسي', 'Pr. L. Mansouri', 'amphi_a', 'salle_b12', 'labo_phys'),
      _ModuleSpec('SVI-M17', 'Microbiologie Générale', 'General Microbiology', 'علم الأحياء الدقيقة العام', 'Pr. I. El Idrissi', 'amphi_haytham', 'salle_c11', 'labo_phys'),
      _ModuleSpec('SVI-M18', 'Écologie Générale & Biostatistiques', 'General Ecology & Biostatistics', 'علم البيئة والإحصاء الحيوي', 'Pr. B. Melhaoui', 'amphi_b', 'salle_c04', 'labo_info1'),
    ],
    'upper': [
      _ModuleSpec('SVI-M28', 'Biologie Moléculaire & Génie Génétique', 'Molecular Biology & Genetic Engineering', 'البيولوجيا الجزيئية والهندسة الوراثية', 'Pr. L. Mansouri', 'amphi_a', 'salle_b12', 'labo_phys'),
      _ModuleSpec('SVI-M29', 'Physiologie Animale & Immunologie', 'Animal Physiology & Immunology', 'فيزيولوجيا الحيوان وعلم المناعة', 'Pr. N. Saidi', 'amphi_b', 'salle_c04', 'labo_phys'),
      _ModuleSpec('SVI-M30', 'Physiologie Végétale & Écophysiologie', 'Plant Physiology & Ecophysiology', 'فيزيولوجيا النبات والبيئة', 'Pr. Z. El Yazidi', 'amphi_haytham', 'salle_c11', 'labo_phys'),
      _ModuleSpec('SVI-M31', 'Microbiologie Appliquée & Biotechnologie', 'Applied Microbiology & Biotechnology', 'الميكروبيولوجيا التطبيقية والتكنولوجيا الحيوية', 'Pr. I. El Idrissi', 'amphi_a', 'salle_b12', 'labo_phys'),
    ],
  },
  'STU': {
    'lower': [
      _ModuleSpec('STU-M01', 'Géodynamique Interne & Tectonique', 'Internal Geodynamics & Tectonics', 'الدينامية الجيولوجية الباطنية', 'Pr. A. Elidrissi', 'amphi_a', 'salle_b12', 'labo_phys'),
      _ModuleSpec('STU-M02', 'Géodynamique Externe & Sédimentologie', 'External Geodynamics & Sedimentology', 'الدينامية الجيولوجية الخارجية والرسوبيات', 'Pr. M. Oujidi', 'amphi_b', 'salle_c04', 'labo_phys'),
      _ModuleSpec('STU-M03', 'Minéralogie & Cristallographie', 'Mineralogy & Crystallography', 'علم المعادن والبلورات', 'Pr. H. Azdimousa', 'amphi_haytham', 'salle_c11', 'labo_phys'),
      _ModuleSpec('STU-M04', 'Cartographie Géologique', 'Geological Mapping', 'رسم الخرائط الجيولوجية', 'Pr. M. Oujidi', 'amphi_b', 'salle_b12', 'labo_info1'),
    ],
    'mid': [
      _ModuleSpec('STU-M15', 'Stratigraphie & Paléontologie', 'Stratigraphy & Paleontology', 'علم الطبقات والمستحاثات', 'Pr. H. Azdimousa', 'amphi_a', 'salle_c04', 'labo_phys'),
      _ModuleSpec('STU-M16', 'Pétrologie Magmatique & Métamorphique', 'Igneous & Metamorphic Petrology', 'علم الصخور الصهارية والمتحولة', 'Pr. A. Elidrissi', 'amphi_b', 'salle_b12', 'labo_phys'),
      _ModuleSpec('STU-M17', 'Géophysique Appliquée', 'Applied Geophysics', 'الجيوفيزياء التطبيقية', 'Pr. M. Oujidi', 'amphi_haytham', 'salle_c11', 'labo_info2'),
      _ModuleSpec('STU-M18', 'Hydrogéologie & Ressources en Eau', 'Hydrogeology & Water Resources', 'الهيدروجيولوجيا والموارد المائية', 'Pr. A. Elidrissi', 'amphi_a', 'salle_c04', 'labo_phys'),
    ],
    'upper': [
      _ModuleSpec('STU-M28', 'Systèmes d’Information Géographique (SIG)', 'Geographic Information Systems (GIS)', 'نظم المعلومات الجغرافية', 'Pr. M. Oujidi', 'amphi_a', 'salle_b12', 'labo_info1'),
      _ModuleSpec('STU-M29', 'Métallogénie & Gîtes Minéraux du Maroc', 'Metallogeny & Mineral Deposits of Morocco', 'المعادن والمناجم بالمغرب', 'Pr. H. Azdimousa', 'amphi_b', 'salle_c04', 'labo_phys'),
      _ModuleSpec('STU-M30', 'Géotechnique & Géologie de l’Ingénieur', 'Geotechnics & Engineering Geology', 'الجيوتقنية وجيولوجيا الهندسة', 'Pr. A. Elidrissi', 'amphi_haytham', 'salle_c11', 'labo_phys'),
      _ModuleSpec('STU-M31', 'Télédétection Spatiale', 'Satellite Remote Sensing', 'الاستشعار عن بعد الفضائي', 'Pr. M. Oujidi', 'amphi_a', 'salle_b12', 'labo_info2'),
    ],
  },
};

List<FsoSession> buildFallbackSessionsForSelection(
  String filiere,
  String semestre,
  String groupe,
) {
  final filCurriculum = kFsoCurriculum[filiere];
  if (filCurriculum == null) return [];

  final tier = (semestre == 'S1' || semestre == 'S2')
      ? 'lower'
      : (semestre == 'S3' || semestre == 'S4')
          ? 'mid'
          : 'upper';
  final modules = filCurriculum[tier];
  if (modules == null || modules.isEmpty) return [];

  final grpMatch = RegExp(r'\d+').firstMatch(groupe);
  final grpNum = grpMatch != null ? int.parse(grpMatch.group(0)!) : 1;
  final grpOffset = math.max(0, (grpNum - 1) % 3);

  final semMatch = RegExp(r'\d+').firstMatch(semestre);
  final semShift = semMatch != null && int.parse(semMatch.group(0)!) % 2 == 0 ? 0.25 : 0.0;

  final blueprint = [
    (0, FsoSessionType.cours, 0, 8.5 + semShift),
    (1, FsoSessionType.cours, 0, 10.75),
    (0, FsoSessionType.td, (1 + grpOffset) % 6, 14.5),
    (2, FsoSessionType.cours, 1, 8.5),
    (2, FsoSessionType.tp, (2 + grpOffset) % 6, 14.5),
    (3, FsoSessionType.cours, 3, 10.5),
    (1, FsoSessionType.td, (3 + grpOffset) % 6, 15.0),
    (3, FsoSessionType.tp, (4 + grpOffset) % 6, 8.5 + semShift),
    (2, FsoSessionType.td, 5, 9.0),
  ];

  return List.generate(blueprint.length, (idx) {
    final slot = blueprint[idx];
    final mod = modules[slot.$1 % modules.length];
    final roomId = slot.$2 == FsoSessionType.cours
        ? mod.amphi
        : slot.$2 == FsoSessionType.td
            ? mod.tdRoom
            : mod.tpRoom;
    return FsoSession(
      id: 'fso_${filiere}_${semestre}_${groupe}_${idx + 1}',
      filiere: filiere,
      semestre: semestre,
      groupe: groupe,
      moduleCode: mod.code,
      moduleFr: mod.fr,
      moduleEn: mod.en,
      moduleAr: mod.ar,
      type: slot.$2,
      teacher: mod.teacher,
      roomId: roomId,
      dayIndex: slot.$3,
      startHour: slot.$4,
      endHour: slot.$4 + 2.0,
      status: FsoSessionStatus.active,
      reminderEnabled: idx % 4 != 3,
      updatedAt: '03/12/2026 · 08:00',
    );
  });
}

// ============================================================================
// 6. PERSISTED APPLICATION STATE & FULL-POWER ADMIN CONTROLLER
// ============================================================================

class FsoToast {
  final String text;
  final String tone; // 'info' | 'success' | 'error'
  const FsoToast(this.text, this.tone);
}

class FsoActionResult {
  final bool ok;
  final String? error;
  final int added;
  final int skipped;
  const FsoActionResult({this.ok = true, this.error, this.added = 0, this.skipped = 0});
}

class FsoStore extends ChangeNotifier {
  static const String _storageKey = 'fso_oujda_app_v3';
  static const String _feedbackKey = 'fso_app_feedback_v1';
  static const String defaultAdminCode = 'FSO2026';

  StudentPrefs prefs = const StudentPrefs(
    hasCompletedSetup: false,
    rememberProfile: false,
    filiere: 'SMI',
    semestre: 'S5',
    groupe: 'G1',
    reminderMinutes: 15,
    theme: ThemePreference.auto,
    language: AppLanguage.fr,
  );

  String lastSyncAt = _nowStamp();
  List<FiliereInfo> filieres = List.of(kFsoFilieres);
  List<String> semestres = List.of(kFsoSemestres);
  List<String> groupes = List.of(kFsoGroupes);
  List<FsoRoom> rooms = List.of(kFsoRooms);
  List<FsoSession> serverSessions = List.of(kInitialFsoSessions);
  List<FsoSession> localSessions = List.of(kInitialFsoSessions);
  List<FsoAlert> alerts = List.of(kInitialFsoAlerts);
  List<AdminAuditEntry> auditLogs = [
    const AdminAuditEntry(
      id: 'log_init_1',
      actionFr: 'Changement de salle validé (C04 → B12)',
      actionEn: 'Room change confirmed (C04 → B12)',
      actionAr: 'تأكيد تغيير القاعة (C04 ← B12)',
      target: 'SMI-M30 · G1',
      timestamp: '03/12 · 09:15',
    ),
    const AdminAuditEntry(
      id: 'log_init_2',
      actionFr: 'Séance annulée',
      actionEn: 'Session cancelled',
      actionAr: 'إلغاء حصة',
      target: 'SMI-M33 · Amphi B',
      timestamp: '03/12 · 10:30',
    ),
  ];

  bool adminUnlocked = false;
  String adminAccessCode = defaultAdminCode;
  bool isSyncing = false;
  bool offlineMode = false;
  FsoToast? toast;
  Timer? _toastTimer;
  bool _loaded = false;
  bool get isLoaded => _loaded;

  FsoStore() {
    _load();
  }

  static String _nowStamp() {
    final d = DateTime.now();
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')} · '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _load() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        if (map['prefs'] is Map<String, dynamic>) {
          prefs = StudentPrefs.fromJson(map['prefs'] as Map<String, dynamic>);
        }
        if (map['lastSyncAt'] != null) {
          lastSyncAt = map['lastSyncAt'].toString();
        }
        if (map['filieres'] is List && (map['filieres'] as List).isNotEmpty) {
          filieres = (map['filieres'] as List)
              .map((e) => FiliereInfo.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
        }
        if (map['semestres'] is List && (map['semestres'] as List).isNotEmpty) {
          semestres = (map['semestres'] as List).map((e) => e.toString()).toList();
        }
        if (map['groupes'] is List && (map['groupes'] as List).isNotEmpty) {
          groupes = (map['groupes'] as List).map((e) => e.toString()).toList();
        }
        if (map['rooms'] is List && (map['rooms'] as List).isNotEmpty) {
          rooms = (map['rooms'] as List)
              .map((e) => FsoRoom.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
        }
        if (map['serverSessions'] is List) {
          serverSessions = (map['serverSessions'] as List)
              .map((e) => FsoSession.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
        }
        if (map['localSessions'] is List) {
          localSessions = (map['localSessions'] as List)
              .map((e) => FsoSession.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
        }
        if (map['alerts'] is List) {
          alerts = (map['alerts'] as List)
              .map((e) => FsoAlert.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
        }
        if (map['auditLogs'] is List) {
          auditLogs = (map['auditLogs'] as List)
              .map((e) => AdminAuditEntry.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
        }
        adminUnlocked = map['adminUnlocked'] == true;
        if (map['adminAccessCode'] != null && map['adminAccessCode'].toString().isNotEmpty) {
          adminAccessCode = map['adminAccessCode'].toString();
        }
      }
    } catch (_) {
      // ignore corrupted cache
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final payload = jsonEncode({
        'prefs': prefs.toJson(),
        'lastSyncAt': lastSyncAt,
        'filieres': filieres.map((e) => e.toJson()).toList(),
        'semestres': semestres,
        'groupes': groupes,
        'rooms': rooms.map((e) => e.toJson()).toList(),
        'serverSessions': serverSessions.map((e) => e.toJson()).toList(),
        'localSessions': localSessions.map((e) => e.toJson()).toList(),
        'alerts': alerts.map((e) => e.toJson()).toList(),
        'auditLogs': auditLogs.map((e) => e.toJson()).toList(),
        'adminUnlocked': adminUnlocked,
        'adminAccessCode': adminAccessCode,
      });
      await sp.setString(_storageKey, payload);
    } catch (_) {
      // ignore persistence failure
    }
  }

  void showToast(String text, [String tone = 'info']) {
    _toastTimer?.cancel();
    toast = FsoToast(text, tone);
    notifyListeners();
    _toastTimer = Timer(const Duration(seconds: 4), () {
      toast = null;
      notifyListeners();
    });
  }

  void dismissToast() {
    _toastTimer?.cancel();
    toast = null;
    notifyListeners();
  }

  List<FsoSession> get studentSessions => localSessions
      .where((s) =>
          s.filiere == prefs.filiere &&
          s.semestre == prefs.semestre &&
          s.groupe == prefs.groupe)
      .toList();

  int get unreadAlertsCount => alerts.where((a) => !a.read).length;

  int get pendingServerDiffs {
    final srv = serverSessions
        .where((s) =>
            s.filiere == prefs.filiere &&
            s.semestre == prefs.semestre &&
            s.groupe == prefs.groupe)
        .toList();
    final locScope = studentSessions;
    int diffs = 0;
    for (final s in srv) {
      final loc = localSessions.where((l) => l.id == s.id).firstOrNull;
      if (loc == null ||
          loc.roomId != s.roomId ||
          loc.dayIndex != s.dayIndex ||
          loc.startHour != s.startHour ||
          loc.status != s.status ||
          loc.teacher != s.teacher ||
          loc.moduleFr != s.moduleFr) {
        diffs++;
      }
    }
    for (final l in locScope) {
      if (!srv.any((s) => s.id == l.id)) diffs++;
    }
    return diffs;
  }

  int get totalUnpublishedDiffs {
    int count = 0;
    for (final srv in serverSessions) {
      final loc = localSessions.where((l) => l.id == srv.id).firstOrNull;
      if (loc == null ||
          loc.roomId != srv.roomId ||
          loc.dayIndex != srv.dayIndex ||
          loc.startHour != srv.startHour ||
          loc.status != srv.status ||
          loc.teacher != srv.teacher ||
          loc.moduleFr != srv.moduleFr) {
        count++;
      }
    }
    for (final loc in localSessions) {
      if (!serverSessions.any((s) => s.id == loc.id)) count++;
    }
    return count;
  }

  List<FsoSession> _ensureSeed(
    List<FsoSession> list,
    String fil,
    String sem,
    String grp,
  ) {
    final exists = list.any((s) => s.filiere == fil && s.semestre == sem && s.groupe == grp);
    if (exists) return list;
    return [...list, ...buildFallbackSessionsForSelection(fil, sem, grp)];
  }

  void _pushAudit(String fr, String en, String ar, String target) {
    auditLogs = [
      AdminAuditEntry(
        id: 'log_${DateTime.now().microsecondsSinceEpoch}',
        actionFr: fr,
        actionEn: en,
        actionAr: ar,
        target: target,
        timestamp: _nowStamp(),
      ),
      ...auditLogs.take(29),
    ];
  }

  void completeOnboarding(String fil, String sem, String grp, bool remember) {
    prefs = prefs.copyWith(
      hasCompletedSetup: true,
      rememberProfile: remember,
      filiere: fil,
      semestre: sem,
      groupe: grp,
    );
    serverSessions = _ensureSeed(serverSessions, fil, sem, grp);
    localSessions = _ensureSeed(localSessions, fil, sem, grp);
    _save();
    notifyListeners();
  }

  void reopenOnboarding() {
    prefs = prefs.copyWith(hasCompletedSetup: false);
    _save();
    notifyListeners();
  }

  void updatePrefs({
    AppLanguage? language,
    ThemePreference? theme,
    int? reminderMinutes,
  }) {
    prefs = prefs.copyWith(
      language: language,
      theme: theme,
      reminderMinutes: reminderMinutes,
    );
    _save();
    notifyListeners();
  }

  void ensureScopeSessions(String fil, String sem, String grp) {
    final nextSrv = _ensureSeed(serverSessions, fil, sem, grp);
    final nextLoc = _ensureSeed(localSessions, fil, sem, grp);
    if (nextSrv.length != serverSessions.length || nextLoc.length != localSessions.length) {
      serverSessions = nextSrv;
      localSessions = nextLoc;
      _save();
      notifyListeners();
    }
  }

  void toggleSessionReminder(String sessionId) {
    localSessions = localSessions
        .map((s) => s.id == sessionId ? s.copyWith(reminderEnabled: !s.reminderEnabled) : s)
        .toList();
    serverSessions = serverSessions
        .map((s) => s.id == sessionId ? s.copyWith(reminderEnabled: !s.reminderEnabled) : s)
        .toList();
    _save();
    notifyListeners();
  }

  List<FsoAlert> _computeSyncAlerts(String stamp) {
    final newAlerts = <FsoAlert>[];
    for (final srv in serverSessions) {
      final loc = localSessions.where((l) => l.id == srv.id).firstOrNull;
      final modEn = srv.moduleEn ?? srv.moduleFr;
      if (loc == null) {
        final rm = rooms.where((r) => r.id == srv.roomId).firstOrNull;
        newAlerts.add(FsoAlert(
          id: 'al_${DateTime.now().microsecondsSinceEpoch}_${srv.id}_add',
          kind: 'restored',
          sessionId: srv.id,
          titleFr: 'Nouvelle séance : ${srv.moduleFr}',
          titleEn: 'New session: $modEn',
          titleAr: 'حصة جديدة: ${srv.moduleAr}',
          detailFr: '${kDaysI18n[AppLanguage.fr]![srv.dayIndex]} à ${formatFsoHour(srv.startHour)} (${rm?.name ?? srv.roomId}).',
          detailEn: '${kDaysI18n[AppLanguage.en]![srv.dayIndex]} at ${formatFsoHour(srv.startHour)} (${rm?.nameEn ?? rm?.name ?? srv.roomId}).',
          detailAr: '${kDaysI18n[AppLanguage.ar]![srv.dayIndex]} على الساعة ${formatFsoHour(srv.startHour)} (${rm?.nameAr ?? srv.roomId}).',
          timestamp: stamp,
          read: false,
        ));
        continue;
      }

      if (loc.status != srv.status && srv.status == FsoSessionStatus.cancelled) {
        newAlerts.add(FsoAlert(
          id: 'al_${DateTime.now().microsecondsSinceEpoch}_${srv.id}_c',
          kind: 'cancelled',
          sessionId: srv.id,
          titleFr: 'Séance annulée : ${srv.moduleFr}',
          titleEn: 'Session cancelled: $modEn',
          titleAr: 'إلغاء الحصة: ${srv.moduleAr}',
          detailFr: 'Cette séance a été annulée par la scolarité.',
          detailEn: 'This session has been cancelled by the academic office.',
          detailAr: 'تم إلغاء هذه الحصة من طرف مصلحة الشؤون الطلابية.',
          timestamp: stamp,
          read: false,
        ));
        continue;
      }

      if (loc.status == FsoSessionStatus.cancelled && srv.status != FsoSessionStatus.cancelled) {
        newAlerts.add(FsoAlert(
          id: 'al_${DateTime.now().microsecondsSinceEpoch}_${srv.id}_r',
          kind: 'restored',
          sessionId: srv.id,
          titleFr: 'Séance rétablie : ${srv.moduleFr}',
          titleEn: 'Session restored: $modEn',
          titleAr: 'استئناف الحصة: ${srv.moduleAr}',
          detailFr: 'La séance du ${kDaysI18n[AppLanguage.fr]![srv.dayIndex]} à ${formatFsoHour(srv.startHour)} est maintenue.',
          detailEn: 'The ${kDaysI18n[AppLanguage.en]![srv.dayIndex]} ${formatFsoHour(srv.startHour)} session has been restored.',
          detailAr: 'تم تأكيد برمجة الحصة ليوم ${kDaysI18n[AppLanguage.ar]![srv.dayIndex]} على الساعة ${formatFsoHour(srv.startHour)}.',
          timestamp: stamp,
          read: false,
        ));
        continue;
      }

      final roomChanged = loc.roomId != srv.roomId;
      final timeChanged = loc.dayIndex != srv.dayIndex || loc.startHour != srv.startHour;
      if (roomChanged || timeChanged) {
        final oldRm = rooms.where((r) => r.id == loc.roomId).firstOrNull;
        final newRm = rooms.where((r) => r.id == srv.roomId).firstOrNull;
        newAlerts.add(FsoAlert(
          id: 'al_${DateTime.now().microsecondsSinceEpoch}_${srv.id}',
          kind: 'room_changed',
          sessionId: srv.id,
          titleFr: roomChanged ? 'Salle modifiée : ${srv.moduleFr}' : 'Horaire modifié : ${srv.moduleFr}',
          titleEn: roomChanged ? 'Room changed: $modEn' : 'Time updated: $modEn',
          titleAr: roomChanged ? 'تغيير القاعة: ${srv.moduleAr}' : 'تغيير التوقيت: ${srv.moduleAr}',
          detailFr: '${roomChanged ? 'Déplacé de ${oldRm?.name ?? loc.roomId} vers ${newRm?.name ?? srv.roomId}. ' : ''}${timeChanged ? 'Nouvel horaire : ${kDaysI18n[AppLanguage.fr]![srv.dayIndex]} ${formatFsoHour(srv.startHour)}–${formatFsoHour(srv.endHour)}.' : ''}'.trim(),
          detailEn: '${roomChanged ? 'Moved from ${oldRm?.nameEn ?? oldRm?.name ?? loc.roomId} to ${newRm?.nameEn ?? newRm?.name ?? srv.roomId}. ' : ''}${timeChanged ? 'New schedule: ${kDaysI18n[AppLanguage.en]![srv.dayIndex]} ${formatFsoHour(srv.startHour)}–${formatFsoHour(srv.endHour)}.' : ''}'.trim(),
          detailAr: '${roomChanged ? 'نُقلت من ${oldRm?.nameAr ?? loc.roomId} إلى ${newRm?.nameAr ?? srv.roomId}. ' : ''}${timeChanged ? 'التوقيت الجديد: ${kDaysI18n[AppLanguage.ar]![srv.dayIndex]} ${formatFsoHour(srv.startHour)}–${formatFsoHour(srv.endHour)}.' : ''}'.trim(),
          timestamp: stamp,
          read: false,
        ));
      }
    }
    return newAlerts;
  }

  Future<void> syncNow() async {
    isSyncing = true;
    notifyListeners();
    await Future.delayed(const Duration(milliseconds: 480));
    isSyncing = false;

    final lang = prefs.language;
    if (offlineMode) {
      showToast(
        tr(lang, 'Hors ligne · données du $lastSyncAt.', 'Offline · cached from $lastSyncAt.', 'بدون اتصال · النسخة المحلية ($lastSyncAt).'),
        'info',
      );
      notifyListeners();
      return;
    }

    final stamp = _nowStamp();
    final newAl = _computeSyncAlerts(stamp);
    localSessions = serverSessions.map((s) {
      final old = localSessions.where((l) => l.id == s.id).firstOrNull;
      return old != null ? s.copyWith(reminderEnabled: old.reminderEnabled) : s;
    }).toList();
    lastSyncAt = stamp;
    alerts = [...newAl, ...alerts];
    _save();
    notifyListeners();

    showToast(
      newAl.isNotEmpty
          ? tr(lang, 'Planning actualisé · ${newAl.length} changement(s) reçu(s).', 'Schedule updated · ${newAl.length} change(s) received.', 'تم التحديث بنجاح (${newAl.length} مستجدات).')
          : tr(lang, 'Emploi du temps à jour ($stamp).', 'Timetable up to date ($stamp).', 'الجدول محدث ولا توجد تغييرات جديدة ($stamp).'),
      'success',
    );
  }

  void markAllAlertsRead() {
    alerts = alerts.map((a) => a.copyWith(read: true)).toList();
    _save();
    notifyListeners();
  }

  bool unlockAdmin(String code) {
    final lang = prefs.language;
    final expected = (adminAccessCode.isEmpty ? defaultAdminCode : adminAccessCode).trim().toUpperCase();
    if (code.trim().toUpperCase() == expected) {
      adminUnlocked = true;
      _save();
      notifyListeners();
      showToast(tr(lang, 'Session administration ouverte.', 'Administration session opened.', 'تم فتح بوابة الإدارة.'), 'success');
      return true;
    }
    showToast(tr(lang, 'Code d’accès incorrect.', 'Incorrect access code.', 'رمز الولوج غير صحيح.'), 'error');
    return false;
  }

  void lockAdmin() {
    adminUnlocked = false;
    _save();
    notifyListeners();
  }

  List<FsoRoom> getFreeRoomsForSlot(int dayIdx, double startHr, [String? excludeId]) {
    return rooms
        .where((r) => !serverSessions.any((s) =>
            s.id != excludeId &&
            s.status != FsoSessionStatus.cancelled &&
            s.dayIndex == dayIdx &&
            s.roomId == r.id &&
            hoursOverlap(startHr, startHr + 2.0, s.startHour, s.endHour)))
        .toList();
  }

  String? _checkSessionConflicts(FsoSession cand, [String? excludeId]) {
    if (cand.status == FsoSessionStatus.cancelled) return null;
    final lang = prefs.language;

    final roomCol = serverSessions.where((o) =>
        o.id != excludeId &&
        o.status != FsoSessionStatus.cancelled &&
        o.dayIndex == cand.dayIndex &&
        o.roomId == cand.roomId &&
        hoursOverlap(cand.startHour, cand.endHour, o.startHour, o.endHour)).firstOrNull;
    if (roomCol != null) {
      final rm = rooms.where((r) => r.id == cand.roomId).firstOrNull;
      final rName = getRoomLabel(rm, lang).isEmpty ? cand.roomId : getRoomLabel(rm, lang);
      return '${tr(lang, 'Conflit : cette salle est déjà occupée sur ce créneau.', 'Conflict: this room is already booked at this time.', 'تعارض: هذه القاعة محجوزة في نفس التوقيت.')} ($rName · ${roomCol.moduleCode})';
    }

    final teacherCol = serverSessions.where((o) =>
        o.id != excludeId &&
        o.status != FsoSessionStatus.cancelled &&
        o.dayIndex == cand.dayIndex &&
        o.teacher.trim().toLowerCase() == cand.teacher.trim().toLowerCase() &&
        hoursOverlap(cand.startHour, cand.endHour, o.startHour, o.endHour)).firstOrNull;
    if (teacherCol != null) {
      return '${tr(lang, 'Conflit : cet enseignant intervient déjà sur ce créneau.', 'Conflict: this instructor already has a session at this time.', 'تعارض: الأستاذ مبرمج في حصة أخرى في نفس التوقيت.')} (${teacherCol.teacher} · ${teacherCol.moduleCode})';
    }

    final groupCol = serverSessions.where((o) =>
        o.id != excludeId &&
        o.status != FsoSessionStatus.cancelled &&
        o.dayIndex == cand.dayIndex &&
        o.filiere == cand.filiere &&
        o.semestre == cand.semestre &&
        o.groupe == cand.groupe &&
        hoursOverlap(cand.startHour, cand.endHour, o.startHour, o.endHour)).firstOrNull;
    if (groupCol != null) {
      return '${tr(lang, 'Conflit : ce groupe a déjà une séance sur ce créneau.', 'Conflict: this group already has a session at this time.', 'تعارض: الفوج لديه حصة أخرى في نفس التوقيت.')} (${groupCol.moduleCode})';
    }
    return null;
  }

  FsoActionResult adminUpdateSession(FsoSession updated) {
    final conflict = _checkSessionConflicts(updated, updated.id);
    if (conflict != null) {
      showToast(conflict, 'error');
      return FsoActionResult(ok: false, error: conflict);
    }
    final oldSrv = serverSessions.where((s) => s.id == updated.id).firstOrNull;
    final roomChanged = oldSrv != null && oldSrv.roomId != updated.roomId;
    final finalized = updated.copyWith(
      status: roomChanged && updated.status == FsoSessionStatus.active
          ? FsoSessionStatus.roomChanged
          : updated.status,
      previousRoomId: roomChanged ? oldSrv.roomId : updated.previousRoomId,
      updatedAt: _nowStamp(),
    );
    serverSessions = serverSessions.map((s) => s.id == finalized.id ? finalized : s).toList();
    _pushAudit(
      roomChanged ? 'Séance déplacée' : 'Séance modifiée',
      roomChanged ? 'Session moved' : 'Session updated',
      roomChanged ? 'نقل قاعة حصة' : 'تعديل حصة',
      '${finalized.moduleCode} · ${finalized.filiere} ${finalized.semestre} ${finalized.groupe}',
    );
    _save();
    notifyListeners();
    showToast(tr(prefs.language, 'Modification enregistrée.', 'Changes saved.', 'تم حفظ التعديل بنجاح.'), 'success');
    return const FsoActionResult();
  }

  FsoActionResult adminAddSession(FsoSession cand) {
    final full = cand.copyWith(
      id: 'fso_add_${DateTime.now().microsecondsSinceEpoch}',
      updatedAt: _nowStamp(),
    );
    final conflict = _checkSessionConflicts(full);
    if (conflict != null) {
      showToast(conflict, 'error');
      return FsoActionResult(ok: false, error: conflict);
    }
    serverSessions = [...serverSessions, full];
    _pushAudit(
      'Nouvelle séance créée',
      'New session created',
      'إنشاء حصة جديدة',
      '${full.moduleFr} · ${full.filiere} ${full.semestre} ${full.groupe}',
    );
    _save();
    notifyListeners();
    showToast(tr(prefs.language, 'Modification enregistrée.', 'Changes saved.', 'تم حفظ التعديل بنجاح.'), 'success');
    return const FsoActionResult();
  }

  void adminDeleteSession(String sessionId) {
    final target = serverSessions.where((s) => s.id == sessionId).firstOrNull;
    serverSessions = serverSessions.where((s) => s.id != sessionId).toList();
    if (target != null) {
      _pushAudit('Séance supprimée', 'Session deleted', 'حذف حصة', '${target.moduleCode} · ${target.filiere} ${target.semestre}');
    }
    _save();
    notifyListeners();
    showToast(tr(prefs.language, 'Séance supprimée.', 'Session deleted.', 'تم حذف الحصة.'), 'info');
  }

  void adminToggleCancelSession(String sessionId) {
    final target = serverSessions.where((s) => s.id == sessionId).firstOrNull;
    final nextCancelled = target?.status != FsoSessionStatus.cancelled;
    serverSessions = serverSessions
        .map((s) => s.id == sessionId
            ? s.copyWith(
                status: s.status == FsoSessionStatus.cancelled
                    ? FsoSessionStatus.active
                    : FsoSessionStatus.cancelled,
                updatedAt: _nowStamp(),
              )
            : s)
        .toList();
    if (target != null) {
      _pushAudit(
        nextCancelled ? 'Séance annulée' : 'Séance rétablie',
        nextCancelled ? 'Session cancelled' : 'Session restored',
        nextCancelled ? 'إلغاء حصة' : 'استئناف حصة',
        '${target.moduleCode} · ${target.filiere} ${target.semestre}',
      );
    }
    _save();
    notifyListeners();
    showToast(tr(prefs.language, 'Modification enregistrée.', 'Changes saved.', 'تم حفظ التعديل بنجاح.'), 'info');
  }

  void adminAddRoom(FsoRoom room) {
    final created = FsoRoom(
      id: 'room_${DateTime.now().microsecondsSinceEpoch}',
      name: room.name,
      nameEn: room.nameEn,
      nameAr: room.nameAr,
      building: room.building,
      buildingEn: room.buildingEn,
      buildingAr: room.buildingAr,
      category: room.category,
      capacity: room.capacity,
      imageUrl: room.imageUrl,
      mapX: room.mapX,
      mapY: room.mapY,
    );
    rooms = [...rooms, created];
    _pushAudit('Local ajouté', 'Room added', 'إضافة قاعة جديدة', '${created.name} (${created.capacity})');
    _save();
    notifyListeners();
    showToast(tr(prefs.language, 'Modification enregistrée.', 'Changes saved.', 'تم حفظ التعديل بنجاح.'), 'success');
  }

  void adminUpdateRoom(FsoRoom room) {
    rooms = rooms.map((r) => r.id == room.id ? room : r).toList();
    _pushAudit('Local mis à jour', 'Room updated', 'تحديث بيانات قاعة', '${room.name} (${room.capacity})');
    _save();
    notifyListeners();
    showToast(tr(prefs.language, 'Modification enregistrée.', 'Changes saved.', 'تم حفظ التعديل بنجاح.'), 'success');
  }

  FsoActionResult adminDeleteRoom(String roomId) {
    final lang = prefs.language;
    final inUse = serverSessions.any((s) => s.roomId == roomId && s.status != FsoSessionStatus.cancelled);
    if (inUse) {
      final err = tr(lang, 'Impossible de supprimer : des séances actives utilisent ce local.', 'Cannot delete: active sessions are assigned to this room.', 'لا يمكن حذف هذه القاعة لأنها مرتبطة بحصص مبرمجة.');
      showToast(err, 'error');
      return FsoActionResult(ok: false, error: err);
    }
    final target = rooms.where((r) => r.id == roomId).firstOrNull;
    rooms = rooms.where((r) => r.id != roomId).toList();
    if (target != null) {
      _pushAudit('Local supprimé', 'Room deleted', 'حذف قاعة', target.name);
    }
    _save();
    notifyListeners();
    showToast(tr(lang, 'Local supprimé.', 'Room deleted.', 'تم حذف القاعة.'), 'info');
    return const FsoActionResult();
  }

  void adminPublishAnnouncement({
    required String titleFr,
    String? titleEn,
    required String titleAr,
    required String detailFr,
    String? detailEn,
    required String detailAr,
  }) {
    final al = FsoAlert(
      id: 'al_pub_${DateTime.now().microsecondsSinceEpoch}',
      kind: 'info',
      titleFr: titleFr,
      titleEn: (titleEn != null && titleEn.isNotEmpty) ? titleEn : titleFr,
      titleAr: titleAr.isNotEmpty ? titleAr : titleFr,
      detailFr: detailFr,
      detailEn: (detailEn != null && detailEn.isNotEmpty) ? detailEn : detailFr,
      detailAr: detailAr.isNotEmpty ? detailAr : detailFr,
      timestamp: _nowStamp(),
      read: false,
    );
    alerts = [al, ...alerts];
    _pushAudit('Annonce publiée aux étudiants', 'Announcement published to students', 'نشر إعلان للطلبة', titleFr);
    _save();
    notifyListeners();
    showToast(tr(prefs.language, 'Annonce publiée.', 'Announcement published.', 'تم نشر الإعلان للطلبة.'), 'success');
  }

  void adminDeleteAlert(String id) {
    alerts = alerts.where((a) => a.id != id).toList();
    _save();
    notifyListeners();
  }

  void adminClearAllAlerts() {
    final cnt = alerts.length;
    alerts = [];
    _pushAudit('Annonces effacées', 'All notices cleared', 'مسح جميع الإعلانات', '$cnt');
    _save();
    notifyListeners();
    showToast(tr(prefs.language, 'Annonces effacées.', 'All notices cleared.', 'تم مسح الإعلانات.'), 'info');
  }

  FsoActionResult adminAddFiliere(FiliereInfo fil) {
    final lang = prefs.language;
    final cleanCode = fil.code.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '-');
    if (cleanCode.isEmpty || fil.nameFr.trim().isEmpty) {
      final err = tr(lang, 'Code et intitulé requis.', 'Code and program title are required.', 'الرمز واسم المسلك مطلوبان.');
      showToast(err, 'error');
      return FsoActionResult(ok: false, error: err);
    }
    if (filieres.any((f) => f.code.toUpperCase() == cleanCode)) {
      final err = tr(lang, 'La filière $cleanCode existe déjà.', 'Program $cleanCode already exists.', 'المسلك $cleanCode موجود بالفعل.');
      showToast(err, 'error');
      return FsoActionResult(ok: false, error: err);
    }
    final created = FiliereInfo(
      code: cleanCode,
      nameFr: fil.nameFr.trim(),
      nameEn: fil.nameEn.trim().isNotEmpty ? fil.nameEn.trim() : fil.nameFr.trim(),
      nameAr: fil.nameAr.trim().isNotEmpty ? fil.nameAr.trim() : fil.nameFr.trim(),
      departmentFr: fil.departmentFr.trim().isNotEmpty ? fil.departmentFr.trim() : 'Département des Sciences',
      departmentEn: fil.departmentEn.trim().isNotEmpty ? fil.departmentEn.trim() : 'Science Department',
      departmentAr: fil.departmentAr.trim().isNotEmpty ? fil.departmentAr.trim() : 'شعبة العلوم',
    );
    filieres = [...filieres, created];
    _pushAudit('Filière ajoutée', 'Program added', 'إضافة مسلك جديد', '${created.code} · ${created.nameFr}');
    _save();
    notifyListeners();
    showToast(tr(lang, 'Modification enregistrée.', 'Changes saved.', 'تم حفظ التعديل بنجاح.'), 'success');
    return const FsoActionResult();
  }

  FsoActionResult adminUpdateFiliere(String code, FiliereInfo patch) {
    final lang = prefs.language;
    if (patch.nameFr.trim().isEmpty) {
      final err = tr(lang, 'L’intitulé de la filière est requis.', 'Program title is required.', 'اسم المسلك مطلوب.');
      showToast(err, 'error');
      return FsoActionResult(ok: false, error: err);
    }
    filieres = filieres.map((f) {
      if (f.code != code) return f;
      return FiliereInfo(
        code: f.code,
        nameFr: patch.nameFr.trim(),
        nameEn: patch.nameEn.trim().isNotEmpty ? patch.nameEn.trim() : patch.nameFr.trim(),
        nameAr: patch.nameAr.trim().isNotEmpty ? patch.nameAr.trim() : patch.nameFr.trim(),
        departmentFr: patch.departmentFr.trim().isNotEmpty ? patch.departmentFr.trim() : f.departmentFr,
        departmentEn: patch.departmentEn.trim().isNotEmpty ? patch.departmentEn.trim() : f.departmentEn,
        departmentAr: patch.departmentAr.trim().isNotEmpty ? patch.departmentAr.trim() : f.departmentAr,
      );
    }).toList();
    _pushAudit('Filière mise à jour', 'Program updated', 'تحديث مسلك', '$code · ${patch.nameFr.trim()}');
    _save();
    notifyListeners();
    showToast(tr(lang, 'Modification enregistrée.', 'Changes saved.', 'تم حفظ التعديل بنجاح.'), 'success');
    return const FsoActionResult();
  }

  FsoActionResult adminDeleteFiliere(String code, {bool forceCascade = false}) {
    final lang = prefs.language;
    if (filieres.length <= 1) {
      final err = tr(lang, 'Impossible de supprimer la dernière filière.', 'Cannot delete the last remaining program.', 'لا يمكن حذف آخر مسلك متاح.');
      showToast(err, 'error');
      return FsoActionResult(ok: false, error: err);
    }
    final used = serverSessions.where((s) => s.filiere == code).length;
    if (used > 0 && !forceCascade) {
      return FsoActionResult(
        ok: false,
        error: tr(lang, '$used séance(s) liée(s) à $code. Confirmez la suppression complète.', '$used session(s) linked to $code. Confirm full removal.', 'توجد $used حصة مرتبطة بالمسلك $code. يرجى تأكيد الحذف الشامل.'),
      );
    }
    final fallback = filieres.firstWhere((f) => f.code != code).code;
    filieres = filieres.where((f) => f.code != code).toList();
    serverSessions = serverSessions.where((s) => s.filiere != code).toList();
    localSessions = localSessions.where((s) => s.filiere != code).toList();
    if (prefs.filiere == code) prefs = prefs.copyWith(filiere: fallback);
    _pushAudit('Filière supprimée', 'Program deleted', 'حذف مسلك', used > 0 ? '$code (+$used)' : code);
    _save();
    notifyListeners();
    showToast(tr(lang, 'Filière supprimée.', 'Program deleted.', 'تم حذف المسلك.'), 'info');
    return const FsoActionResult();
  }

  FsoActionResult adminAddSemestre(String code) {
    final lang = prefs.language;
    final clean = code.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
    if (clean.isEmpty) {
      final err = tr(lang, 'Code du semestre requis (ex. S7).', 'Semester code required (e.g. S7).', 'رمز الفصل مطلوب (مثال S7).');
      showToast(err, 'error');
      return FsoActionResult(ok: false, error: err);
    }
    if (semestres.any((s) => s.toUpperCase() == clean)) {
      final err = tr(lang, 'Le semestre $clean existe déjà.', 'Semester $clean already exists.', 'الفصل $clean موجود بالفعل.');
      showToast(err, 'error');
      return FsoActionResult(ok: false, error: err);
    }
    semestres = [...semestres, clean];
    _pushAudit('Semestre ajouté', 'Semester added', 'إضافة فصل جديد', clean);
    _save();
    notifyListeners();
    showToast(tr(lang, 'Modification enregistrée.', 'Changes saved.', 'تم حفظ التعديل بنجاح.'), 'success');
    return const FsoActionResult();
  }

  FsoActionResult adminDeleteSemestre(String code, {bool forceCascade = false}) {
    final lang = prefs.language;
    if (semestres.length <= 1) {
      final err = tr(lang, 'Impossible de supprimer le dernier semestre.', 'Cannot delete the last semester.', 'لا يمكن حذف آخر فصل متاح.');
      showToast(err, 'error');
      return FsoActionResult(ok: false, error: err);
    }
    final used = serverSessions.where((s) => s.semestre == code).length;
    if (used > 0 && !forceCascade) {
      return FsoActionResult(
        ok: false,
        error: tr(lang, '$used séance(s) utilisent $code. Confirmez la suppression complète.', '$used session(s) use $code. Confirm full removal.', 'توجد $used حصة مرتبطة بالفصل $code. يرجى تأكيد الحذف الشامل.'),
      );
    }
    final fallback = semestres.firstWhere((s) => s != code);
    semestres = semestres.where((s) => s != code).toList();
    serverSessions = serverSessions.where((s) => s.semestre != code).toList();
    localSessions = localSessions.where((s) => s.semestre != code).toList();
    if (prefs.semestre == code) prefs = prefs.copyWith(semestre: fallback);
    _pushAudit('Semestre supprimé', 'Semester deleted', 'حذف فصل', code);
    _save();
    notifyListeners();
    showToast(tr(lang, 'Semestre supprimé.', 'Semester deleted.', 'تم حذف الفصل.'), 'info');
    return const FsoActionResult();
  }

  FsoActionResult adminAddGroupe(String code) {
    final lang = prefs.language;
    final clean = code.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '-');
    if (clean.isEmpty) {
      final err = tr(lang, 'Code du groupe requis (ex. G4).', 'Group code required (e.g. G4).', 'رمز الفوج مطلوب (مثال G4).');
      showToast(err, 'error');
      return FsoActionResult(ok: false, error: err);
    }
    if (groupes.any((g) => g.toUpperCase() == clean)) {
      final err = tr(lang, 'Le groupe $clean existe déjà.', 'Group $clean already exists.', 'الفوج $clean موجود بالفعل.');
      showToast(err, 'error');
      return FsoActionResult(ok: false, error: err);
    }
    groupes = [...groupes, clean];
    _pushAudit('Groupe ajouté', 'Group added', 'إضافة فوج جديد', clean);
    _save();
    notifyListeners();
    showToast(tr(lang, 'Modification enregistrée.', 'Changes saved.', 'تم حفظ التعديل بنجاح.'), 'success');
    return const FsoActionResult();
  }

  FsoActionResult adminDeleteGroupe(String code, {bool forceCascade = false}) {
    final lang = prefs.language;
    if (groupes.length <= 1) {
      final err = tr(lang, 'Impossible de supprimer le dernier groupe.', 'Cannot delete the last group.', 'لا يمكن حذف آخر فوج متاح.');
      showToast(err, 'error');
      return FsoActionResult(ok: false, error: err);
    }
    final used = serverSessions.where((s) => s.groupe == code).length;
    if (used > 0 && !forceCascade) {
      return FsoActionResult(
        ok: false,
        error: tr(lang, '$used séance(s) utilisent $code. Confirmez la suppression complète.', '$used session(s) use $code. Confirm full removal.', 'توجد $used حصة مرتبطة بالفوج $code. يرجى تأكيد الحذف الشامل.'),
      );
    }
    final fallback = groupes.firstWhere((g) => g != code);
    groupes = groupes.where((g) => g != code).toList();
    serverSessions = serverSessions.where((s) => s.groupe != code).toList();
    localSessions = localSessions.where((s) => s.groupe != code).toList();
    if (prefs.groupe == code) prefs = prefs.copyWith(groupe: fallback);
    _pushAudit('Groupe supprimé', 'Group deleted', 'حذف فوج', code);
    _save();
    notifyListeners();
    showToast(tr(lang, 'Groupe supprimé.', 'Group deleted.', 'تم حذف الفوج.'), 'info');
    return const FsoActionResult();
  }

  FsoActionResult adminDuplicateScopeSessions({
    required String fromFil,
    required String fromSem,
    required String fromGrp,
    required String toFil,
    required String toSem,
    required String toGrp,
  }) {
    final lang = prefs.language;
    if (fromFil == toFil && fromSem == toSem && fromGrp == toGrp) {
      final err = tr(lang, 'La source et la destination doivent être différentes.', 'Source and destination must differ.', 'يجب أن يكون المصدر والوجهة مختلفين.');
      showToast(err, 'error');
      return FsoActionResult(ok: false, error: err);
    }
    final seeded = _ensureSeed(serverSessions, fromFil, fromSem, fromGrp);
    final srcList = seeded
        .where((s) => s.filiere == fromFil && s.semestre == fromSem && s.groupe == fromGrp)
        .toList();
    if (srcList.isEmpty) {
      final err = tr(lang, 'Aucune séance dans le parcours source à dupliquer.', 'No sessions in the source track to clone.', 'لا توجد حصص في المسار المصدر لنسخها.');
      showToast(err, 'error');
      return FsoActionResult(ok: false, error: err);
    }
    final cloned = <FsoSession>[];
    int skipped = 0;
    final stamp = _nowStamp();
    for (int i = 0; i < srcList.length; i++) {
      final src = srcList[i];
      final conflict = seeded.any((o) =>
          o.status != FsoSessionStatus.cancelled &&
          o.filiere == toFil &&
          o.semestre == toSem &&
          o.groupe == toGrp &&
          o.dayIndex == src.dayIndex &&
          hoursOverlap(src.startHour, src.endHour, o.startHour, o.endHour));
      if (conflict) {
        skipped++;
        continue;
      }
      cloned.add(src.copyWith(
        id: 'fso_clone_${DateTime.now().microsecondsSinceEpoch}_$i',
        filiere: toFil,
        semestre: toSem,
        groupe: toGrp,
        updatedAt: stamp,
      ));
    }
    serverSessions = [...seeded, ...cloned];
    _pushAudit('Emploi du temps dupliqué', 'Timetable cloned', 'نسخ جدول الحصص', '$fromFil $fromSem $fromGrp → $toFil $toSem $toGrp (${cloned.length})');
    _save();
    notifyListeners();
    showToast(
      tr(lang, '${cloned.length} séance(s) copiée(s)${skipped > 0 ? ' ($skipped ignorée(s))' : ''}.', '${cloned.length} session(s) cloned${skipped > 0 ? ' ($skipped skipped)' : ''}.', 'تم نسخ ${cloned.length} حصة.'),
      'success',
    );
    return FsoActionResult(ok: true, added: cloned.length, skipped: skipped);
  }

  int adminClearScopeSessions(String fil, String sem, String grp) {
    final count = serverSessions
        .where((s) => s.filiere == fil && s.semestre == sem && s.groupe == grp)
        .length;
    serverSessions = serverSessions
        .where((s) => !(s.filiere == fil && s.semestre == sem && s.groupe == grp))
        .toList();
    _pushAudit('Emploi du temps vidé', 'Group timetable cleared', 'تفريغ جدول الفوج', '$fil $sem $grp ($count)');
    _save();
    notifyListeners();
    showToast(tr(prefs.language, '$count séance(s) supprimée(s).', '$count session(s) removed.', 'تم حذف $count حصة.'), 'info');
    return count;
  }

  FsoActionResult adminChangeAccessCode(String newCode) {
    final lang = prefs.language;
    final clean = newCode.trim().toUpperCase();
    if (clean.length < 4) {
      final err = tr(lang, 'Le code doit contenir au moins 4 caractères.', 'Access code must be at least 4 characters.', 'يجب أن يحتوي الرمز على 4 أحرف على الأقل.');
      showToast(err, 'error');
      return FsoActionResult(ok: false, error: err);
    }
    adminAccessCode = clean;
    _pushAudit('Code d’accès administration modifié', 'Admin access code updated', 'تغيير رمز ولوج الإدارة', '••••••');
    _save();
    notifyListeners();
    showToast(tr(lang, 'Nouveau code d’accès enregistré.', 'New access code saved.', 'تم حفظ رمز الولوج الجديد.'), 'success');
    return const FsoActionResult();
  }

  String adminExportBackupJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'version': 3,
      'exportedAt': DateTime.now().toIso8601String(),
      'filieres': filieres.map((e) => e.toJson()).toList(),
      'semestres': semestres,
      'groupes': groupes,
      'rooms': rooms.map((e) => e.toJson()).toList(),
      'serverSessions': serverSessions.map((e) => e.toJson()).toList(),
      'alerts': alerts.map((e) => e.toJson()).toList(),
    });
  }

  FsoActionResult adminImportBackupJson(String raw) {
    final lang = prefs.language;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      if (data['filieres'] is! List || data['serverSessions'] is! List) {
        throw const FormatException('Invalid structure');
      }
      final newFil = (data['filieres'] as List)
          .map((e) => FiliereInfo.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      if (newFil.isNotEmpty) filieres = newFil;
      if (data['semestres'] is List && (data['semestres'] as List).isNotEmpty) {
        semestres = (data['semestres'] as List).map((e) => e.toString()).toList();
      }
      if (data['groupes'] is List && (data['groupes'] as List).isNotEmpty) {
        groupes = (data['groupes'] as List).map((e) => e.toString()).toList();
      }
      if (data['rooms'] is List && (data['rooms'] as List).isNotEmpty) {
        rooms = (data['rooms'] as List)
            .map((e) => FsoRoom.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      serverSessions = (data['serverSessions'] as List)
          .map((e) => FsoSession.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      localSessions = List.of(serverSessions);
      if (data['alerts'] is List) {
        alerts = (data['alerts'] as List)
            .map((e) => FsoAlert.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      lastSyncAt = _nowStamp();
      _pushAudit('Sauvegarde importée', 'Backup imported', 'استيراد نسخة احتياطية', '${serverSessions.length} séances');
      _save();
      notifyListeners();
      showToast(tr(lang, 'Données importées avec succès.', 'Backup imported successfully.', 'تم استيراد البيانات بنجاح.'), 'success');
      return const FsoActionResult();
    } catch (_) {
      final err = tr(lang, 'Fichier JSON invalide.', 'Invalid JSON backup file.', 'ملف النسخة الاحتياطية غير صالح.');
      showToast(err, 'error');
      return FsoActionResult(ok: false, error: err);
    }
  }

  void adminPublishAllNow() {
    final stamp = _nowStamp();
    final newAl = _computeSyncAlerts(stamp);
    localSessions = serverSessions.map((s) {
      final old = localSessions.where((l) => l.id == s.id).firstOrNull;
      return old != null ? s.copyWith(reminderEnabled: old.reminderEnabled) : s;
    }).toList();
    lastSyncAt = stamp;
    alerts = [...newAl, ...alerts];
    _pushAudit('Publication globale diffusée', 'Global schedule published', 'نشر التحديثات لجميع الطلبة', '${newAl.length}');
    _save();
    notifyListeners();
    showToast(tr(prefs.language, 'Planning publié vers tous les espaces étudiants.', 'Schedule published to all student spaces.', 'تم نشر جميع التعديلات للطلبة فوراً.'), 'success');
  }

  Future<void> resetAllData() async {
    final lang = prefs.language;
    final sp = await SharedPreferences.getInstance();
    await sp.remove(_storageKey);
    prefs = const StudentPrefs(
      hasCompletedSetup: false,
      rememberProfile: false,
      filiere: 'SMI',
      semestre: 'S5',
      groupe: 'G1',
      reminderMinutes: 15,
      theme: ThemePreference.auto,
      language: AppLanguage.fr,
    );
    lastSyncAt = _nowStamp();
    filieres = List.of(kFsoFilieres);
    semestres = List.of(kFsoSemestres);
    groupes = List.of(kFsoGroupes);
    rooms = List.of(kFsoRooms);
    serverSessions = List.of(kInitialFsoSessions);
    localSessions = List.of(kInitialFsoSessions);
    alerts = List.of(kInitialFsoAlerts);
    adminUnlocked = false;
    adminAccessCode = defaultAdminCode;
    notifyListeners();
    showToast(tr(lang, 'Données réinitialisées.', 'Data reset to defaults.', 'تمت إعادة ضبط بيانات الكلية.'), 'info');
  }

  Future<void> saveUserFeedback(int rating, String topic, String message) async {
    try {
      final sp = await SharedPreferences.getInstance();
      final existing = sp.getString(_feedbackKey);
      final list = existing != null ? (jsonDecode(existing) as List).toList() : <dynamic>[];
      list.insert(0, {
        'rating': rating,
        'topic': topic,
        'message': message,
        'createdAt': DateTime.now().toIso8601String(),
      });
      await sp.setString(_feedbackKey, jsonEncode(list.take(20).toList()));
    } catch (_) {}
    showToast(tr(prefs.language, 'Merci ! Votre avis a bien été enregistré.', 'Thank you! Your feedback has been saved.', 'شكراً لك! تم تسجيل رأيك بنجاح.'), 'success');
  }
}

// ============================================================================
// 7. SHARED VISUAL WIDGETS, BLASON OCTAGON, SPLASH INTRO & LANGUAGE MENU
// ============================================================================

class _OctagonClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(w * 0.348, h * 0.128)
      ..lineTo(w * 0.652, h * 0.128)
      ..lineTo(w * 0.866, h * 0.342)
      ..lineTo(w * 0.866, h * 0.658)
      ..lineTo(w * 0.652, h * 0.871)
      ..lineTo(w * 0.348, h * 0.871)
      ..lineTo(w * 0.134, h * 0.658)
      ..lineTo(w * 0.134, h * 0.342)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class FsoCrestMark extends StatelessWidget {
  final double size;
  const FsoCrestMark({super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B3D91).withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipPath(
        clipper: _OctagonClipper(),
        child: Transform.scale(
          scale: 1.35,
          child: Image.asset(
            FsoAssets.crestLogo,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: const Color(0xFF0B3D91),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.school_rounded, color: Colors.white, size: size * 0.42),
                    if (size >= 64)
                      Text(
                        'FSO',
                        style: fsoDisplayStyle(
                          context,
                          fontSize: size * 0.16,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FsoPhotoWithDissolve extends StatelessWidget {
  final String assetPath;
  final double height;
  final Color canvasColor;
  final Alignment alignment;
  final Gradient fallbackGradient;
  final IconData fallbackIcon;

  const FsoPhotoWithDissolve({
    super.key,
    required this.assetPath,
    required this.height,
    required this.canvasColor,
    this.alignment = Alignment.center,
    this.fallbackGradient = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF1E3A8A), Color(0xFF1A73E8), Color(0xFF0EA5E9)],
    ),
    this.fallbackIcon = Icons.account_balance_rounded,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Opacity(
            opacity: isDark ? 0.84 : 1.0,
            child: Image.asset(
              assetPath,
              fit: BoxFit.cover,
              alignment: alignment,
              errorBuilder: (_, __, ___) => Container(
                decoration: BoxDecoration(gradient: fallbackGradient),
                child: Align(
                  alignment: const Alignment(0, -0.35),
                  child: Icon(
                    fallbackIcon,
                    size: 56,
                    color: Colors.white.withValues(alpha: 0.25),
                  ),
                ),
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.52, 0.92],
                colors: [
                  Colors.transparent,
                  canvasColor.withValues(alpha: isDark ? 0.72 : 0.65),
                  canvasColor,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class FsoLanguageButton extends StatelessWidget {
  final AppLanguage current;
  final ValueChanged<AppLanguage> onSelect;

  const FsoLanguageButton({
    super.key,
    required this.current,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PopupMenuButton<AppLanguage>(
      onSelected: onSelect,
      offset: const Offset(0, 42),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      color: isDark ? FsoPalette.darkElevated : Colors.white,
      itemBuilder: (ctx) => [
        for (final item in const [
          (AppLanguage.fr, 'FR', 'Français'),
          (AppLanguage.en, 'EN', 'English'),
          (AppLanguage.ar, 'AR', 'العربية'),
        ])
          PopupMenuItem<AppLanguage>(
            value: item.$1,
            child: Row(
              children: [
                Text(
                  item.$2,
                  style: fsoMonoStyle(
                    fontSize: 11,
                    color: isDark ? FsoPalette.textMutedDark : FsoPalette.textMutedLight,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.$3,
                    style: fsoBodyStyle(
                      ctx,
                      fontSize: 13,
                      fontWeight: current == item.$1 ? FontWeight.w700 : FontWeight.w500,
                      color: current == item.$1
                          ? (isDark ? FsoPalette.primaryDark : FsoPalette.primary)
                          : null,
                    ),
                  ),
                ),
                if (current == item.$1)
                  Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: isDark ? FsoPalette.primaryDark : FsoPalette.primary,
                  ),
              ],
            ),
          ),
      ],
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: (isDark ? FsoPalette.darkCard : Colors.white).withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.10)
                    : Colors.black.withValues(alpha: 0.08),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.translate_rounded,
                  size: 16,
                  color: isDark ? FsoPalette.primaryDark : FsoPalette.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  current.name.toUpperCase(),
                  style: fsoMonoStyle(
                    fontSize: 11,
                    color: isDark ? FsoPalette.textPrimaryDark : FsoPalette.textPrimaryLight,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class FsoSplashIntro extends StatefulWidget {
  final VoidCallback onDone;
  const FsoSplashIntro({super.key, required this.onDone});

  @override
  State<FsoSplashIntro> createState() => _FsoSplashIntroState();
}

class _FsoSplashIntroState extends State<FsoSplashIntro> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  Timer? _doneTimer;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))
      ..forward();
    _doneTimer = Timer(const Duration(milliseconds: 3300), _finish);
  }

  void _finish() {
    if (_completed) return;
    _completed = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _doneTimer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _finish,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (ctx, _) {
              final t = _ctrl.value;
              // Cap toss sequence: 0.0 -> 0.56
              final capProgress = (t / 0.56).clamp(0.0, 1.0);
              final capY = capProgress < 0.56
                  ? lerpDouble(220, -96, Curves.easeOutCubic.transform(capProgress / 0.56))!
                  : lerpDouble(-96, -34, Curves.easeOutBack.transform((capProgress - 0.56) / 0.44))!;
              final capScale = capProgress < 0.56
                  ? lerpDouble(0.7, 1.14, capProgress / 0.56)!
                  : lerpDouble(1.14, 1.0, (capProgress - 0.56) / 0.44)!;
              final capRot = capProgress < 0.56
                  ? lerpDouble(-0.35, 0.17, capProgress / 0.56)!
                  : lerpDouble(0.17, 0.0, (capProgress - 0.56) / 0.44)!;
              final capOpacity = (capProgress * 3.0).clamp(0.0, 1.0);

              final barProgress = ((t - 0.60) / 0.28).clamp(0.0, 1.0);
              final letters = ['U', 'M', 'P'];

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Opacity(
                    opacity: capOpacity,
                    child: Transform.translate(
                      offset: Offset(0, capY),
                      child: Transform.rotate(
                        angle: capRot,
                        child: Transform.scale(
                          scale: capScale,
                          child: CustomPaint(
                            size: const Size(104, 104),
                            painter: _GradCapPainter(),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(letters.length, (i) {
                      final start = 0.44 + i * 0.05;
                      final p = Curves.easeOutCubic.transform(((t - start) / 0.28).clamp(0.0, 1.0));
                      return Opacity(
                        opacity: p,
                        child: Transform.translate(
                          offset: Offset(0, lerpDouble(24, 0, p)!),
                          child: Transform.scale(
                            scale: lerpDouble(0.88, 1.0, p)!,
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: lerpDouble(8, 2, p)!,
                              ),
                              child: Text(
                                letters[i],
                                style: fsoDisplayStyle(
                                  ctx,
                                  fontSize: 64,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF09090B),
                                  height: 1.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  Transform.scale(
                    scaleX: Curves.easeOutCubic.transform(barProgress),
                    child: Opacity(
                      opacity: barProgress,
                      child: Container(
                        width: 56,
                        height: 4,
                        decoration: BoxDecoration(
                          color: FsoPalette.primary,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _GradCapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 64.0;
    final sy = size.height / 64.0;
    canvas.scale(sx, sy);

    final topPoly = Path()
      ..moveTo(32, 11)
      ..lineTo(5, 24)
      ..lineTo(32, 37)
      ..lineTo(59, 24)
      ..close();
    canvas.drawShadow(topPoly, Colors.black, 8, false);
    canvas.drawPath(topPoly, Paint()..color = const Color(0xFF18181B));

    final crown = Path()
      ..moveTo(16, 30.5)
      ..lineTo(16, 43)
      ..cubicTo(16, 47.6, 23.2, 51.5, 32, 51.5)
      ..cubicTo(40.8, 51.5, 48, 47.6, 48, 43)
      ..lineTo(48, 30.5)
      ..lineTo(32, 38)
      ..close();
    canvas.drawPath(crown, Paint()..color = const Color(0xFF09090B));

    canvas.drawLine(
      const Offset(53, 26.8),
      const Offset(53, 42),
      Paint()
        ..color = const Color(0xFFEAB308)
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(const Offset(53, 44.2), 3.2, Paint()..color = const Color(0xFFEAB308));
    canvas.drawCircle(const Offset(32, 24), 2.3, Paint()..color = const Color(0xFF52525B));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================================
// 8. ROOT APP & ROUTER (ADAPTIVE THEME, RTL & HIDDEN ADMIN SHORTCUT)
// ============================================================================

class FsoOujdaApp extends StatefulWidget {
  const FsoOujdaApp({super.key});

  @override
  State<FsoOujdaApp> createState() => _FsoOujdaAppState();
}

class _FsoOujdaAppState extends State<FsoOujdaApp> {
  final FsoStore _store = FsoStore();

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  ThemeMode _resolveThemeMode(ThemePreference pref) {
    switch (pref) {
      case ThemePreference.light:
        return ThemeMode.light;
      case ThemePreference.dark:
        return ThemeMode.dark;
      case ThemePreference.auto:
        return ThemeMode.system;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (ctx, _) {
        final lang = _store.prefs.language;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'FSO Oujda · Emploi du temps',
          themeMode: _resolveThemeMode(_store.prefs.theme),
          theme: buildFsoTheme(Brightness.light, lang),
          darkTheme: buildFsoTheme(Brightness.dark, lang),
          locale: Locale(lang.name),
          supportedLocales: const [Locale('fr'), Locale('en'), Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            return Directionality(
              textDirection: lang == AppLanguage.ar ? TextDirection.rtl : TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: FsoAppRouter(store: _store),
        );
      },
    );
  }
}

class FsoAppRouter extends StatefulWidget {
  final FsoStore store;
  const FsoAppRouter({super.key, required this.store});

  @override
  State<FsoAppRouter> createState() => _FsoAppRouterState();
}

class _FsoAppRouterState extends State<FsoAppRouter> {
  bool _showIntro = true;
  bool _hasEnteredApp = false;
  bool _initSynced = false;
  FsoTab _activeTab = FsoTab.today;
  String _searchQuery = '';
  bool _searchOpen = false;

  void _openAdminSilently() {
    setState(() {
      _showIntro = false;
      _hasEnteredApp = true;
      _activeTab = FsoTab.admin;
    });
  }

  void _openSessionSheet(FsoSession session) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SessionDetailSheet(
        store: widget.store,
        session: session,
        onFilterByTeacher: (teacher) {
          setState(() {
            _searchQuery = teacher;
            _searchOpen = true;
            _activeTab = FsoTab.week;
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (ctx, _) {
        if (widget.store.isLoaded && !_initSynced) {
          _initSynced = true;
          if (widget.store.prefs.hasCompletedSetup && widget.store.prefs.rememberProfile) {
            _hasEnteredApp = true;
          }
        }

        final showWelcomeGate = !_hasEnteredApp || !widget.store.prefs.hasCompletedSetup;

        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.keyA, control: true, shift: true):
                _openAdminSilently,
            const SingleActivator(LogicalKeyboardKey.keyA, meta: true, shift: true):
                _openAdminSilently,
          },
          child: Focus(
            autofocus: true,
            child: Stack(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: _showIntro
                      ? FsoSplashIntro(
                          key: const ValueKey('splash'),
                          onDone: () => setState(() => _showIntro = false),
                        )
                      : showWelcomeGate
                          ? OnboardingSetupScreen(
                              key: const ValueKey('welcome'),
                              store: widget.store,
                              onEnter: () => setState(() => _hasEnteredApp = true),
                              onOpenAdmin: _openAdminSilently,
                            )
                          : FsoShell(
                              key: const ValueKey('shell'),
                              store: widget.store,
                              activeTab: _activeTab,
                              onSelectTab: (tab) => setState(() => _activeTab = tab),
                              onOpenAdmin: () => setState(() => _activeTab = FsoTab.admin),
                              child: _buildActiveView(),
                            ),
                ),
                if (widget.store.toast != null) _FsoToastOverlay(store: widget.store),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildActiveView() {
    switch (_activeTab) {
      case FsoTab.today:
        return TodayView(store: widget.store, onOpenSession: _openSessionSheet);
      case FsoTab.week:
        return WeekCalendarView(
          store: widget.store,
          onOpenSession: _openSessionSheet,
          searchOpen: _searchOpen,
          onToggleSearch: (v) => setState(() => _searchOpen = v),
          searchQuery: _searchQuery,
          onQueryChange: (q) => setState(() => _searchQuery = q),
        );
      case FsoTab.alerts:
        return AlertsView(store: widget.store, onOpenSession: _openSessionSheet);
      case FsoTab.profile:
        return ProfileView(
          store: widget.store,
          onOpenAdmin: () => setState(() => _activeTab = FsoTab.admin),
        );
      case FsoTab.settings:
        return SettingsView(store: widget.store);
      case FsoTab.admin:
        return AdminView(
          store: widget.store,
          onExit: () {
            setState(() {
              if (!widget.store.prefs.hasCompletedSetup) {
                _hasEnteredApp = false;
              }
              _activeTab = FsoTab.today;
            });
          },
        );
    }
  }
}

class _FsoToastOverlay extends StatelessWidget {
  final FsoStore store;
  const _FsoToastOverlay({required this.store});

  @override
  Widget build(BuildContext context) {
    final t = store.toast!;
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final bg = t.tone == 'error'
        ? const Color(0xFFFEF2F2)
        : t.tone == 'success'
            ? const Color(0xFFF0FDF4)
            : const Color(0xFF0F172A);
    final fg = t.tone == 'error'
        ? const Color(0xFF991B1B)
        : t.tone == 'success'
            ? const Color(0xFF166534)
            : Colors.white;
    final border = t.tone == 'error'
        ? const Color(0xFFFECACA)
        : t.tone == 'success'
            ? const Color(0xFFBBF7D0)
            : Colors.white.withValues(alpha: 0.10);

    return Positioned(
      bottom: isWide ? 24 : 78,
      right: 16,
      left: isWide ? null : 16,
      child: Material(
        color: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Expanded(
                child: Text(
                  t.text,
                  style: fsoBodyStyle(context, fontSize: 12, fontWeight: FontWeight.w600, color: fg),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: store.dismissToast,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(Icons.close_rounded, size: 15, color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// 9. ONBOARDING / STUDENT TRACK SELECTION SCREEN
// ============================================================================

class OnboardingSetupScreen extends StatefulWidget {
  final FsoStore store;
  final VoidCallback onEnter;
  final VoidCallback onOpenAdmin;

  const OnboardingSetupScreen({
    super.key,
    required this.store,
    required this.onEnter,
    required this.onOpenAdmin,
  });

  @override
  State<OnboardingSetupScreen> createState() => _OnboardingSetupScreenState();
}

class _OnboardingSetupScreenState extends State<OnboardingSetupScreen> {
  late String _filiere;
  late String _semestre;
  late String _groupe;
  late bool _rememberProfile;
  int _crestTapCount = 0;
  Timer? _crestTapTimer;

  @override
  void initState() {
    super.initState();
    _filiere = widget.store.prefs.filiere;
    _semestre = widget.store.prefs.semestre;
    _groupe = widget.store.prefs.groupe;
    _rememberProfile = widget.store.prefs.rememberProfile;
  }

  @override
  void dispose() {
    _crestTapTimer?.cancel();
    super.dispose();
  }

  void _handleSecretCrestTap() {
    _crestTapCount++;
    _crestTapTimer?.cancel();
    if (_crestTapCount >= 5) {
      _crestTapCount = 0;
      HapticFeedback.lightImpact();
      widget.onOpenAdmin();
      return;
    }
    _crestTapTimer = Timer(const Duration(milliseconds: 2400), () {
      _crestTapCount = 0;
    });
  }

  Future<void> _pickFiliere() async {
    final lang = widget.store.prefs.language;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? FsoPalette.darkElevated : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                tr(lang, 'Choisir une filière', 'Select program', 'اختيار المسلك'),
                style: fsoDisplayStyle(ctx, fontSize: 16, lang: lang),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: widget.store.filieres.length,
                  separatorBuilder: (_, __) => Divider(height: 1, color: Theme.of(ctx).dividerColor),
                  itemBuilder: (c, idx) {
                    final f = widget.store.filieres[idx];
                    final active = f.code == _filiere;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      onTap: () => Navigator.pop(ctx, f.code),
                      title: Row(
                        children: [
                          Text(
                            f.code,
                            style: fsoDisplayStyle(
                              c,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: active
                                  ? (isDark ? FsoPalette.primaryDark : FsoPalette.primary)
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              getFiliereLabel(f, lang),
                              style: fsoBodyStyle(c, fontSize: 13.5, fontWeight: FontWeight.w600, lang: lang),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      subtitle: Text(
                        getFiliereDeptLabel(f, lang),
                        style: fsoBodyStyle(
                          c,
                          fontSize: 11.5,
                          color: isDark ? FsoPalette.textMutedDark : FsoPalette.textMutedLight,
                          lang: lang,
                        ),
                      ),
                      trailing: active
                          ? Icon(
                              Icons.check_rounded,
                              color: isDark ? FsoPalette.primaryDark : FsoPalette.primary,
                              size: 18,
                            )
                          : null,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected != null) setState(() => _filiere = selected);
  }

  Future<void> _pickSimple(
    String title,
    List<String> items,
    String current,
    ValueChanged<String> onPick,
  ) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final res = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: isDark ? FsoPalette.darkElevated : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(title, style: fsoDisplayStyle(ctx, fontSize: 16, lang: widget.store.prefs.language)),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: items.map((val) {
                    final active = val == current;
                    return ListTile(
                      onTap: () => Navigator.pop(ctx, val),
                      title: Text(
                        val,
                        style: fsoMonoStyle(
                          fontSize: 14,
                          color: active
                              ? (isDark ? FsoPalette.primaryDark : FsoPalette.primary)
                              : null,
                        ),
                      ),
                      trailing: active
                          ? Icon(
                              Icons.check_rounded,
                              color: isDark ? FsoPalette.primaryDark : FsoPalette.primary,
                              size: 18,
                            )
                          : null,
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (res != null) onPick(res);
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.store.prefs.language;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? FsoPalette.darkCanvas : FsoPalette.lightCanvas;
    final card = isDark ? FsoPalette.darkCard : FsoPalette.lightCard;
    final muted = isDark ? FsoPalette.textMutedDark : FsoPalette.textMutedLight;
    final secondary = isDark ? FsoPalette.textSecondaryDark : FsoPalette.textSecondaryLight;

    if (!widget.store.filieres.any((f) => f.code == _filiere) && widget.store.filieres.isNotEmpty) {
      _filiere = widget.store.filieres.first.code;
    }
    if (!widget.store.semestres.contains(_semestre) && widget.store.semestres.isNotEmpty) {
      _semestre = widget.store.semestres.first;
    }
    if (!widget.store.groupes.contains(_groupe) && widget.store.groupes.isNotEmpty) {
      _groupe = widget.store.groupes.first;
    }

    final filInfo = widget.store.filieres.where((f) => f.code == _filiere).firstOrNull;

    return Scaffold(
      backgroundColor: canvas,
      body: SingleChildScrollView(
        child: Stack(
          children: [
            // Edge-to-Edge Campus Gate Backdrop Dissolved Into Canvas
            FsoPhotoWithDissolve(
              assetPath: FsoAssets.campusGate,
              height: 270,
              canvasColor: canvas,
              alignment: const Alignment(0, -0.4),
            ),

            // Blended Language Switcher
            Positioned(
              top: MediaQuery.paddingOf(context).top + 14,
              right: lang == AppLanguage.ar ? null : 16,
              left: lang == AppLanguage.ar ? 16 : null,
              child: FsoLanguageButton(
                current: lang,
                onSelect: (l) => widget.store.updatePrefs(language: l),
              ),
            ),

            // Main Vertical Column
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 28, 18, 40),
                    child: Column(
                      children: [
                        // Hidden 5-tap or 700ms long-press on crest -> Administration
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: _handleSecretCrestTap,
                          onLongPress: () {
                            HapticFeedback.mediumImpact();
                            widget.onOpenAdmin();
                          },
                          child: const FsoCrestMark(size: 80),
                        ),
                        const SizedBox(height: 36),
                        Text(
                          tr(lang, 'Université Mohammed Ier', 'Mohammed First University', 'جامعة محمد الأول · وجدة'),
                          style: fsoBodyStyle(context, fontSize: 12, fontWeight: FontWeight.w500, color: muted, lang: lang),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          tr(
                            lang,
                            'Bienvenue à la Faculté des Sciences d’Oujda',
                            'Welcome to the Faculty of Sciences of Oujda',
                            'مرحباً بكم في كلية العلوم وجدة',
                          ),
                          style: fsoDisplayStyle(context, fontSize: 23, height: 1.22, lang: lang),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tr(
                            lang,
                            'Sélectionnez votre profil étudiant pour accéder à votre emploi du temps officiel.',
                            'Select your student track to open your official university timetable.',
                            'اختر ملفك الدراسي للدخول إلى جدول حصصك الرسمي.',
                          ),
                          style: fsoBodyStyle(context, fontSize: 13.5, color: secondary, height: 1.45, lang: lang),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),

                        // Unified Hairline-Divided Selection Menu Frame
                        Container(
                          decoration: BoxDecoration(
                            color: card.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : Colors.black.withValues(alpha: 0.06),
                            ),
                            boxShadow: isDark
                                ? null
                                : [
                                    BoxShadow(
                                      color: FsoPalette.textPrimaryLight.withValues(alpha: 0.04),
                                      blurRadius: 24,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                          ),
                          child: Column(
                            children: [
                              InkWell(
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                                onTap: _pickFiliere,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              tr(lang, 'Filière', 'Program', 'المسلك'),
                                              style: fsoBodyStyle(context, fontSize: 11, fontWeight: FontWeight.w500, color: muted, lang: lang),
                                            ),
                                            const SizedBox(height: 3),
                                            Row(
                                              children: [
                                                Text(
                                                  _filiere,
                                                  style: fsoDisplayStyle(
                                                    context,
                                                    fontSize: 14,
                                                    color: isDark ? FsoPalette.primaryDark : FsoPalette.primary,
                                                  ),
                                                ),
                                                Text(' · ', style: TextStyle(color: muted)),
                                                Expanded(
                                                  child: Text(
                                                    filInfo != null ? getFiliereLabel(filInfo, lang) : _filiere,
                                                    style: fsoBodyStyle(context, fontSize: 14, fontWeight: FontWeight.w600, lang: lang),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            if (filInfo != null) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                getFiliereDeptLabel(filInfo, lang),
                                                style: fsoBodyStyle(context, fontSize: 11, color: muted, lang: lang),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: muted),
                                    ],
                                  ),
                                ),
                              ),
                              Divider(height: 1, color: Theme.of(context).dividerColor),
                              IntrinsicHeight(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: InkWell(
                                        borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(18)),
                                        onTap: () => _pickSimple(
                                          tr(lang, 'Semestre', 'Semester', 'الفصل'),
                                          widget.store.semestres,
                                          _semestre,
                                          (v) => setState(() => _semestre = v),
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      tr(lang, 'Semestre', 'Semester', 'الفصل'),
                                                      style: fsoBodyStyle(context, fontSize: 11, color: muted, lang: lang),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(_semestre, style: fsoMonoStyle(fontSize: 14)),
                                                  ],
                                                ),
                                              ),
                                              Icon(Icons.keyboard_arrow_down_rounded, size: 19, color: muted),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    VerticalDivider(width: 1, color: Theme.of(context).dividerColor),
                                    Expanded(
                                      child: InkWell(
                                        borderRadius: const BorderRadius.only(bottomRight: Radius.circular(18)),
                                        onTap: () => _pickSimple(
                                          tr(lang, 'Groupe', 'Group', 'الفوج'),
                                          widget.store.groupes,
                                          _groupe,
                                          (v) => setState(() => _groupe = v),
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      tr(lang, 'Groupe', 'Group', 'الفوج'),
                                                      style: fsoBodyStyle(context, fontSize: 11, color: muted, lang: lang),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(_groupe, style: fsoMonoStyle(fontSize: 14)),
                                                  ],
                                                ),
                                              ),
                                              Icon(Icons.keyboard_arrow_down_rounded, size: 19, color: muted),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Remember Profile Checkbox
                        GestureDetector(
                          onTap: () => setState(() => _rememberProfile = !_rememberProfile),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                  color: _rememberProfile ? FsoPalette.primary : card,
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(
                                    color: _rememberProfile
                                        ? FsoPalette.primary
                                        : (isDark
                                            ? Colors.white.withValues(alpha: 0.28)
                                            : Colors.black.withValues(alpha: 0.22)),
                                  ),
                                ),
                                child: _rememberProfile
                                    ? const Icon(Icons.check_rounded, size: 13, color: Colors.white)
                                    : null,
                              ),
                              const SizedBox(width: 9),
                              Text(
                                tr(lang, 'Mémoriser mon profil', 'Remember my profile', 'حفظ ملفي'),
                                style: fsoBodyStyle(context, fontSize: 12.5, fontWeight: FontWeight.w500, color: secondary, lang: lang),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Centered Primary CTA
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: FsoPalette.primary,
                            foregroundColor: Colors.white,
                            elevation: 2,
                            shadowColor: FsoPalette.primary.withValues(alpha: 0.28),
                            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: () {
                            widget.store.completeOnboarding(_filiere, _semestre, _groupe, _rememberProfile);
                            widget.onEnter();
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                tr(lang, 'Entrer dans mon espace', 'Enter my space', 'الدخول إلى جدولي'),
                                style: fsoDisplayStyle(context, fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white, lang: lang),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.arrow_forward_rounded, size: 17),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// 10. ADAPTIVE SHELL (FROSTED iOS BOTTOM BAR + DESKTOP SIDEBAR + PULL REFRESH)
// ============================================================================

class FsoShell extends StatelessWidget {
  final FsoStore store;
  final FsoTab activeTab;
  final ValueChanged<FsoTab> onSelectTab;
  final VoidCallback onOpenAdmin;
  final Widget child;

  const FsoShell({
    super.key,
    required this.store,
    required this.activeTab,
    required this.onSelectTab,
    required this.onOpenAdmin,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 900;
    final lang = store.prefs.language;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final unread = store.unreadAlertsCount;

    final navItems = [
      (FsoTab.today, tr(lang, 'Aujourd’hui', 'Today', 'اليوم'), Icons.access_time_rounded, 0),
      (FsoTab.week, tr(lang, 'Planning', 'Schedule', 'الجدول'), Icons.calendar_today_rounded, 0),
      (FsoTab.alerts, tr(lang, 'Alertes', 'Alerts', 'التنبيهات'), Icons.notifications_none_rounded, unread),
      (FsoTab.profile, tr(lang, 'Profil', 'Profile', 'ملفي'), Icons.person_outline_rounded, 0),
      (FsoTab.settings, tr(lang, 'Paramètres', 'Settings', 'الإعدادات'), Icons.settings_outlined, 0),
    ];

    final mainContent = RefreshIndicator.adaptive(
      onRefresh: store.syncNow,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          isWide ? 28 : 16,
          isWide ? 24 : 0,
          isWide ? 28 : 16,
          isWide ? 40 : 92,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!isWide && activeTab == FsoTab.admin)
                  Padding(
                    padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 12, bottom: 12),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          side: BorderSide(color: Theme.of(context).dividerColor),
                        ),
                        onPressed: () => onSelectTab(FsoTab.today),
                        icon: const Icon(Icons.chevron_left_rounded, size: 16),
                        label: Text(
                          tr(lang, 'Espace étudiant', 'Student view', 'فضاء الطالب'),
                          style: fsoBodyStyle(context, fontSize: 12, fontWeight: FontWeight.w600, lang: lang),
                        ),
                      ),
                    ),
                  ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: KeyedSubtree(key: ValueKey(activeTab), child: child),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            Container(
              width: 256,
              decoration: BoxDecoration(
                color: isDark ? FsoPalette.darkSidebar : Colors.white,
                border: Border(
                  right: lang == AppLanguage.ar ? BorderSide.none : BorderSide(color: Theme.of(context).dividerColor),
                  left: lang == AppLanguage.ar ? BorderSide(color: Theme.of(context).dividerColor) : BorderSide.none,
                ),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          GestureDetector(
                            onLongPress: () {
                              HapticFeedback.mediumImpact();
                              onOpenAdmin();
                            },
                            child: const FsoCrestMark(size: 40),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tr(lang, 'FSO Oujda', 'FSO Oujda', 'كلية العلوم وجدة'),
                                  style: fsoDisplayStyle(context, fontSize: 14, lang: lang),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '${store.prefs.filiere} · ${store.prefs.semestre} · ${store.prefs.groupe}',
                                  style: fsoMonoStyle(
                                    fontSize: 11,
                                    color: isDark ? FsoPalette.textMutedDark : FsoPalette.textMutedLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: Theme.of(context).dividerColor),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        children: [
                          for (final item in navItems)
                            _DesktopNavButton(
                              label: item.$2,
                              icon: item.$3,
                              badge: item.$4,
                              active: activeTab == item.$1,
                              onTap: () => onSelectTab(item.$1),
                            ),
                          if (activeTab == FsoTab.admin) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Divider(height: 1, color: Theme.of(context).dividerColor),
                            ),
                            _DesktopNavButton(
                              label: tr(lang, 'Administration', 'Administration', 'الإدارة'),
                              icon: Icons.verified_user_outlined,
                              badge: 0,
                              active: true,
                              onTap: () => onSelectTab(FsoTab.admin),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Divider(height: 1, color: Theme.of(context).dividerColor),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                store.offlineMode ? Icons.wifi_off_rounded : Icons.wifi_rounded,
                                size: 14,
                                color: store.offlineMode
                                    ? FsoPalette.textMutedLight
                                    : FsoPalette.greenAccent,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                store.offlineMode
                                    ? tr(lang, 'Hors ligne', 'Offline', 'بدون اتصال')
                                    : tr(lang, 'En ligne', 'Online', 'متصل'),
                                style: fsoBodyStyle(
                                  context,
                                  fontSize: 11,
                                  color: isDark ? FsoPalette.textMutedDark : FsoPalette.textMutedLight,
                                  lang: lang,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            store.lastSyncAt,
                            style: fsoMonoStyle(
                              fontSize: 11,
                              color: isDark ? FsoPalette.textMutedDark : FsoPalette.textMutedLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(child: mainContent),
          ],
        ),
      );
    }

    // Mobile Shell with Translucent Frosted iOS-Style Bottom Tab Bar
    return Scaffold(
      extendBody: true,
      body: mainContent,
      bottomNavigationBar: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            decoration: BoxDecoration(
              color: (isDark ? FsoPalette.darkSidebar : Colors.white).withValues(alpha: 0.88),
              border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 60,
                child: Row(
                  children: [
                    for (final item in navItems)
                      Expanded(
                        child: InkWell(
                          onTap: () => onSelectTab(item.$1),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Icon(
                                    item.$3,
                                    size: 21,
                                    color: activeTab == item.$1
                                        ? (isDark ? FsoPalette.primaryDark : FsoPalette.primary)
                                        : (isDark ? FsoPalette.textMutedDark : FsoPalette.textMutedLight),
                                  ),
                                  if (item.$4 > 0)
                                    Positioned(
                                      top: -4,
                                      right: -8,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: FsoPalette.primary,
                                          borderRadius: BorderRadius.circular(99),
                                        ),
                                        child: Text(
                                          '${item.$4}',
                                          style: fsoMonoStyle(fontSize: 9, color: Colors.white),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item.$2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: fsoBodyStyle(
                                  context,
                                  fontSize: 10,
                                  fontWeight: activeTab == item.$1 ? FontWeight.w700 : FontWeight.w500,
                                  color: activeTab == item.$1
                                      ? (isDark ? FsoPalette.primaryDark : FsoPalette.primary)
                                      : (isDark ? FsoPalette.textMutedDark : FsoPalette.textMutedLight),
                                  lang: lang,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopNavButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final int badge;
  final bool active;
  final VoidCallback onTap;

  const _DesktopNavButton({
    required this.label,
    required this.icon,
    required this.badge,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      margin: const EdgeInsets.only(bottom: 3),
      decoration: BoxDecoration(
        color: active
            ? (isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFEEF2F7))
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: active
                    ? (isDark ? FsoPalette.primaryDark : FsoPalette.primary)
                    : (isDark ? FsoPalette.textMutedDark : FsoPalette.textMutedLight),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: fsoBodyStyle(
                    context,
                    fontSize: 13,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    color: active
                        ? (isDark ? Colors.white : FsoPalette.textPrimaryLight)
                        : (isDark ? FsoPalette.textMutedDark : FsoPalette.textMutedLight),
                  ),
                ),
              ),
              if (badge > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: FsoPalette.primary,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text('$badge', style: fsoMonoStyle(fontSize: 10, color: Colors.white)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// 11. TODAY VIEW (HERO BACKDROP CROSSFADE + COUNTDOWN + TIME RAIL)
// ============================================================================

class TodayView extends StatefulWidget {
  final FsoStore store;
  final ValueChanged<FsoSession> onOpenSession;

  const TodayView({super.key, required this.store, required this.onOpenSession});

  @override
  State<TodayView> createState() => _TodayViewState();
}

class _TodayViewState extends State<TodayView> {
  FsoSessionType? _filter; // null = ALL
  DateTime _now = DateTime.now();
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  Color _railColor(FsoSession s) {
    if (s.status == FsoSessionStatus.cancelled) return FsoPalette.redAccent;
    if (s.status == FsoSessionStatus.roomChanged) return FsoPalette.amberAccent;
    switch (s.type) {
      case FsoSessionType.cours:
        return FsoPalette.coursAccent;
      case FsoSessionType.td:
        return FsoPalette.tdAccent;
      case FsoSessionType.tp:
        return FsoPalette.tpAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.store.prefs.language;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? FsoPalette.darkCanvas : FsoPalette.lightCanvas;
    final card = isDark ? FsoPalette.darkCard : FsoPalette.lightCard;
    final muted = isDark ? FsoPalette.textMutedDark : FsoPalette.textMutedLight;
    final secondary = isDark ? FsoPalette.textSecondaryDark : FsoPalette.textSecondaryLight;
    final dayNames = kDaysI18n[lang]!;

    final todayIdx = getTodayDayIndex(_now);
    final isSunday = todayIdx == -1;
    final displayDayIdx = todayIdx >= 0 ? todayIdx : 0;

    final scoped = _filter == null
        ? widget.store.studentSessions
        : widget.store.studentSessions.where((s) => s.type == _filter).toList();

    final todayAll = widget.store.studentSessions
        .where((s) => s.dayIndex == displayDayIdx)
        .toList()
      ..sort((a, b) => a.startHour.compareTo(b.startHour));

    final filteredToday = _filter == null
        ? todayAll
        : todayAll.where((s) => s.type == _filter).toList();

    final nextInfo = getNextOrCurrentSession(scoped, _now);
    final nextRoom = nextInfo.session != null
        ? widget.store.rooms.where((r) => r.id == nextInfo.session!.roomId).firstOrNull
        : null;

    final heroAsset = _filter == FsoSessionType.cours
        ? FsoAssets.modernAmphi
        : _filter == FsoSessionType.td
            ? FsoAssets.tdRoom
            : _filter == FsoSessionType.tp
                ? FsoAssets.scienceLab
                : FsoAssets.campusEsplanade;

    final progressPct = (nextInfo.state == NextSessionState.current && nextInfo.session != null)
        ? ((getCurrentHourFloat(_now) - nextInfo.session!.startHour) /
                math.max(0.1, nextInfo.session!.endHour - nextInfo.session!.startHour))
            .clamp(0.04, 1.0)
        : 0.0;

    final topPad = MediaQuery.sizeOf(context).width >= 900 ? 0.0 : MediaQuery.paddingOf(context).top + 14;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Seamless Hero Backdrop + Spotlight Card
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(MediaQuery.sizeOf(context).width >= 900 ? 20 : 0),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                child: FsoPhotoWithDissolve(
                  key: ValueKey(heroAsset),
                  assetPath: heroAsset,
                  height: 310,
                  canvasColor: canvas,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(4, topPad, 4, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr(lang, 'Bonjour', 'Hello', 'مرحباً'),
                              style: fsoDisplayStyle(context, fontSize: 27, lang: lang),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${dayNames[displayDayIdx]} · ${widget.store.prefs.filiere} ${widget.store.prefs.semestre} · ${widget.store.prefs.groupe}',
                              style: fsoBodyStyle(context, fontSize: 12.5, fontWeight: FontWeight.w600, color: secondary, lang: lang),
                            ),
                          ],
                        ),
                      ),
                      FsoLanguageButton(
                        current: lang,
                        onSelect: (l) => widget.store.updatePrefs(language: l),
                      ),
                    ],
                  ),
                  const SizedBox(height: 112),

                  // Lowered Translucent Spotlight Card
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: card.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : Colors.black.withValues(alpha: 0.06),
                          ),
                          boxShadow: isDark
                              ? null
                              : [
                                  BoxShadow(
                                    color: FsoPalette.textPrimaryLight.withValues(alpha: 0.06),
                                    blurRadius: 24,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${_filter != null ? '${getSessionTypeLabel(_filter!, lang)} · ' : ''}'
                                    '${nextInfo.state == NextSessionState.current ? tr(lang, 'En cours', 'In progress', 'جارية الآن') : nextInfo.session != null ? tr(lang, 'Prochaine séance', 'Next session', 'الحصة القادمة') : tr(lang, 'Journée terminée', 'Day complete', 'انتهت حصص اليوم')}'
                                    ' · ${nextInfo.session != null ? dayNames[nextInfo.session!.dayIndex] : dayNames[displayDayIdx]}',
                                    style: fsoBodyStyle(context, fontSize: 11.5, fontWeight: FontWeight.w500, color: muted, lang: lang),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (nextInfo.session != null)
                                  Text(
                                    '${nextInfo.state == NextSessionState.current ? tr(lang, 'Reste', 'Ends in', 'المتبقي') : tr(lang, 'Dans', 'In', 'بعد')} '
                                    '${formatCountdown(nextInfo.minutesDelta, lang)}',
                                    style: fsoMonoStyle(
                                      fontSize: 11.5,
                                      color: isDark ? FsoPalette.primaryDark : FsoPalette.primary,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (nextInfo.session != null)
                              InkWell(
                                onTap: () => widget.onOpenSession(nextInfo.session!),
                                borderRadius: BorderRadius.circular(10),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            getModuleLabel(nextInfo.session!, lang),
                                            style: fsoDisplayStyle(context, fontSize: 19, height: 1.25, lang: lang),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 6),
                                          Wrap(
                                            spacing: 14,
                                            runSpacing: 4,
                                            children: [
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(Icons.access_time_rounded, size: 14, color: muted),
                                                  const SizedBox(width: 5),
                                                  Text(
                                                    '${formatFsoHour(nextInfo.session!.startHour)} – ${formatFsoHour(nextInfo.session!.endHour)}',
                                                    style: fsoMonoStyle(fontSize: 12, fontWeight: FontWeight.w500, color: secondary),
                                                  ),
                                                ],
                                              ),
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(Icons.location_on_outlined, size: 14, color: muted),
                                                  const SizedBox(width: 5),
                                                  Text(
                                                    getRoomLabel(nextRoom, lang),
                                                    style: fsoBodyStyle(context, fontSize: 12, color: secondary, lang: lang),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                          if (nextInfo.state == NextSessionState.current) ...[
                                            const SizedBox(height: 10),
                                            ClipRRect(
                                              borderRadius: BorderRadius.circular(99),
                                              child: LinearProgressIndicator(
                                                value: progressPct,
                                                minHeight: 4,
                                                backgroundColor: isDark
                                                    ? Colors.white.withValues(alpha: 0.14)
                                                    : Colors.black.withValues(alpha: 0.08),
                                                color: isDark ? FsoPalette.primaryDark : FsoPalette.primary,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Icon(Icons.chevron_right_rounded, size: 20, color: muted),
                                  ],
                                ),
                              )
                            else
                              Text(
                                tr(lang, 'Aucune séance prévue.', 'No sessions scheduled.', 'لا توجد حصص مبرمجة.'),
                                style: fsoBodyStyle(context, fontSize: 13.5, color: muted, lang: lang),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),

        // Agenda Header & Segmented Type Switch
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 10,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isSunday
                      ? tr(lang, 'Programme de lundi', 'Monday preview', 'برنامج يوم الإثنين')
                      : '${tr(lang, 'Aujourd’hui', 'Today', 'اليوم')} · ${dayNames[displayDayIdx]}',
                  style: fsoDisplayStyle(context, fontSize: 16, fontWeight: FontWeight.w600, lang: lang),
                ),
                const SizedBox(width: 8),
                Text('${filteredToday.length}', style: fsoMonoStyle(fontSize: 12, color: muted)),
              ],
            ),
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: isDark ? FsoPalette.darkElevated : FsoPalette.lightSegmentBg,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final tab in <(FsoSessionType?, String)>[
                    (null, tr(lang, 'Tous', 'All', 'الكل')),
                    (FsoSessionType.cours, tr(lang, 'Cours', 'Lecture', 'محاضرة')),
                    (FsoSessionType.td, tr(lang, 'TD', 'TD', 'أشغال موجهة')),
                    (FsoSessionType.tp, tr(lang, 'TP', 'TP', 'أشغال تطبيقية')),
                  ])
                    GestureDetector(
                      onTap: () => setState(() => _filter = tab.$1),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _filter == tab.$1
                              ? (isDark ? FsoPalette.darkActivePill : Colors.white)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tab.$2,
                          style: fsoBodyStyle(
                            context,
                            fontSize: 12,
                            fontWeight: _filter == tab.$1 ? FontWeight.w600 : FontWeight.w500,
                            color: _filter == tab.$1
                                ? (isDark ? Colors.white : FsoPalette.textPrimaryLight)
                                : muted,
                            lang: lang,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Single-Surface Time-Rail Schedule List
        Container(
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: filteredToday.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
                  child: Text(
                    tr(lang, 'Aucune séance prévue.', 'No sessions scheduled.', 'لا توجد حصص مبرمجة.'),
                    textAlign: TextAlign.center,
                    style: fsoBodyStyle(context, fontSize: 13.5, color: muted, lang: lang),
                  ),
                )
              : Column(
                  children: List.generate(filteredToday.length, (idx) {
                    final s = filteredToday[idx];
                    final room = widget.store.rooms.where((r) => r.id == s.roomId).firstOrNull;
                    final cancelled = s.status == FsoSessionStatus.cancelled;
                    final changed = s.status == FsoSessionStatus.roomChanged;

                    return Column(
                      children: [
                        if (idx > 0) Divider(height: 1, color: Theme.of(context).dividerColor),
                        InkWell(
                          onTap: () => widget.onOpenSession(s),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 50,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        formatFsoHour(s.startHour),
                                        style: fsoMonoStyle(
                                          fontSize: 12,
                                          color: cancelled
                                              ? FsoPalette.redAccent
                                              : (isDark ? Colors.white : FsoPalette.textPrimaryLight),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        formatFsoHour(s.endHour),
                                        style: fsoMonoStyle(fontSize: 11, fontWeight: FontWeight.w400, color: muted),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Container(
                                  width: 3,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: _railColor(s),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        getModuleLabel(s, lang),
                                        style: fsoDisplayStyle(
                                          context,
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          color: cancelled
                                              ? muted
                                              : (isDark ? Colors.white : FsoPalette.textPrimaryLight),
                                          decoration: cancelled ? TextDecoration.lineThrough : null,
                                          lang: lang,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${getRoomLabel(room, lang)} · ${getSessionTypeLabel(s.type, lang)}'
                                        '${changed ? ' · ${tr(lang, 'Salle modifiée', 'Room changed', 'تغيير القاعة')}' : ''}'
                                        '${cancelled ? ' · ${tr(lang, 'Annulée', 'Cancelled', 'ملغاة')}' : ''}',
                                        style: fsoBodyStyle(
                                          context,
                                          fontSize: 12,
                                          color: cancelled
                                              ? FsoPalette.redAccent
                                              : changed
                                                  ? FsoPalette.amberText
                                                  : muted,
                                          lang: lang,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                if (s.reminderEnabled && !cancelled) ...[
                                  const SizedBox(width: 8),
                                  Icon(
                                    Icons.notifications_active_outlined,
                                    size: 15,
                                    color: isDark ? FsoPalette.primaryDark : FsoPalette.primary,
                                  ),
                                ],
                                const SizedBox(width: 6),
                                Icon(Icons.chevron_right_rounded, size: 18, color: muted),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
        ),
      ],
    );
  }
}

// ============================================================================
// 12. WEEK CALENDAR VIEW (DAY + ARCHITECTURAL GRID + MONTH + SEARCH + iCAL)
// ============================================================================

class WeekCalendarView extends StatefulWidget {
  final FsoStore store;
  final ValueChanged<FsoSession> onOpenSession;
  final bool searchOpen;
  final ValueChanged<bool> onToggleSearch;
  final String searchQuery;
  final ValueChanged<String> onQueryChange;

  const WeekCalendarView({
    super.key,
    required this.store,
    required this.onOpenSession,
    required this.searchOpen,
    required this.onToggleSearch,
    required this.searchQuery,
    required this.onQueryChange,
  });

  @override
  State<WeekCalendarView> createState() => _WeekCalendarViewState();
}

class _WeekCalendarViewState extends State<WeekCalendarView> {
  WeekViewMode _mode = WeekViewMode.grid;
  late int _selectedDayIdx;
  late DateTime _calMonth;
  late int _selectedDateNum;
  FsoSessionType? _searchTypeFilter;
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    final today = getTodayDayIndex();
    _selectedDayIdx = today >= 0 ? today : 0;
    final now = DateTime.now();
    _calMonth = DateTime(now.year, now.month, 1);
    _selectedDateNum = now.day;
    _searchCtrl = TextEditingController(text: widget.searchQuery);
  }

  @override
  void didUpdateWidget(covariant WeekCalendarView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchQuery != _searchCtrl.text) {
      _searchCtrl.text = widget.searchQuery;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Color _railColor(FsoSession s) {
    if (s.status == FsoSessionStatus.cancelled) return FsoPalette.redAccent;
    if (s.status == FsoSessionStatus.roomChanged) return FsoPalette.amberAccent;
    switch (s.type) {
      case FsoSessionType.cours:
        return FsoPalette.coursAccent;
      case FsoSessionType.td:
        return FsoPalette.tdAccent;
      case FsoSessionType.tp:
        return FsoPalette.tpAccent;
    }
  }

  Future<void> _exportIcal() async {
    final lang = widget.store.prefs.language;
    final ics = buildFsoICalString(widget.store.studentSessions, widget.store.rooms, lang);
    await Clipboard.setData(ClipboardData(text: ics));
    widget.store.showToast(
      tr(
        lang,
        'Calendrier .ics copié dans le presse-papiers (${widget.store.studentSessions.length} séances).',
        'iCalendar (.ics) copied to clipboard (${widget.store.studentSessions.length} sessions).',
        'تم نسخ ملف التقويم .ics بنجاح.',
      ),
      'success',
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.store.prefs.language;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = isDark ? FsoPalette.darkCard : FsoPalette.lightCard;
    final muted = isDark ? FsoPalette.textMutedDark : FsoPalette.textMutedLight;
    final dayNames = kDaysI18n[lang]!;
    final dayShort = kDaysShortI18n[lang]!;
    final sessions = widget.store.studentSessions;
    final topPad = MediaQuery.sizeOf(context).width >= 900 ? 0.0 : MediaQuery.paddingOf(context).top + 14;

    return Padding(
      padding: EdgeInsets.only(top: topPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Editorial Header + Segmented Toolbar
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 12,
            spacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(lang, 'Planning', 'Schedule', 'الجدول'), style: fsoDisplayStyle(context, fontSize: 26, lang: lang)),
                  const SizedBox(height: 3),
                  Text(
                    '${widget.store.prefs.filiere} ${widget.store.prefs.semestre} · ${widget.store.prefs.groupe} · ${sessions.length} ${tr(lang, 'séances', 'sessions', 'حصص')}',
                    style: fsoBodyStyle(context, fontSize: 12, fontWeight: FontWeight.w500, color: muted, lang: lang),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: isDark ? FsoPalette.darkElevated : FsoPalette.lightSegmentBg,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final m in [
                          (WeekViewMode.day, tr(lang, 'Jour', 'Day', 'اليوم')),
                          (WeekViewMode.grid, tr(lang, 'Grille', 'Grid', 'الشبكة')),
                          (WeekViewMode.month, tr(lang, 'Mois', 'Month', 'الشهر')),
                        ])
                          GestureDetector(
                            onTap: () {
                              widget.onToggleSearch(false);
                              setState(() => _mode = m.$1);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: (!widget.searchOpen && _mode == m.$1)
                                    ? (isDark ? FsoPalette.darkActivePill : Colors.white)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                m.$2,
                                style: fsoBodyStyle(
                                  context,
                                  fontSize: 12,
                                  fontWeight: (!widget.searchOpen && _mode == m.$1) ? FontWeight.w600 : FontWeight.w500,
                                  color: (!widget.searchOpen && _mode == m.$1)
                                      ? (isDark ? Colors.white : FsoPalette.textPrimaryLight)
                                      : muted,
                                  lang: lang,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => widget.onToggleSearch(!widget.searchOpen),
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      decoration: BoxDecoration(
                        color: widget.searchOpen
                            ? (isDark ? Colors.white : FsoPalette.textPrimaryLight)
                            : card,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Theme.of(context).dividerColor),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            widget.searchOpen ? Icons.close_rounded : Icons.search_rounded,
                            size: 15,
                            color: widget.searchOpen
                                ? (isDark ? FsoPalette.textPrimaryLight : Colors.white)
                                : null,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            tr(lang, 'Rechercher', 'Search', 'بحث'),
                            style: fsoBodyStyle(
                              context,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: widget.searchOpen
                                  ? (isDark ? FsoPalette.textPrimaryLight : Colors.white)
                                  : null,
                              lang: lang,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: _exportIcal,
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Theme.of(context).dividerColor),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.download_rounded, size: 14),
                          const SizedBox(width: 4),
                          Text('.ics', style: fsoMonoStyle(fontSize: 11.5)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 18),

          if (widget.searchOpen)
            _buildSearchView(context, sessions, lang, isDark, card, muted, dayNames)
          else if (_mode == WeekViewMode.day)
            _buildDayView(context, sessions, lang, isDark, card, muted, dayNames, dayShort)
          else if (_mode == WeekViewMode.grid)
            _buildGridView(context, sessions, lang, isDark, card, muted, dayShort)
          else
            _buildMonthView(context, sessions, lang, isDark, card, muted, dayShort),
        ],
      ),
    );
  }

  Widget _buildSearchView(
    BuildContext context,
    List<FsoSession> sessions,
    AppLanguage lang,
    bool isDark,
    Color card,
    Color muted,
    List<String> dayNames,
  ) {
    final q = widget.searchQuery.trim().toLowerCase();
    final filtered = sessions.where((s) {
      if (_searchTypeFilter != null && s.type != _searchTypeFilter) return false;
      if (q.isEmpty) return true;
      final rm = widget.store.rooms.where((r) => r.id == s.roomId).firstOrNull;
      final hay = [
        s.moduleFr,
        s.moduleEn ?? '',
        s.moduleAr,
        s.moduleCode,
        s.teacher,
        rm?.name ?? '',
        rm?.nameEn ?? '',
        rm?.nameAr ?? '',
        rm?.building ?? '',
      ].join(' ').toLowerCase();
      return hay.contains(q);
    }).toList();

    return Column(
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 240, maxWidth: 460),
              child: TextField(
                controller: _searchCtrl,
                onChanged: widget.onQueryChange,
                style: fsoBodyStyle(context, fontSize: 13.5, lang: lang),
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded, size: 18, color: muted),
                  hintText: tr(lang, 'Module, enseignant ou salle…', 'Module, instructor or room…', 'وحدة، أستاذ أو قاعة…'),
                  filled: true,
                  fillColor: card,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: isDark ? FsoPalette.darkElevated : FsoPalette.lightSegmentBg,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final tab in <(FsoSessionType?, String)>[
                    (null, tr(lang, 'Tous', 'All', 'الكل')),
                    (FsoSessionType.cours, tr(lang, 'Cours', 'Lecture', 'محاضرة')),
                    (FsoSessionType.td, tr(lang, 'TD', 'TD', 'أشغال موجهة')),
                    (FsoSessionType.tp, tr(lang, 'TP', 'TP', 'أشغال تطبيقية')),
                  ])
                    GestureDetector(
                      onTap: () => setState(() => _searchTypeFilter = tab.$1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                        decoration: BoxDecoration(
                          color: _searchTypeFilter == tab.$1
                              ? (isDark ? FsoPalette.darkActivePill : Colors.white)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tab.$2,
                          style: fsoBodyStyle(
                            context,
                            fontSize: 12,
                            fontWeight: _searchTypeFilter == tab.$1 ? FontWeight.w600 : FontWeight.w500,
                            lang: lang,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: filtered.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(36),
                  child: Center(
                    child: Text(
                      tr(lang, 'Aucune séance trouvée.', 'No sessions found.', 'لم يتم العثور على حصص.'),
                      style: fsoBodyStyle(context, fontSize: 13.5, color: muted, lang: lang),
                    ),
                  ),
                )
              : Column(
                  children: List.generate(filtered.length, (i) {
                    final s = filtered[i];
                    final rm = widget.store.rooms.where((r) => r.id == s.roomId).firstOrNull;
                    return Column(
                      children: [
                        if (i > 0) Divider(height: 1, color: Theme.of(context).dividerColor),
                        InkWell(
                          onTap: () => widget.onOpenSession(s),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${dayNames[s.dayIndex]} · ${formatFsoHour(s.startHour)}–${formatFsoHour(s.endHour)} · ${getSessionTypeLabel(s.type, lang)}',
                                        style: fsoMonoStyle(
                                          fontSize: 11.5,
                                          color: isDark ? FsoPalette.primaryDark : FsoPalette.primary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        getModuleLabel(s, lang),
                                        style: fsoDisplayStyle(context, fontSize: 14, fontWeight: FontWeight.w600, lang: lang),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${getRoomLabel(rm, lang)} · ${s.teacher}',
                                        style: fsoBodyStyle(context, fontSize: 12, color: muted, lang: lang),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(Icons.chevron_right_rounded, size: 18, color: muted),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
        ),
      ],
    );
  }

  Widget _buildDayView(
    BuildContext context,
    List<FsoSession> sessions,
    AppLanguage lang,
    bool isDark,
    Color card,
    Color muted,
    List<String> dayNames,
    List<String> dayShort,
  ) {
    final dayList = sessions.where((s) => s.dayIndex == _selectedDayIdx).toList()
      ..sort((a, b) => a.startHour.compareTo(b.startHour));

    return Column(
      children: [
        Row(
          children: List.generate(6, (idx) {
            final selected = _selectedDayIdx == idx;
            final cnt = sessions.where((s) => s.dayIndex == idx).length;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: idx < 5 ? 6 : 0),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _selectedDayIdx = idx),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      color: selected ? FsoPalette.primary : card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? FsoPalette.primary : Theme.of(context).dividerColor,
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          dayShort[idx],
                          style: fsoBodyStyle(
                            context,
                            fontSize: 11.5,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected ? Colors.white : null,
                            lang: lang,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$cnt',
                          style: fsoMonoStyle(
                            fontSize: 11,
                            color: selected ? Colors.white.withValues(alpha: 0.9) : muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onHorizontalDragEnd: (details) {
            final vx = details.primaryVelocity ?? 0;
            if (vx < -250) {
              setState(() => _selectedDayIdx = math.min(5, _selectedDayIdx + 1));
            } else if (vx > 250) {
              setState(() => _selectedDayIdx = math.max(0, _selectedDayIdx - 1));
            }
          },
          child: Container(
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withValues(alpha: 0.02) : FsoPalette.lightElevated,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(dayNames[_selectedDayIdx], style: fsoDisplayStyle(context, fontSize: 14, fontWeight: FontWeight.w600, lang: lang)),
                      Text('${dayList.length}', style: fsoMonoStyle(fontSize: 11.5, color: muted)),
                    ],
                  ),
                ),
                Divider(height: 1, color: Theme.of(context).dividerColor),
                if (dayList.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 38),
                    child: Text(
                      tr(lang, 'Aucune séance prévue.', 'No sessions scheduled.', 'لا توجد حصص مبرمجة.'),
                      style: fsoBodyStyle(context, fontSize: 13.5, color: muted, lang: lang),
                    ),
                  )
                else
                  ...List.generate(dayList.length, (i) {
                    final s = dayList[i];
                    final rm = widget.store.rooms.where((r) => r.id == s.roomId).firstOrNull;
                    final cancelled = s.status == FsoSessionStatus.cancelled;
                    return Column(
                      children: [
                        if (i > 0) Divider(height: 1, color: Theme.of(context).dividerColor),
                        InkWell(
                          onTap: () => widget.onOpenSession(s),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 50,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(formatFsoHour(s.startHour), style: fsoMonoStyle(fontSize: 12)),
                                      Text(formatFsoHour(s.endHour), style: fsoMonoStyle(fontSize: 11, fontWeight: FontWeight.w400, color: muted)),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Container(
                                  width: 3,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: _railColor(s),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        getModuleLabel(s, lang),
                                        style: fsoDisplayStyle(
                                          context,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: cancelled ? muted : null,
                                          decoration: cancelled ? TextDecoration.lineThrough : null,
                                          lang: lang,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${getRoomLabel(rm, lang)} · ${getSessionTypeLabel(s.type, lang)}',
                                        style: fsoBodyStyle(context, fontSize: 12, color: muted, lang: lang),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(Icons.chevron_right_rounded, size: 18, color: muted),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGridView(
    BuildContext context,
    List<FsoSession> sessions,
    AppLanguage lang,
    bool isDark,
    Color card,
    Color muted,
    List<String> dayShort,
  ) {
    const hours = [8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18];
    const hourHeight = 52.0;
    const colWidth = 114.0;
    final todayIdx = getTodayDayIndex();
    final nowHr = getCurrentHourFloat();
    final showNowLine = todayIdx >= 0 && nowHr >= 8 && nowHr <= 19;
    final nowTop = (nowHr - 8) * hourHeight;

    (Color bg, Color fg, Color accent) blockColors(FsoSession s) {
      if (s.status == FsoSessionStatus.cancelled) {
        return (
          isDark ? const Color(0xFF450A0A).withValues(alpha: 0.6) : const Color(0xFFFEF2F2),
          isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B),
          FsoPalette.redAccent,
        );
      }
      if (s.status == FsoSessionStatus.roomChanged) {
        return (
          isDark ? const Color(0xFF451A03).withValues(alpha: 0.55) : const Color(0xFFFFFBEB),
          isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E),
          FsoPalette.amberAccent,
        );
      }
      switch (s.type) {
        case FsoSessionType.cours:
          return (
            isDark ? const Color(0xFF1E3A5F).withValues(alpha: 0.65) : const Color(0xFFEFF6FF),
            isDark ? const Color(0xFF93C5FD) : const Color(0xFF1E40AF),
            FsoPalette.coursAccent,
          );
        case FsoSessionType.td:
          return (
            isDark ? const Color(0xFF064E3B).withValues(alpha: 0.5) : const Color(0xFFF0FDFA),
            isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0F766E),
            FsoPalette.tdAccent,
          );
        case FsoSessionType.tp:
          return (
            isDark ? const Color(0xFF4C1D95).withValues(alpha: 0.45) : const Color(0xFFF5F3FF),
            isDark ? const Color(0xFFDDD6FE) : const Color(0xFF5B21B6),
            FsoPalette.tpAccent,
          );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: 56 + colWidth * 6,
              child: Column(
                children: [
                  Container(
                    color: isDark ? Colors.white.withValues(alpha: 0.02) : FsoPalette.lightElevated,
                    child: Row(
                      children: [
                        const SizedBox(width: 56, height: 38),
                        for (int d = 0; d < 6; d++)
                          Container(
                            width: colWidth,
                            height: 38,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              border: Border(
                                left: BorderSide(color: Theme.of(context).dividerColor),
                              ),
                            ),
                            child: Text(
                              dayShort[d],
                              style: fsoBodyStyle(
                                context,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: d == todayIdx
                                    ? (isDark ? FsoPalette.primaryDark : FsoPalette.primary)
                                    : null,
                                lang: lang,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: Theme.of(context).dividerColor),
                  SizedBox(
                    height: hours.length * hourHeight,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 56,
                          child: Column(
                            children: [
                              for (final h in hours)
                                Container(
                                  height: hourHeight,
                                  alignment: Alignment.topRight,
                                  padding: const EdgeInsets.only(right: 8, top: 6),
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(color: Theme.of(context).dividerColor),
                                    ),
                                  ),
                                  child: Text(
                                    '${h.toString().padLeft(2, '0')}:00',
                                    style: fsoMonoStyle(fontSize: 10, fontWeight: FontWeight.w500, color: muted),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        for (int dayIdx = 0; dayIdx < 6; dayIdx++)
                          Container(
                            width: colWidth,
                            height: hours.length * hourHeight,
                            decoration: BoxDecoration(
                              border: Border(
                                left: BorderSide(color: Theme.of(context).dividerColor),
                              ),
                            ),
                            child: Stack(
                              children: [
                                Column(
                                  children: [
                                    for (final _ in hours)
                                      Container(
                                        height: hourHeight,
                                        decoration: BoxDecoration(
                                          border: Border(
                                            bottom: BorderSide(color: Theme.of(context).dividerColor),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                for (final s in sessions.where((e) => e.dayIndex == dayIdx))
                                  Builder(builder: (c) {
                                    final top = (s.startHour - 8) * hourHeight + 2;
                                    final h = math.max(40.0, (s.endHour - s.startHour) * hourHeight - 4);
                                    final colors = blockColors(s);
                                    final rm = widget.store.rooms.where((r) => r.id == s.roomId).firstOrNull;
                                    return Positioned(
                                      top: top,
                                      left: 3,
                                      right: 3,
                                      height: h,
                                      child: InkWell(
                                        onTap: () => widget.onOpenSession(s),
                                        borderRadius: BorderRadius.circular(8),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                                          decoration: BoxDecoration(
                                            color: colors.$1,
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border(
                                              left: BorderSide(color: colors.$3, width: 2.5),
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${formatFsoHour(s.startHour)} · ${getSessionTypeLabel(s.type, lang)}',
                                                style: fsoMonoStyle(fontSize: 9.5, color: colors.$2),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 2),
                                              Expanded(
                                                child: Text(
                                                  getModuleLabel(s, lang),
                                                  style: fsoBodyStyle(
                                                    context,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: colors.$2,
                                                    decoration: s.status == FsoSessionStatus.cancelled
                                                        ? TextDecoration.lineThrough
                                                        : null,
                                                    lang: lang,
                                                  ),
                                                  maxLines: 2,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              Text(
                                                getRoomLabel(rm, lang),
                                                style: fsoBodyStyle(
                                                  context,
                                                  fontSize: 9.5,
                                                  color: colors.$2.withValues(alpha: 0.8),
                                                  lang: lang,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                if (dayIdx == todayIdx && showNowLine)
                                  Positioned(
                                    top: nowTop - 4,
                                    left: 0,
                                    right: 0,
                                    child: IgnorePointer(
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: const BoxDecoration(
                                              color: FsoPalette.redAccent,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          Expanded(
                                            child: Container(
                                              height: 1.5,
                                              color: FsoPalette.redAccent,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [
            for (final item in [
              (FsoPalette.coursAccent, tr(lang, 'Cours', 'Lecture', 'محاضرة')),
              (FsoPalette.tdAccent, tr(lang, 'TD', 'TD', 'أشغال موجهة')),
              (FsoPalette.tpAccent, tr(lang, 'TP', 'TP', 'أشغال تطبيقية')),
              (FsoPalette.amberAccent, tr(lang, 'Salle modifiée', 'Room changed', 'تغيير القاعة')),
              (FsoPalette.redAccent, tr(lang, 'Annulée', 'Cancelled', 'ملغاة')),
            ])
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: item.$1, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  Text(item.$2, style: fsoBodyStyle(context, fontSize: 11, color: muted, lang: lang)),
                ],
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildMonthView(
    BuildContext context,
    List<FsoSession> sessions,
    AppLanguage lang,
    bool isDark,
    Color card,
    Color muted,
    List<String> dayShort,
  ) {
    final year = _calMonth.year;
    final month = _calMonth.month;
    final totalDays = DateTime(year, month + 1, 0).day;
    final leadingBlanks = DateTime(year, month, 1).weekday - 1; // 0=Mon..6=Sun

    final monthsFr = [
      'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
      'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'
    ];
    final monthLabel = '${monthsFr[month - 1]} $year';

    final selectedDt = DateTime(year, month, math.min(_selectedDateNum, totalDays));
    final selectedFsoDay = selectedDt.weekday == DateTime.sunday ? -1 : selectedDt.weekday - 1;
    final selectedDaySessions = selectedFsoDay < 0
        ? <FsoSession>[]
        : (sessions.where((s) => s.dayIndex == selectedFsoDay).toList()
          ..sort((a, b) => a.startHour.compareTo(b.startHour)));

    final calendarCard = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(monthLabel, style: fsoDisplayStyle(context, fontSize: 15, fontWeight: FontWeight.w600, lang: lang)),
              Row(
                children: [
                  TextButton(
                    onPressed: () {
                      final now = DateTime.now();
                      setState(() {
                        _calMonth = DateTime(now.year, now.month, 1);
                        _selectedDateNum = now.day;
                      });
                    },
                    child: Text(tr(lang, 'Aujourd’hui', 'Today', 'اليوم'), style: const TextStyle(fontSize: 12)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded, size: 20),
                    onPressed: () => setState(() {
                      _calMonth = DateTime(year, month - 1, 1);
                      _selectedDateNum = 1;
                    }),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded, size: 20),
                    onPressed: () => setState(() {
                      _calMonth = DateTime(year, month + 1, 1);
                      _selectedDateNum = 1;
                    }),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final d in dayShort)
                Expanded(
                  child: Center(
                    child: Text(d, style: fsoBodyStyle(context, fontSize: 11, color: muted, lang: lang)),
                  ),
                ),
              Expanded(
                child: Center(
                  child: Text(tr(lang, 'Dim', 'Sun', 'أحد'), style: fsoBodyStyle(context, fontSize: 11, color: muted, lang: lang)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: leadingBlanks + totalDays,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1.05,
            ),
            itemBuilder: (c, idx) {
              if (idx < leadingBlanks) return const SizedBox.shrink();
              final dayNum = idx - leadingBlanks + 1;
              final dt = DateTime(year, month, dayNum);
              final fsoDay = dt.weekday == DateTime.sunday ? -1 : dt.weekday - 1;
              final cnt = fsoDay >= 0 ? sessions.where((s) => s.dayIndex == fsoDay).length : 0;
              final sel = _selectedDateNum == dayNum;

              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => setState(() => _selectedDateNum = dayNum),
                child: Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: sel ? FsoPalette.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$dayNum',
                        style: fsoMonoStyle(
                          fontSize: 12,
                          color: sel ? Colors.white : (isDark ? Colors.white : FsoPalette.textPrimaryLight),
                        ),
                      ),
                      if (cnt > 0) ...[
                        const SizedBox(height: 3),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(
                            math.min(3, cnt),
                            (_) => Container(
                              width: 4,
                              height: 4,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: BoxDecoration(
                                color: sel ? Colors.white : FsoPalette.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );

    final agendaCard = Container(
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.02) : FsoPalette.lightElevated,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Text(
              '$_selectedDateNum $monthLabel',
              style: fsoDisplayStyle(context, fontSize: 14, fontWeight: FontWeight.w600, lang: lang),
            ),
          ),
          Divider(height: 1, color: Theme.of(context).dividerColor),
          if (selectedDaySessions.isEmpty)
            Padding(
              padding: const EdgeInsets.all(28),
              child: Text(
                tr(lang, 'Aucune séance prévue.', 'No sessions scheduled.', 'لا توجد حصص مبرمجة.'),
                textAlign: TextAlign.center,
                style: fsoBodyStyle(context, fontSize: 12.5, color: muted, lang: lang),
              ),
            )
          else
            ...selectedDaySessions.map((s) {
              final rm = widget.store.rooms.where((r) => r.id == s.roomId).firstOrNull;
              return InkWell(
                onTap: () => widget.onOpenSession(s),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  child: Row(
                    children: [
                      Container(
                        width: 3,
                        height: 30,
                        decoration: BoxDecoration(
                          color: _railColor(s),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${formatFsoHour(s.startHour)}–${formatFsoHour(s.endHour)} · ${getSessionTypeLabel(s.type, lang)}',
                              style: fsoMonoStyle(fontSize: 11, color: muted),
                            ),
                            Text(
                              getModuleLabel(s, lang),
                              style: fsoDisplayStyle(context, fontSize: 12.5, fontWeight: FontWeight.w600, lang: lang),
                            ),
                            Text(
                              getRoomLabel(rm, lang),
                              style: fsoBodyStyle(context, fontSize: 11, color: muted, lang: lang),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );

    if (MediaQuery.sizeOf(context).width >= 900) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: calendarCard),
          const SizedBox(width: 16),
          Expanded(child: agendaCard),
        ],
      );
    }
    return Column(children: [calendarCard, const SizedBox(height: 14), agendaCard]);
  }
}

// ============================================================================
// 13. ALERTS & ANNOUNCEMENTS VIEW
// ============================================================================

class AlertsView extends StatefulWidget {
  final FsoStore store;
  final ValueChanged<FsoSession> onOpenSession;

  const AlertsView({super.key, required this.store, required this.onOpenSession});

  @override
  State<AlertsView> createState() => _AlertsViewState();
}

class _AlertsViewState extends State<AlertsView> {
  String? _expandedId;

  @override
  void initState() {
    super.initState();
    _expandedId = widget.store.alerts.firstOrNull?.id;
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.store.prefs.language;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = isDark ? FsoPalette.darkCard : FsoPalette.lightCard;
    final muted = isDark ? FsoPalette.textMutedDark : FsoPalette.textMutedLight;
    final alerts = widget.store.alerts;
    final topPad = MediaQuery.sizeOf(context).width >= 900 ? 0.0 : MediaQuery.paddingOf(context).top + 14;

    return Padding(
      padding: EdgeInsets.only(top: topPad),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.end,
                runSpacing: 10,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(lang, 'Alertes & annonces', 'Alerts & Notices', 'التنبيهات والإعلانات'),
                        style: fsoDisplayStyle(context, fontSize: 26, lang: lang),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr(lang, 'Changements de salles, annulations et avis de la scolarité.', 'Room changes, cancellations and administration updates.', 'تغييرات القاعات، الحصص الملغاة وإعلانات الإدارة.'),
                        style: fsoBodyStyle(context, fontSize: 12, color: muted, lang: lang),
                      ),
                    ],
                  ),
                  if (alerts.any((a) => !a.read))
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        side: BorderSide(color: Theme.of(context).dividerColor),
                      ),
                      onPressed: widget.store.markAllAlertsRead,
                      icon: Icon(Icons.done_all_rounded, size: 15, color: isDark ? FsoPalette.primaryDark : FsoPalette.primary),
                      label: Text(
                        tr(lang, 'Tout marquer lu', 'Mark all read', 'تحديد الكل كمقروء'),
                        style: fsoBodyStyle(context, fontSize: 12, fontWeight: FontWeight.w600, lang: lang),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: alerts.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(42),
                        child: Center(
                          child: Text(
                            tr(lang, 'Aucune alerte récente.', 'No recent alerts.', 'لا توجد تنبيهات حالياً.'),
                            style: fsoBodyStyle(context, fontSize: 13.5, color: muted, lang: lang),
                          ),
                        ),
                      )
                    : Column(
                        children: List.generate(alerts.length, (i) {
                          final al = alerts[i];
                          final expanded = _expandedId == al.id;
                          final linked = al.sessionId != null
                              ? widget.store.localSessions.where((s) => s.id == al.sessionId).firstOrNull
                              : null;

                          final kindColor = al.kind == 'cancelled'
                              ? FsoPalette.redAccent
                              : al.kind == 'room_changed'
                                  ? FsoPalette.amberText
                                  : al.kind == 'restored'
                                      ? FsoPalette.tdAccent
                                      : (isDark ? FsoPalette.primaryDark : FsoPalette.primary);

                          final kindLabel = al.kind == 'cancelled'
                              ? tr(lang, 'Annulée', 'Cancelled', 'ملغاة')
                              : al.kind == 'room_changed'
                                  ? tr(lang, 'Salle modifiée', 'Room changed', 'تغيير القاعة')
                                  : al.kind == 'restored'
                                      ? tr(lang, 'Rétablie', 'Restored', 'مستأنفة')
                                      : tr(lang, 'Information', 'Notice', 'إعلان');

                          return Column(
                            children: [
                              if (i > 0) Divider(height: 1, color: Theme.of(context).dividerColor),
                              Container(
                                color: !al.read
                                    ? (isDark ? Colors.white.withValues(alpha: 0.025) : FsoPalette.lightElevated)
                                    : null,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    InkWell(
                                      onTap: () => setState(() => _expandedId = expanded ? null : al.id),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 8,
                                              height: 8,
                                              decoration: BoxDecoration(
                                                color: !al.read ? FsoPalette.primary : Colors.transparent,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    getAlertTitle(al, lang),
                                                    style: fsoDisplayStyle(context, fontSize: 14, fontWeight: FontWeight.w600, lang: lang),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Row(
                                                    children: [
                                                      Text(kindLabel, style: fsoBodyStyle(context, fontSize: 11, fontWeight: FontWeight.w600, color: kindColor, lang: lang)),
                                                      Text(' · ', style: TextStyle(color: muted)),
                                                      Text(al.timestamp, style: fsoMonoStyle(fontSize: 11, color: muted)),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                            AnimatedRotation(
                                              turns: expanded ? 0.5 : 0.0,
                                              duration: const Duration(milliseconds: 160),
                                              child: Icon(Icons.keyboard_arrow_down_rounded, color: muted),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    if (expanded)
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(36, 0, 16, 16),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              getAlertDetail(al, lang),
                                              style: fsoBodyStyle(context, fontSize: 12.5, height: 1.5, lang: lang),
                                            ),
                                            if (linked != null) ...[
                                              const SizedBox(height: 8),
                                              InkWell(
                                                onTap: () => widget.onOpenSession(linked),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Text(
                                                      tr(lang, 'Voir la séance', 'View session', 'عرض الحصة'),
                                                      style: fsoBodyStyle(
                                                        context,
                                                        fontSize: 12.5,
                                                        fontWeight: FontWeight.w700,
                                                        color: isDark ? FsoPalette.primaryDark : FsoPalette.primary,
                                                        lang: lang,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Icon(Icons.north_east_rounded, size: 14, color: isDark ? FsoPalette.primaryDark : FsoPalette.primary),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// 14. STUDENT PROFILE VIEW (WITH ZERO VISIBLE ADMIN CLUES & SECRET 5-TAP/HOLD)
// ============================================================================

class ProfileView extends StatefulWidget {
  final FsoStore store;
  final VoidCallback onOpenAdmin;

  const ProfileView({super.key, required this.store, required this.onOpenAdmin});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  int _tapCount = 0;
  Timer? _tapTimer;

  @override
  void dispose() {
    _tapTimer?.cancel();
    super.dispose();
  }

  void _handleSecretTap() {
    _tapCount++;
    _tapTimer?.cancel();
    if (_tapCount >= 5) {
      _tapCount = 0;
      HapticFeedback.lightImpact();
      widget.onOpenAdmin();
      return;
    }
    _tapTimer = Timer(const Duration(milliseconds: 2400), () {
      _tapCount = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.store.prefs.language;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = isDark ? FsoPalette.darkCard : FsoPalette.lightCard;
    final muted = isDark ? FsoPalette.textMutedDark : FsoPalette.textMutedLight;
    final filInfo = widget.store.filieres.where((f) => f.code == widget.store.prefs.filiere).firstOrNull;
    final active = widget.store.studentSessions.where((s) => s.status != FsoSessionStatus.cancelled).toList();
    final weeklyHours = active.fold<double>(0, (acc, s) => acc + (s.endHour - s.startHour));
    final remindersCount = active.where((s) => s.reminderEnabled).length;

    final moduleMap = <String, ({String code, String fr, String? en, String ar, String teacher, Set<FsoSessionType> types})>{};
    for (final s in active) {
      final ex = moduleMap[s.moduleCode];
      if (ex != null) {
        ex.types.add(s.type);
      } else {
        moduleMap[s.moduleCode] = (
          code: s.moduleCode,
          fr: s.moduleFr,
          en: s.moduleEn,
          ar: s.moduleAr,
          teacher: s.teacher,
          types: {s.type},
        );
      }
    }
    final modules = moduleMap.values.toList();
    final topPad = MediaQuery.sizeOf(context).width >= 900 ? 0.0 : MediaQuery.paddingOf(context).top + 14;

    return Padding(
      padding: EdgeInsets.only(top: topPad),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr(lang, 'Mon profil universitaire', 'My academic profile', 'ملفي الجامعي'), style: fsoDisplayStyle(context, fontSize: 26, lang: lang)),
                        const SizedBox(height: 3),
                        Text(
                          '${widget.store.prefs.filiere} · ${widget.store.prefs.semestre} · ${widget.store.prefs.groupe}',
                          style: fsoMonoStyle(fontSize: 12, color: muted),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      side: BorderSide(color: Theme.of(context).dividerColor),
                    ),
                    onPressed: widget.store.reopenOnboarding,
                    icon: Icon(Icons.edit_outlined, size: 15, color: isDark ? FsoPalette.primaryDark : FsoPalette.primary),
                    label: Text(tr(lang, 'Modifier', 'Edit', 'تعديل'), style: fsoBodyStyle(context, fontSize: 12, fontWeight: FontWeight.w600, lang: lang)),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Unified Academic Identity & Ledger Card
              Container(
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          GestureDetector(
                            onLongPress: () {
                              HapticFeedback.mediumImpact();
                              widget.onOpenAdmin();
                            },
                            child: const FsoCrestMark(size: 56),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  filInfo != null ? getFiliereLabel(filInfo, lang) : widget.store.prefs.filiere,
                                  style: fsoDisplayStyle(context, fontSize: 15, fontWeight: FontWeight.w600, lang: lang),
                                ),
                                if (filInfo != null) ...[
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      Icon(Icons.account_balance_outlined, size: 14, color: muted),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          getFiliereDeptLabel(filInfo, lang),
                                          style: fsoBodyStyle(context, fontSize: 12, color: muted, lang: lang),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: Theme.of(context).dividerColor),
                    IntrinsicHeight(
                      child: Row(
                        children: [
                          _LedgerCell(label: tr(lang, 'Filière', 'Program', 'المسلك'), value: widget.store.prefs.filiere),
                          VerticalDivider(width: 1, color: Theme.of(context).dividerColor),
                          _LedgerCell(label: tr(lang, 'Semestre', 'Semester', 'الفصل'), value: widget.store.prefs.semestre, mono: true),
                          VerticalDivider(width: 1, color: Theme.of(context).dividerColor),
                          _LedgerCell(label: tr(lang, 'Groupe', 'Group', 'الفوج'), value: widget.store.prefs.groupe, mono: true),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: Theme.of(context).dividerColor),
                    Container(
                      color: isDark ? Colors.white.withValues(alpha: 0.02) : FsoPalette.lightElevated,
                      child: IntrinsicHeight(
                        child: Row(
                          children: [
                            _LedgerCell(label: tr(lang, 'Heures / semaine', 'Hours / week', 'الساعات الأسبوعية'), value: '${weeklyHours.toStringAsFixed(weeklyHours % 1 == 0 ? 0 : 1)}h', mono: true),
                            VerticalDivider(width: 1, color: Theme.of(context).dividerColor),
                            _LedgerCell(label: tr(lang, 'Modules', 'Modules', 'الوحدات'), value: '${modules.length}', mono: true),
                            VerticalDivider(width: 1, color: Theme.of(context).dividerColor),
                            _LedgerCell(label: tr(lang, 'Rappels actifs', 'Active reminders', 'تذكيرات مفعلة'), value: '$remindersCount', mono: true),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(tr(lang, 'Mes modules du semestre', 'Semester modules', 'وحدات الفصل الدراسي'), style: fsoDisplayStyle(context, fontSize: 16, fontWeight: FontWeight.w600, lang: lang)),
                  Text('${modules.length}', style: fsoMonoStyle(fontSize: 12, color: muted)),
                ],
              ),
              const SizedBox(height: 10),

              Container(
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Column(
                  children: List.generate(modules.length, (i) {
                    final m = modules[i];
                    final title = lang == AppLanguage.ar ? m.ar : (lang == AppLanguage.en ? (m.en ?? m.fr) : m.fr);
                    return Column(
                      children: [
                        if (i > 0) Divider(height: 1, color: Theme.of(context).dividerColor),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(title, style: fsoDisplayStyle(context, fontSize: 14, fontWeight: FontWeight.w600, lang: lang)),
                                    const SizedBox(height: 2),
                                    Text(m.teacher, style: fsoBodyStyle(context, fontSize: 12, color: muted, lang: lang)),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(m.code, style: fsoMonoStyle(fontSize: 11.5, color: isDark ? FsoPalette.primaryDark : FsoPalette.primary)),
                                  const SizedBox(height: 2),
                                  Text(
                                    m.types.map((tp) => getSessionTypeLabel(tp, lang)).join(' · '),
                                    style: fsoBodyStyle(context, fontSize: 11, color: muted, lang: lang),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),

              const SizedBox(height: 18),

              // Institutional Footer (Silent 5-tap / long-press Administration access — zero visual clue)
              Center(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _handleSecretTap,
                  onLongPress: () {
                    HapticFeedback.mediumImpact();
                    widget.onOpenAdmin();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    child: Text(
                      'FSO Oujda',
                      style: fsoBodyStyle(context, fontSize: 11.5, color: muted),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LedgerCell extends StatelessWidget {
  final String label;
  final String value;
  final bool mono;
  const _LedgerCell({required this.label, required this.value, this.mono = false});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? FsoPalette.textMutedDark : FsoPalette.textMutedLight;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: fsoBodyStyle(context, fontSize: 11, color: muted), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 3),
            Text(
              value,
              style: mono
                  ? fsoMonoStyle(fontSize: 15)
                  : fsoDisplayStyle(context, fontSize: 14.5, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// 15. SETTINGS & SUPPORT VIEW (7 COLLAPSIBLE SECTIONS + FAQ + REVIEW + CONTACT)
// ============================================================================

class SettingsView extends StatefulWidget {
  final FsoStore store;
  const SettingsView({super.key, required this.store});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  String? _openSection;
  String? _openFaqId;
  int _rating = 5;
  String _feedbackTopic = 'design';
  final _feedbackCtrl = TextEditingController();
  bool _feedbackSent = false;
  final _subjectCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();

  @override
  void dispose() {
    _feedbackCtrl.dispose();
    _subjectCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  void _toggle(String sec) => setState(() => _openSection = _openSection == sec ? null : sec);

  @override
  Widget build(BuildContext context) {
    final lang = widget.store.prefs.language;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = isDark ? FsoPalette.darkCard : FsoPalette.lightCard;
    final muted = isDark ? FsoPalette.textMutedDark : FsoPalette.textMutedLight;
    final topPad = MediaQuery.sizeOf(context).width >= 900 ? 0.0 : MediaQuery.paddingOf(context).top + 14;

    final themeSummary = widget.store.prefs.theme == ThemePreference.light
        ? tr(lang, 'Clair', 'Light', 'فاتح')
        : widget.store.prefs.theme == ThemePreference.dark
            ? tr(lang, 'Sombre', 'Dark', 'داكن')
            : tr(lang, 'Système (Auto)', 'System (Auto)', 'تلقائي (النظام)');

    const faqItems = [
      (
        'faq_profile',
        'Comment changer ma filière, mon semestre ou mon groupe ?',
        'How do I change my program, semester, or group?',
        'كيف أغيّر المسلك أو الفصل أو الفوج؟',
        'Ouvrez l’onglet Profil puis appuyez sur « Modifier » pour sélectionner un autre parcours universitaire à tout moment.',
        'Open the Profile tab and tap "Edit" to switch to another program, semester, or group anytime.',
        'افتح تبويب ملفي ثم اضغط على « تعديل » لاختيار مسلك أو فصل أو فوج جديد في أي وقت.',
      ),
      (
        'faq_offline',
        'L’application fonctionne-t-elle sans connexion Internet ?',
        'Does the app work offline without an internet connection?',
        'هل يعمل التطبيق بدون اتصال بالإنترنت؟',
        'Oui. Une fois votre parcours chargé, vos séances et salles restent accessibles hors ligne dans les amphithéâtres.',
        'Yes. Once your schedule is loaded, all your sessions and rooms remain available offline inside lecture halls.',
        'نعم، بعد تحميل جدولك، تبقى جميع الحصص والقاعات متاحة للتصفح حتى بدون شبكة داخل المدرجات.',
      ),
      (
        'faq_reminders',
        'Comment activer les rappels avant mes séances ?',
        'How do I enable reminders before my classes?',
        'كيف أفعّل التذكير التلقائي قبل الحصص؟',
        'Appuyez sur une séance pour ouvrir sa fiche et activez « Rappel automatique ». Vous pouvez choisir le délai (5, 15 ou 30 min) dans Rappels de cours.',
        'Tap any session to open its details and toggle "Automatic reminder". You can set the lead time (5, 15, or 30 min) under Class reminders.',
        'اضغط على أي حصة لفتح بطاقتها ثم فعّل « تذكير تلقائي ». يمكنك ضبط التوقيت (5 أو 15 أو 30 دقيقة) من إعداد تذكير الحصص.',
      ),
      (
        'faq_export',
        'Comment exporter mon emploi du temps sur mon téléphone ?',
        'How can I export my timetable to my phone?',
        'كيف أصدّر جدول الحصص إلى هاتفي؟',
        'Dans l’onglet Planning, utilisez le bouton « .ics » pour l’ajouter à votre calendrier.',
        'In the Schedule tab, tap ".ics" to add it to your phone calendar.',
        'في تبويب الجدول، استعمل زر « .ics » لإضافة الحصص إلى تقويم الهاتف.',
      ),
      (
        'faq_changes',
        'Où voir les changements de salle ou cours annulés ?',
        'Where can I see room changes or cancelled classes?',
        'أين تظهر تغييرات القاعات أو الحصص الملغاة؟',
        'Toutes les annonces de la scolarité figurent dans l’onglet Alertes et sont signalées directement sur les séances concernées.',
        'All administration notices appear in the Alerts tab and are highlighted directly on the affected sessions.',
        'تظهر جميع مستجدات الإدارة في تبويب التنبيهات ويتم تمييزها مباشرة داخل الحصص المعنية.',
      ),
    ];

    return Padding(
      padding: EdgeInsets.only(top: topPad),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr(lang, 'Paramètres', 'Settings', 'الإعدادات'), style: fsoDisplayStyle(context, fontSize: 26, lang: lang)),
              const SizedBox(height: 3),
              Text(tr(lang, 'Préférences, synchronisation et assistance', 'Preferences, sync, and support', 'التفضيلات، المزامنة والدعم الفني'), style: fsoBodyStyle(context, fontSize: 12, color: muted, lang: lang)),
              const SizedBox(height: 20),

              Text(tr(lang, 'Préférences', 'Preferences', 'التفضيلات').toUpperCase(), style: fsoBodyStyle(context, fontSize: 11, fontWeight: FontWeight.w600, color: muted, lang: lang)),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Column(
                  children: [
                    _AccordionSection(
                      icon: Icons.notifications_none_rounded,
                      title: tr(lang, 'Rappels de cours', 'Class reminders', 'تذكير الحصص'),
                      subtitle: tr(lang, '${widget.store.prefs.reminderMinutes} min avant le début', '${widget.store.prefs.reminderMinutes} min before start', 'قبل بـ ${widget.store.prefs.reminderMinutes} دقيقة'),
                      isOpen: _openSection == 'reminder',
                      onTap: () => _toggle('reminder'),
                      body: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tr(lang, 'Choisissez combien de temps avant une séance recevoir votre notification.', 'Choose how early before a session to trigger your reminder.', 'اختر المدة الزمنية للتذكير قبل بداية كل حصة مفعلة.'), style: fsoBodyStyle(context, fontSize: 12, color: muted, lang: lang)),
                          const SizedBox(height: 10),
                          _SegmentedStrip<int>(
                            current: widget.store.prefs.reminderMinutes,
                            items: const [(5, '5 min'), (15, '15 min'), (30, '30 min')],
                            onChanged: (v) => widget.store.updatePrefs(reminderMinutes: v),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: Theme.of(context).dividerColor),
                    _AccordionSection(
                      icon: Icons.palette_outlined,
                      title: tr(lang, 'Apparence & thème', 'Display & theme', 'المظهر والسمة'),
                      subtitle: themeSummary,
                      isOpen: _openSection == 'appearance',
                      onTap: () => _toggle('appearance'),
                      body: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tr(lang, 'Adaptez le mode d’affichage ou laissez l’application suivre les réglages de votre appareil.', 'Pick light or dark appearance, or follow your device system theme automatically.', 'اختر الوضع الفاتح أو الداكن، أو اتركه يتبع إعدادات جهازك تلقائياً.'), style: fsoBodyStyle(context, fontSize: 12, color: muted, lang: lang)),
                          const SizedBox(height: 10),
                          _SegmentedStrip<ThemePreference>(
                            current: widget.store.prefs.theme,
                            items: [
                              (ThemePreference.light, tr(lang, 'Clair', 'Light', 'فاتح')),
                              (ThemePreference.dark, tr(lang, 'Sombre', 'Dark', 'داكن')),
                              (ThemePreference.auto, tr(lang, 'Auto', 'Auto', 'تلقائي')),
                            ],
                            onChanged: (v) => widget.store.updatePrefs(theme: v),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: Theme.of(context).dividerColor),
                    _AccordionSection(
                      icon: Icons.sync_rounded,
                      title: tr(lang, 'Synchronisation des horaires', 'Schedule sync', 'مزامنة الجداول'),
                      subtitle: '${widget.store.lastSyncAt}${widget.store.pendingServerDiffs > 0 ? ' · +${widget.store.pendingServerDiffs}' : ''}',
                      isOpen: _openSection == 'sync',
                      onTap: () => _toggle('sync'),
                      body: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${tr(lang, 'Actualisé le', 'Updated on', 'آخر تحديث')} ${widget.store.lastSyncAt}', style: fsoBodyStyle(context, fontSize: 12, color: muted, lang: lang)),
                                const SizedBox(height: 2),
                                Text(
                                  widget.store.pendingServerDiffs > 0
                                      ? tr(lang, '${widget.store.pendingServerDiffs} mise(s) à jour en attente de la scolarité.', '${widget.store.pendingServerDiffs} schedule update(s) ready to sync.', '${widget.store.pendingServerDiffs} تحديثات جديدة متوفرة من الإدارة.')
                                      : tr(lang, 'Votre emploi du temps local est à jour.', 'Your local timetable is up to date.', 'جدولك المحلي محدث بالكامل.'),
                                  style: fsoBodyStyle(context, fontSize: 12, lang: lang),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: FsoPalette.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            onPressed: widget.store.syncNow,
                            child: Text(tr(lang, 'Actualiser', 'Refresh', 'تحديث'), style: const TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              Text(tr(lang, 'Assistance & Informations', 'Support & Information', 'الدعم والمعلومات').toUpperCase(), style: fsoBodyStyle(context, fontSize: 11, fontWeight: FontWeight.w600, color: muted, lang: lang)),
              const SizedBox(height: 8),

              Container(
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Column(
                  children: [
                    _AccordionSection(
                      icon: Icons.help_outline_rounded,
                      title: tr(lang, 'Centre d’aide (FAQ)', 'Help Center (FAQ)', 'مركز المساعدة (الأسئلة الشائعة)'),
                      subtitle: tr(lang, 'Réponses aux questions courantes', 'Answers to common questions', 'إجابات عن الاستفسارات المتكررة'),
                      isOpen: _openSection == 'faq',
                      onTap: () => _toggle('faq'),
                      bodyPadding: EdgeInsets.zero,
                      body: Column(
                        children: [
                          for (int i = 0; i < faqItems.length; i++) ...[
                            if (i > 0) Divider(height: 1, color: Theme.of(context).dividerColor),
                            InkWell(
                              onTap: () => setState(() => _openFaqId = _openFaqId == faqItems[i].$1 ? null : faqItems[i].$1),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            tr(lang, faqItems[i].$2, faqItems[i].$3, faqItems[i].$4),
                                            style: fsoBodyStyle(context, fontSize: 12.5, fontWeight: FontWeight.w600, lang: lang),
                                          ),
                                        ),
                                        Icon(
                                          _openFaqId == faqItems[i].$1 ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                                          size: 18,
                                          color: muted,
                                        ),
                                      ],
                                    ),
                                    if (_openFaqId == faqItems[i].$1) ...[
                                      const SizedBox(height: 8),
                                      Text(
                                        tr(lang, faqItems[i].$5, faqItems[i].$6, faqItems[i].$7),
                                        style: fsoBodyStyle(context, fontSize: 12, color: muted, height: 1.5, lang: lang),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Divider(height: 1, color: Theme.of(context).dividerColor),
                    _AccordionSection(
                      icon: Icons.star_outline_rounded,
                      title: tr(lang, 'Évaluer l’application', 'Rate & review app', 'تقييم التطبيق والمقترحات'),
                      subtitle: tr(lang, 'Partager un avis ou une suggestion', 'Share feedback or a suggestion', 'شاركنا رأيك أو اقتراحك'),
                      isOpen: _openSection == 'feedback',
                      onTap: () => _toggle('feedback'),
                      body: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(tr(lang, 'Votre note', 'Your rating', 'تقييمك العام'), style: fsoBodyStyle(context, fontSize: 12.5, fontWeight: FontWeight.w600, lang: lang)),
                              Row(
                                children: List.generate(5, (idx) {
                                  final star = idx + 1;
                                  return IconButton(
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => setState(() {
                                      _rating = star;
                                      _feedbackSent = false;
                                    }),
                                    icon: Icon(
                                      star <= _rating ? Icons.star_rounded : Icons.star_border_rounded,
                                      color: star <= _rating ? const Color(0xFFF59E0B) : muted,
                                      size: 22,
                                    ),
                                  );
                                }),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              for (final cat in [
                                ('design', tr(lang, 'Design', 'Design', 'التصميم')),
                                ('schedule', tr(lang, 'Horaires', 'Schedule', 'الجداول')),
                                ('idea', tr(lang, 'Idée', 'Idea', 'فكرة')),
                                ('bug', tr(lang, 'Problème', 'Issue', 'خلل')),
                              ])
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 2),
                                    child: InkWell(
                                      onTap: () => setState(() => _feedbackTopic = cat.$1),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(vertical: 7),
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: _feedbackTopic == cat.$1 ? FsoPalette.primary : card,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: _feedbackTopic == cat.$1 ? FsoPalette.primary : Theme.of(context).dividerColor,
                                          ),
                                        ),
                                        child: Text(
                                          cat.$2,
                                          style: fsoBodyStyle(
                                            context,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: _feedbackTopic == cat.$1 ? Colors.white : null,
                                            lang: lang,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _feedbackCtrl,
                            maxLines: 3,
                            style: fsoBodyStyle(context, fontSize: 12.5, lang: lang),
                            decoration: InputDecoration(
                              hintText: tr(lang, 'Partagez votre avis ou ce que vous aimeriez améliorer…', 'Share your review or what you would like to improve…', 'اكتب رأيك أو ما تود إضافته…'),
                              filled: true,
                              fillColor: card,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                          const SizedBox(height: 10),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: FsoPalette.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () {
                              widget.store.saveUserFeedback(_rating, _feedbackTopic, _feedbackCtrl.text.trim());
                              _feedbackCtrl.clear();
                              setState(() => _feedbackSent = true);
                            },
                            icon: Icon(_feedbackSent ? Icons.check_circle_outline_rounded : Icons.send_rounded, size: 16),
                            label: Text(
                              _feedbackSent
                                  ? tr(lang, 'Avis enregistré', 'Review saved', 'تم إرسال الرأي')
                                  : tr(lang, 'Envoyer mon avis', 'Submit review', 'إرسال التقييم'),
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: Theme.of(context).dividerColor),
                    _AccordionSection(
                      icon: Icons.mail_outline_rounded,
                      title: tr(lang, 'Assistance technique', 'Technical support', 'الدعم التقني والتواصل'),
                      subtitle: tr(lang, 'Écrire directement aux développeurs', 'Contact the development team', 'مراسلة فريق تطوير التطبيق'),
                      isOpen: _openSection == 'contact',
                      onTap: () => _toggle('contact'),
                      body: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: card,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Theme.of(context).dividerColor),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('contact@ump-fso.app', style: fsoMonoStyle(fontSize: 12, color: isDark ? FsoPalette.primaryDark : FsoPalette.primary)),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(Icons.copy_rounded, size: 16, color: muted),
                                  onPressed: () {
                                    Clipboard.setData(const ClipboardData(text: 'contact@ump-fso.app'));
                                    widget.store.showToast(tr(lang, 'E-mail copié', 'Email copied', 'تم نسخ البريد'), 'info');
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _subjectCtrl,
                            decoration: InputDecoration(
                              hintText: tr(lang, 'Sujet', 'Subject', 'الموضوع'),
                              filled: true,
                              fillColor: card,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _messageCtrl,
                            maxLines: 3,
                            decoration: InputDecoration(
                              hintText: tr(lang, 'Votre message à l’équipe…', 'Your message to the team…', 'اكتب رسالتك…'),
                              filled: true,
                              fillColor: card,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                          const SizedBox(height: 10),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: FsoPalette.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () {
                              if (_messageCtrl.text.trim().isEmpty) return;
                              Clipboard.setData(ClipboardData(text: 'To: contact@ump-fso.app\nSubject: ${_subjectCtrl.text}\n\n${_messageCtrl.text}'));
                              _subjectCtrl.clear();
                              _messageCtrl.clear();
                              widget.store.showToast(tr(lang, 'Message prêt et copié pour envoi à contact@ump-fso.app.', 'Message copied for contact@ump-fso.app.', 'تم تجهيز الرسالة ونسخها.'), 'success');
                            },
                            icon: const Icon(Icons.send_rounded, size: 16),
                            label: Text(tr(lang, 'Envoyer le message', 'Send message', 'إرسال الرسالة'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: Theme.of(context).dividerColor),
                    _AccordionSection(
                      icon: Icons.info_outline_rounded,
                      title: tr(lang, 'Confidentialité & données', 'Privacy & data', 'الخصوصية وحفظ البيانات'),
                      subtitle: tr(lang, 'Stockage local sans suivi ni compte', 'Local-only storage with zero tracking', 'حفظ محلي على جهازك بدون تتبع'),
                      isOpen: _openSection == 'about',
                      onTap: () => _toggle('about'),
                      body: Text(
                        tr(
                          lang,
                          'Votre parcours académique (filière, semestre, groupe), vos préférences d’affichage et vos rappels sont enregistrés localement sur votre appareil, sans création de compte ni collecte de données personnelles.',
                          'Your academic track (program, semester, group), display preferences, and reminders are saved locally on your device with no account required and zero personal data collection.',
                          'يتم حفظ اختياراتك الدراسية (المسلك، الفصل، الفوج) وإعدادات المظهر والتذكيرات محلياً على جهازك فقط دون الحاجة إلى إنشاء حساب أو جمع أي بيانات شخصية.',
                        ),
                        style: fsoBodyStyle(context, fontSize: 12.5, color: muted, height: 1.5, lang: lang),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccordionSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isOpen;
  final VoidCallback onTap;
  final Widget body;
  final EdgeInsetsGeometry bodyPadding;

  const _AccordionSection({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isOpen,
    required this.onTap,
    required this.body,
    this.bodyPadding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? FsoPalette.textMutedDark : FsoPalette.textMutedLight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: [
                Icon(icon, size: 18, color: muted),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: fsoBodyStyle(context, fontSize: 14, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 1),
                      Text(subtitle, style: fsoBodyStyle(context, fontSize: 12, color: muted)),
                    ],
                  ),
                ),
                AnimatedRotation(
                  turns: isOpen ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 160),
                  child: Icon(Icons.keyboard_arrow_down_rounded, color: muted),
                ),
              ],
            ),
          ),
        ),
        if (isOpen)
          Container(
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.02) : FsoPalette.lightElevated,
              border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
            ),
            padding: bodyPadding,
            child: body,
          ),
      ],
    );
  }
}

class _SegmentedStrip<T> extends StatelessWidget {
  final T current;
  final List<(T, String)> items;
  final ValueChanged<T> onChanged;
  const _SegmentedStrip({required this.current, required this.items, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isDark ? FsoPalette.darkElevated : FsoPalette.lightSegmentBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(item.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: current == item.$1
                        ? (isDark ? FsoPalette.darkActivePill : Colors.white)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    item.$2,
                    style: fsoBodyStyle(
                      context,
                      fontSize: 12,
                      fontWeight: current == item.$1 ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================================
// 16. SESSION DETAIL MODAL SHEET (BLENDED PHOTO + INTERACTIVE CAMPUS MAP)
// ============================================================================

class SessionDetailSheet extends StatefulWidget {
  final FsoStore store;
  final FsoSession session;
  final ValueChanged<String>? onFilterByTeacher;

  const SessionDetailSheet({
    super.key,
    required this.store,
    required this.session,
    this.onFilterByTeacher,
  });

  @override
  State<SessionDetailSheet> createState() => _SessionDetailSheetState();
}

class _SessionDetailSheetState extends State<SessionDetailSheet> {
  bool _showMap = false;
  bool _showDates = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (ctx, _) {
        final lang = widget.store.prefs.language;
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final card = isDark ? FsoPalette.darkCard : Colors.white;
        final muted = isDark ? FsoPalette.textMutedDark : FsoPalette.textMutedLight;
        final live = widget.store.localSessions.where((s) => s.id == widget.session.id).firstOrNull ?? widget.session;
        final room = widget.store.rooms.where((r) => r.id == live.roomId).firstOrNull;
        final prevRoom = live.previousRoomId != null
            ? widget.store.rooms.where((r) => r.id == live.previousRoomId).firstOrNull
            : null;
        final dayNames = kDaysI18n[lang]!;
        final remDates = getNextFourWeeksReminders(live, widget.store.prefs.reminderMinutes, lang);

        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.48,
          maxChildSize: 0.94,
          builder: (_, scrollCtrl) => Container(
            decoration: BoxDecoration(
              color: card,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
              border: Border.all(color: Theme.of(ctx).dividerColor),
            ),
            clipBehavior: Clip.antiAlias,
            child: ListView(
              controller: scrollCtrl,
              padding: EdgeInsets.zero,
              children: [
                // Photo Header with Dissolve
                SizedBox(
                  height: 196,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      FsoPhotoWithDissolve(
                        assetPath: room?.imageUrl ?? FsoAssets.modernAmphi,
                        height: 196,
                        canvasColor: card,
                      ),
                      Positioned(
                        top: 8,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            width: 36,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.grey.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        right: lang == AppLanguage.ar ? null : 12,
                        left: lang == AppLanguage.ar ? 12 : null,
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: card.withValues(alpha: 0.8),
                          child: IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 14,
                        left: 16,
                        right: 16,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${live.moduleCode} · ${getSessionTypeLabel(live.type, lang)} · ${dayNames[live.dayIndex]} ${formatFsoHour(live.startHour)}–${formatFsoHour(live.endHour)}',
                              style: fsoMonoStyle(fontSize: 11, color: muted),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              getModuleLabel(live, lang),
                              style: fsoDisplayStyle(ctx, fontSize: 18.5, lang: lang),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                if (live.status == FsoSessionStatus.roomChanged && prevRoom != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    color: isDark ? const Color(0xFF451A03).withValues(alpha: 0.45) : const Color(0xFFFFFBEB),
                    child: Text(
                      '${tr(lang, 'Salle modifiée', 'Room changed', 'تغيير القاعة')} · ${tr(lang, 'Ancienne salle', 'Previous room', 'القاعة السابقة')} : ${getRoomLabel(prevRoom, lang)}',
                      style: fsoBodyStyle(ctx, fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E), lang: lang),
                    ),
                  ),

                if (live.status == FsoSessionStatus.cancelled)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    color: isDark ? const Color(0xFF450A0A).withValues(alpha: 0.5) : const Color(0xFFFEF2F2),
                    child: Text(
                      tr(lang, 'Annulée', 'Cancelled', 'ملغاة'),
                      style: fsoBodyStyle(ctx, fontSize: 12, fontWeight: FontWeight.w700, color: isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B), lang: lang),
                    ),
                  ),

                // Location + Mini Campus Map
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(Icons.location_on_outlined, size: 18, color: muted),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(getRoomLabel(room, lang), style: fsoBodyStyle(ctx, fontSize: 14, fontWeight: FontWeight.w600, lang: lang)),
                                Text('${getRoomBuildingLabel(room, lang)} · ${room?.capacity ?? 0} ${tr(lang, 'places', 'seats', 'مقعد')}', style: fsoBodyStyle(ctx, fontSize: 12, color: muted, lang: lang)),
                              ],
                            ),
                          ),
                          if (room != null)
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                backgroundColor: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFEEF2F7),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => setState(() => _showMap = !_showMap),
                              icon: Icon(Icons.navigation_outlined, size: 15, color: isDark ? FsoPalette.primaryDark : FsoPalette.primary),
                              label: Text(tr(lang, 'Plan du campus', 'Campus map', 'خريطة الكلية'), style: TextStyle(fontSize: 12, color: isDark ? FsoPalette.primaryDark : FsoPalette.primary)),
                            ),
                        ],
                      ),
                      if (_showMap && room != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          height: 164,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: isDark ? FsoPalette.darkCanvas : FsoPalette.lightCanvas,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Theme.of(ctx).dividerColor),
                          ),
                          padding: const EdgeInsets.all(8),
                          child: CustomPaint(
                            painter: _FsoCampusMapPainter(room: room, isDark: isDark, lang: lang),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Divider(height: 1, color: Theme.of(ctx).dividerColor),

                // Teacher Row
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.person_outline_rounded, size: 18, color: muted),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(live.teacher, style: fsoBodyStyle(ctx, fontSize: 14, fontWeight: FontWeight.w600)),
                            Text('${live.filiere} · ${live.semestre} · ${live.groupe}', style: fsoMonoStyle(fontSize: 12, color: muted)),
                          ],
                        ),
                      ),
                      if (widget.onFilterByTeacher != null)
                        TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFEEF2F7),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: () {
                            widget.onFilterByTeacher!(live.teacher);
                            Navigator.pop(ctx);
                          },
                          child: Text(tr(lang, 'Voir ses séances', 'View classes', 'حصص الأستاذ'), style: const TextStyle(fontSize: 12)),
                        ),
                    ],
                  ),
                ),
                Divider(height: 1, color: Theme.of(ctx).dividerColor),

                // Adaptive Cupertino/Material Reminder Toggle + 4-Week Schedule
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.notifications_none_rounded, size: 18, color: muted),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(tr(lang, 'Rappel automatique', 'Automatic reminder', 'تذكير تلقائي'), style: fsoBodyStyle(ctx, fontSize: 14, fontWeight: FontWeight.w500, lang: lang)),
                                Text('${widget.store.prefs.reminderMinutes} ${tr(lang, 'min avant · actif sur 4 semaines', 'min before · active for 4 weeks', 'دقيقة قبل الحصة · لـ 4 أسابيع')}', style: fsoBodyStyle(ctx, fontSize: 12, color: muted, lang: lang)),
                              ],
                            ),
                          ),
                          Switch.adaptive(
                            value: live.reminderEnabled,
                            activeTrackColor: FsoPalette.primary,
                            onChanged: (_) => widget.store.toggleSessionReminder(live.id),
                          ),
                        ],
                      ),
                      if (live.reminderEnabled && live.status != FsoSessionStatus.cancelled) ...[
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () => setState(() => _showDates = !_showDates),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                tr(lang, 'Voir les 4 rappels programmés', 'View 4 scheduled reminders', 'عرض مواعيد التذكير الأربعة'),
                                style: fsoBodyStyle(ctx, fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? FsoPalette.primaryDark : FsoPalette.primary, lang: lang),
                              ),
                              Icon(_showDates ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, size: 16, color: isDark ? FsoPalette.primaryDark : FsoPalette.primary),
                            ],
                          ),
                        ),
                        if (_showDates) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            children: remDates.map((d) => Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.event_available_rounded, size: 13, color: FsoPalette.greenAccent),
                                const SizedBox(width: 5),
                                Text(d, style: fsoMonoStyle(fontSize: 11, color: muted)),
                              ],
                            )).toList(),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FsoCampusMapPainter extends CustomPainter {
  final FsoRoom room;
  final bool isDark;
  final AppLanguage lang;

  _FsoCampusMapPainter({required this.room, required this.isDark, required this.lang});

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 100.0;
    final sy = size.height / 68.0;

    final bgPaint = Paint()..color = isDark ? FsoPalette.darkCard : Colors.white;
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10)), bgPaint);

    // Walkway path
    final path = Path()
      ..moveTo(14 * sx, 56 * sy)
      ..lineTo(34 * sx, 40 * sy)
      ..lineTo(62 * sx, 40 * sy)
      ..lineTo(80 * sx, 34 * sy);
    canvas.drawPath(
      path,
      Paint()
        ..color = isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );

    final blockFill = Paint()..color = isDark ? FsoPalette.darkElevated : Colors.white;
    final blockStroke = Paint()
      ..color = const Color(0xFF94A3B8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final blocks = [
      (20.0, 22.0, 16.0, 16.0, tr(lang, 'Amphis', 'Halls', 'المدرجات')),
      (43.0, 34.0, 12.0, 12.0, tr(lang, 'Central', 'Central', 'المركزي')),
      (56.0, 22.0, 14.0, 12.0, tr(lang, 'Bloc B', 'Block B', 'الجناح ب')),
      (60.0, 50.0, 14.0, 12.0, tr(lang, 'Bloc C', 'Block C', 'الجناح ج')),
      (74.0, 28.0, 14.0, 14.0, tr(lang, 'Info', 'IT Lab', 'المعلوميات')),
    ];

    for (final b in blocks) {
      final rect = RRect.fromRectAndRadius(Rect.fromLTWH(b.$1 * sx, b.$2 * sy, b.$3 * sx, b.$4 * sy), const Radius.circular(3));
      canvas.drawRRect(rect, blockFill);
      canvas.drawRRect(rect, blockStroke);
      _drawLabel(canvas, b.$5, Offset((b.$1 + b.$3 / 2) * sx, (b.$2 - 2.5) * sy), const Color(0xFF64748B));
    }

    // Dashed route from Entrance to room
    final start = Offset(14 * sx, 56 * sy);
    final end = Offset(room.mapX * sx, room.mapY * 0.85 * sy);
    final route = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo((start.dx + end.dx) / 2, math.min(start.dy, end.dy) - 6 * sy, end.dx, end.dy);

    final routePaint = Paint()
      ..color = FsoPalette.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    for (final metric in route.computeMetrics()) {
      double dist = 0;
      while (dist < metric.length) {
        canvas.drawPath(metric.extractPath(dist, math.min(dist + 5, metric.length)), routePaint);
        dist += 9;
      }
    }

    // Entrance dot
    canvas.drawCircle(start, 4, Paint()..color = FsoPalette.greenAccent);
    _drawLabel(canvas, tr(lang, 'Entrée', 'Entrance', 'المدخل'), Offset(start.dx, start.dy + 8), FsoPalette.greenAccent);

    // Destination pin
    canvas.drawCircle(end, 6, Paint()..color = FsoPalette.primary);
    canvas.drawCircle(end, 6, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.5);
    _drawLabel(
      canvas,
      getRoomLabel(room, lang).split(' ').take(2).join(' '),
      Offset(end.dx, end.dy - 12),
      FsoPalette.primary,
    );
  }

  void _drawLabel(Canvas canvas, String text, Offset center, Color color) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: color)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _FsoCampusMapPainter old) => old.room.id != room.id || old.isDark != isDark;
}

// ============================================================================
// 17. FULL-POWER HIDDEN ADMINISTRATION CONSOLE & DART HELPERS
// ============================================================================

extension _FsoIterableExt<E> on Iterable<E> {
  E? get firstOrNull => isEmpty ? null : first;
}

class AdminView extends StatefulWidget {
  final FsoStore store;
  final VoidCallback? onExit;
  const AdminView({super.key, required this.store, this.onExit});

  @override
  State<AdminView> createState() => _AdminViewState();
}

class _AdminViewState extends State<AdminView> {
  final _pinCtrl = TextEditingController();
  bool _pinVisible = false;
  bool _pinError = false;
  int _tabIndex = 0;

  // Scope filters (Sessions tab)
  late String _scopeFil;
  late String _scopeSem;
  late String _scopeGrp;
  String _sessionSearch = '';
  bool _confirmClearScope = false;

  // Session form state
  bool _sessionFormOpen = false;
  String? _editingSessionId;
  final _modCodeCtrl = TextEditingController();
  final _modFrCtrl = TextEditingController();
  final _modEnCtrl = TextEditingController();
  final _modArCtrl = TextEditingController();
  final _teacherCtrl = TextEditingController();
  FsoSessionType _sessType = FsoSessionType.cours;
  int _sessDay = 0;
  double _sessStart = 8.5;
  double _sessEnd = 10.5;
  String _sessRoomId = 'amphi_a';
  String? _sessError;

  // Filière form state
  bool _filFormOpen = false;
  String? _editingFilCode;
  final _filCodeCtrl = TextEditingController();
  final _filFrCtrl = TextEditingController();
  final _filEnCtrl = TextEditingController();
  final _filArCtrl = TextEditingController();
  final _filDeptFrCtrl = TextEditingController();
  final _filDeptEnCtrl = TextEditingController();
  final _filDeptArCtrl = TextEditingController();
  String? _cascadeFilConfirm;

  // Semestre / Groupe add + cascade confirm
  final _newSemCtrl = TextEditingController();
  final _newGrpCtrl = TextEditingController();
  String? _cascadeSemConfirm;
  String? _cascadeGrpConfirm;

  // Cloner state
  String _cloneFromFil = 'SMI';
  String _cloneFromSem = 'S5';
  String _cloneFromGrp = 'G1';
  String _cloneToFil = 'SMI';
  String _cloneToSem = 'S5';
  String _cloneToGrp = 'G2';

  // Room form state
  bool _roomFormOpen = false;
  String? _editingRoomId;
  final _roomNameCtrl = TextEditingController();
  final _roomNameArCtrl = TextEditingController();
  final _roomBldCtrl = TextEditingController();
  final _roomBldArCtrl = TextEditingController();
  final _roomCapCtrl = TextEditingController(text: '45');
  String _roomCat = 'td';
  double _roomMapX = 50;
  double _roomMapY = 42;

  // System / Notice / Security state
  final _annTitleFrCtrl = TextEditingController();
  final _annTitleEnCtrl = TextEditingController();
  final _annTitleArCtrl = TextEditingController();
  final _annDetFrCtrl = TextEditingController();
  final _annDetEnCtrl = TextEditingController();
  final _annDetArCtrl = TextEditingController();
  final _newCodeCtrl = TextEditingController();
  bool _confirmClearAlerts = false;
  bool _confirmResetAll = false;

  @override
  void initState() {
    super.initState();
    _scopeFil = widget.store.prefs.filiere;
    _scopeSem = widget.store.prefs.semestre;
    _scopeGrp = widget.store.prefs.groupe;
    _cloneFromFil = widget.store.prefs.filiere;
    _cloneToFil = widget.store.prefs.filiere;
  }

  @override
  void dispose() {
    for (final c in [
      _pinCtrl, _modCodeCtrl, _modFrCtrl, _modEnCtrl, _modArCtrl, _teacherCtrl,
      _filCodeCtrl, _filFrCtrl, _filEnCtrl, _filArCtrl, _filDeptFrCtrl, _filDeptEnCtrl, _filDeptArCtrl,
      _newSemCtrl, _newGrpCtrl,
      _roomNameCtrl, _roomNameArCtrl, _roomBldCtrl, _roomBldArCtrl, _roomCapCtrl,
      _annTitleFrCtrl, _annTitleEnCtrl, _annTitleArCtrl, _annDetFrCtrl, _annDetEnCtrl, _annDetArCtrl,
      _newCodeCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _tryUnlock() {
    final ok = widget.store.unlockAdmin(_pinCtrl.text);
    setState(() => _pinError = !ok);
    if (ok) _pinCtrl.clear();
  }

  void _openCreateSession() {
    final fallbackRoom = widget.store.rooms.isNotEmpty ? widget.store.rooms.first.id : 'amphi_a';
    setState(() {
      _sessionFormOpen = true;
      _editingSessionId = null;
      _modCodeCtrl.clear();
      _modFrCtrl.clear();
      _modEnCtrl.clear();
      _modArCtrl.clear();
      _teacherCtrl.clear();
      _sessType = FsoSessionType.cours;
      _sessDay = 0;
      _sessStart = 8.5;
      _sessEnd = 10.5;
      _sessRoomId = fallbackRoom;
      _sessError = null;
    });
  }

  void _openEditSession(FsoSession s) {
    setState(() {
      _sessionFormOpen = true;
      _editingSessionId = s.id;
      _modCodeCtrl.text = s.moduleCode;
      _modFrCtrl.text = s.moduleFr;
      _modEnCtrl.text = s.moduleEn ?? '';
      _modArCtrl.text = s.moduleAr;
      _teacherCtrl.text = s.teacher;
      _sessType = s.type;
      _sessDay = s.dayIndex;
      _sessStart = s.startHour;
      _sessEnd = s.endHour;
      _sessRoomId = s.roomId;
      _sessError = null;
    });
  }

  void _saveSessionForm(AppLanguage lang) {
    if (_modCodeCtrl.text.trim().isEmpty || _modFrCtrl.text.trim().isEmpty || _teacherCtrl.text.trim().isEmpty) {
      setState(() => _sessError = tr(lang, 'Code, intitulé et enseignant requis.', 'Code, title and teacher are required.', 'الرمز واسم الوحدة والأستاذ مطلوبة.'));
      return;
    }
    final sess = FsoSession(
      id: _editingSessionId ?? '',
      filiere: _scopeFil,
      semestre: _scopeSem,
      groupe: _scopeGrp,
      moduleCode: _modCodeCtrl.text.trim().toUpperCase(),
      moduleFr: _modFrCtrl.text.trim(),
      moduleEn: _modEnCtrl.text.trim().isEmpty ? _modFrCtrl.text.trim() : _modEnCtrl.text.trim(),
      moduleAr: _modArCtrl.text.trim().isEmpty ? _modFrCtrl.text.trim() : _modArCtrl.text.trim(),
      type: _sessType,
      teacher: _teacherCtrl.text.trim(),
      roomId: _sessRoomId,
      dayIndex: _sessDay,
      startHour: _sessStart,
      endHour: _sessEnd,
      status: FsoSessionStatus.active,
      reminderEnabled: true,
      updatedAt: '',
    );
    final res = _editingSessionId == null
        ? widget.store.adminAddSession(sess)
        : widget.store.adminUpdateSession(sess);
    if (res.ok) {
      setState(() {
        _sessionFormOpen = false;
        _sessError = null;
      });
    } else {
      setState(() => _sessError = res.error);
    }
  }

  void _openRoomForm([FsoRoom? room]) {
    setState(() {
      _roomFormOpen = true;
      _editingRoomId = room?.id;
      _roomNameCtrl.text = room?.name ?? '';
      _roomNameArCtrl.text = room?.nameAr ?? '';
      _roomBldCtrl.text = room?.building ?? '';
      _roomBldArCtrl.text = room?.buildingAr ?? '';
      _roomCapCtrl.text = (room?.capacity ?? 45).toString();
      _roomCat = room?.category ?? 'td';
      _roomMapX = room?.mapX ?? 50;
      _roomMapY = room?.mapY ?? 42;
    });
  }

  void _saveRoomForm(AppLanguage lang) {
    if (_roomNameCtrl.text.trim().isEmpty) {
      widget.store.showToast(tr(lang, 'Nom du local requis.', 'Room name required.', 'اسم القاعة مطلوب.'), 'error');
      return;
    }
    final img = _roomCat == 'amphi'
        ? FsoAssets.modernAmphi
        : _roomCat == 'labo'
            ? FsoAssets.scienceLab
            : FsoAssets.tdRoom;
    final room = FsoRoom(
      id: _editingRoomId ?? '',
      name: _roomNameCtrl.text.trim(),
      nameEn: _roomNameCtrl.text.trim(),
      nameAr: _roomNameArCtrl.text.trim().isEmpty ? _roomNameCtrl.text.trim() : _roomNameArCtrl.text.trim(),
      building: _roomBldCtrl.text.trim().isEmpty ? 'Campus FSO' : _roomBldCtrl.text.trim(),
      buildingEn: _roomBldCtrl.text.trim().isEmpty ? 'FSO Campus' : _roomBldCtrl.text.trim(),
      buildingAr: _roomBldArCtrl.text.trim().isEmpty ? 'الكلية' : _roomBldArCtrl.text.trim(),
      category: _roomCat,
      capacity: int.tryParse(_roomCapCtrl.text.trim()) ?? 40,
      imageUrl: img,
      mapX: _roomMapX,
      mapY: _roomMapY,
    );
    if (_editingRoomId == null) {
      widget.store.adminAddRoom(room);
    } else {
      widget.store.adminUpdateRoom(room);
    }
    setState(() => _roomFormOpen = false);
  }

  Future<void> _showImportDialog(AppLanguage lang) async {
    final importCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(lang, 'Importer une sauvegarde JSON', 'Import JSON backup', 'استيراد نسخة احتياطية JSON')),
        content: TextField(
          controller: importCtrl,
          maxLines: 6,
          decoration: InputDecoration(
            hintText: '{"version":3,"filieres":[...],"serverSessions":[...]}',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr(lang, 'Annuler', 'Cancel', 'إلغاء'))),
          ElevatedButton(
            onPressed: () {
              final res = widget.store.adminImportBackupJson(importCtrl.text);
              if (res.ok) Navigator.pop(ctx);
            },
            child: Text(tr(lang, 'Restaurer', 'Restore', 'استعادة')),
          ),
        ],
      ),
    );
    importCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.store.prefs.language;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = isDark ? FsoPalette.darkCard : FsoPalette.lightCard;
    final muted = isDark ? FsoPalette.textMutedDark : FsoPalette.textMutedLight;
    final topPad = MediaQuery.sizeOf(context).width >= 900 ? 0.0 : MediaQuery.paddingOf(context).top + 14;

    if (!widget.store.adminUnlocked) {
      return Padding(
        padding: EdgeInsets.only(top: topPad + 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Theme.of(context).dividerColor),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: FsoPalette.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(Icons.admin_panel_settings_rounded, size: 28, color: isDark ? FsoPalette.primaryDark : FsoPalette.primary),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    tr(lang, 'Espace Administration', 'Administration Portal', 'بوابة الإدارة'),
                    textAlign: TextAlign.center,
                    style: fsoDisplayStyle(context, fontSize: 21, lang: lang),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr(lang, 'Accès réservé à la scolarité et à la direction FSO Oujda.', 'Restricted access for FSO Oujda academic office.', 'ولوج خاص بمصلحة الشؤون الطلابية وإدارة الكلية.'),
                    textAlign: TextAlign.center,
                    style: fsoBodyStyle(context, fontSize: 12.5, color: muted, lang: lang),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _pinCtrl,
                    obscureText: !_pinVisible,
                    textCapitalization: TextCapitalization.characters,
                    onSubmitted: (_) => _tryUnlock(),
                    decoration: InputDecoration(
                      labelText: tr(lang, 'Code d’accès', 'Access code', 'رمز الولوج'),
                      hintText: '••••••',
                      errorText: _pinError ? tr(lang, 'Code incorrect', 'Incorrect code', 'رمز غير صحيح') : null,
                      filled: true,
                      fillColor: isDark ? FsoPalette.darkElevated : FsoPalette.lightElevated,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      suffixIcon: IconButton(
                        icon: Icon(_pinVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 19),
                        onPressed: () => setState(() => _pinVisible = !_pinVisible),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (widget.onExit != null) ...[
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: widget.onExit,
                            child: Text(tr(lang, 'Retour', 'Back', 'رجوع')),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: FsoPalette.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _tryUnlock,
                          child: Text(tr(lang, 'Déverrouiller', 'Unlock', 'فتح البوابة'), style: const TextStyle(fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final pending = widget.store.totalUnpublishedDiffs;
    final tabTitles = [
      (Icons.dashboard_outlined, tr(lang, 'Vue globale', 'Overview', 'نظرة عامة')),
      (Icons.account_tree_outlined, tr(lang, 'Filières & Groupes', 'Programs & Groups', 'المسالك والأفواج')),
      (Icons.calendar_view_week_rounded, tr(lang, 'Séances', 'Sessions', 'الحصص')),
      (Icons.meeting_room_outlined, tr(lang, 'Locaux', 'Rooms', 'القاعات')),
      (Icons.tune_rounded, tr(lang, 'Annonces & Système', 'Notices & System', 'الإعلانات والنظام')),
    ];

    return Padding(
      padding: EdgeInsets.only(top: topPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Executive Header
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 10,
            spacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(lang, 'Administration FSO', 'FSO Administration', 'إدارة كلية العلوم'),
                    style: fsoDisplayStyle(context, fontSize: 24, lang: lang),
                  ),
                  Text(
                    tr(lang, 'Gestion complète des parcours, locaux, séances et annonces', 'Full management of programs, rooms, sessions and notices', 'إدارة شاملة للمسالك والقاعات والحصص والإعلانات'),
                    style: fsoBodyStyle(context, fontSize: 12, color: muted, lang: lang),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: pending > 0 ? FsoPalette.primary : FsoPalette.greenAccent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                    ),
                    onPressed: widget.store.adminPublishAllNow,
                    icon: const Icon(Icons.publish_rounded, size: 16),
                    label: Text(
                      pending > 0
                          ? '${tr(lang, 'Publier tout', 'Publish all', 'نشر الكل')} ($pending)'
                          : tr(lang, 'Tout est publié', 'All published', 'الكل منشور'),
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11))),
                    onPressed: widget.store.lockAdmin,
                    icon: const Icon(Icons.lock_outline_rounded, size: 16),
                    label: Text(tr(lang, 'Verrouiller', 'Lock', 'قفل'), style: const TextStyle(fontSize: 12.5)),
                  ),
                  if (widget.onExit != null)
                    TextButton(
                      onPressed: widget.onExit,
                      child: Text(tr(lang, 'Quitter', 'Exit', 'خروج'), style: const TextStyle(fontSize: 12.5)),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Scrollable Executive Tab Strip
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(tabTitles.length, (idx) {
                final active = _tabIndex == idx;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: () => setState(() => _tabIndex = idx),
                    borderRadius: BorderRadius.circular(12),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: active ? FsoPalette.primary : card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: active ? FsoPalette.primary : Theme.of(context).dividerColor),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(tabTitles[idx].$1, size: 16, color: active ? Colors.white : muted),
                          const SizedBox(width: 7),
                          Text(
                            tabTitles[idx].$2,
                            style: fsoBodyStyle(
                              context,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: active ? Colors.white : null,
                              lang: lang,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 18),

          if (_tabIndex == 0) _buildOverviewTab(lang, card, muted, isDark),
          if (_tabIndex == 1) _buildProgramsTab(lang, card, muted, isDark),
          if (_tabIndex == 2) _buildSessionsTab(lang, card, muted, isDark),
          if (_tabIndex == 3) _buildRoomsTab(lang, card, muted, isDark),
          if (_tabIndex == 4) _buildSystemTab(lang, card, muted, isDark),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(AppLanguage lang, Color card, Color muted, bool isDark) {
    final activeSess = widget.store.serverSessions.where((s) => s.status != FsoSessionStatus.cancelled).length;
    final cancelledSess = widget.store.serverSessions.where((s) => s.status == FsoSessionStatus.cancelled).length;
    final kpis = [
      (tr(lang, 'Filières', 'Programs', 'المسالك'), '${widget.store.filieres.length}', Icons.school_outlined, FsoPalette.primary),
      (tr(lang, 'Groupes', 'Groups', 'الأفواج'), '${widget.store.groupes.length}', Icons.groups_outlined, FsoPalette.tdAccent),
      (tr(lang, 'Locaux', 'Rooms', 'القاعات'), '${widget.store.rooms.length}', Icons.meeting_room_outlined, FsoPalette.tpAccent),
      (tr(lang, 'Séances actives', 'Active classes', 'الحصص النشطة'), '$activeSess${cancelledSess > 0 ? ' (-$cancelledSess)' : ''}', Icons.event_available_outlined, FsoPalette.greenAccent),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (_, box) {
            final cols = box.maxWidth >= 700 ? 4 : 2;
            final w = (box.maxWidth - (cols - 1) * 10) / cols;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: kpis.map((k) => SizedBox(
                width: w,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(k.$3, size: 18, color: k.$4),
                      const SizedBox(height: 8),
                      Text(k.$2, style: fsoDisplayStyle(context, fontSize: 22)),
                      Text(k.$1, style: fsoBodyStyle(context, fontSize: 11.5, color: muted, lang: lang)),
                    ],
                  ),
                ),
              )).toList(),
            );
          },
        ),
        const SizedBox(height: 16),

        // Room Occupancy
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr(lang, 'Occupation hebdomadaire des locaux', 'Weekly room occupancy', 'نسبة استغلال القاعات والمدرجات'), style: fsoDisplayStyle(context, fontSize: 15, lang: lang)),
              const SizedBox(height: 12),
              for (final r in widget.store.rooms) ...[
                Builder(builder: (_) {
                  final count = widget.store.serverSessions.where((s) => s.roomId == r.id && s.status != FsoSessionStatus.cancelled).length;
                  final ratio = (count / 24.0).clamp(0.0, 1.0);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text(getRoomLabel(r, lang), style: fsoBodyStyle(context, fontSize: 12.5, fontWeight: FontWeight.w500))),
                            Text('$count / 24 ${tr(lang, 'créneaux', 'slots', 'حصة')}', style: fsoMonoStyle(fontSize: 11, color: muted)),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 6,
                            backgroundColor: isDark ? Colors.white.withValues(alpha: 0.08) : FsoPalette.lightSegmentBg,
                            color: ratio > 0.75 ? FsoPalette.amberAccent : FsoPalette.primary,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Audit Journal
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr(lang, 'Journal d’activité', 'Activity log', 'سجل العمليات الإدارية'), style: fsoDisplayStyle(context, fontSize: 15, lang: lang)),
              const SizedBox(height: 10),
              for (final log in widget.store.auditLogs.take(8))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Container(width: 7, height: 7, decoration: const BoxDecoration(color: FsoPalette.primary, shape: BoxShape.circle)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(getAuditAction(log, lang), style: fsoBodyStyle(context, fontSize: 12.5, fontWeight: FontWeight.w600, lang: lang)),
                            Text(log.target, style: fsoMonoStyle(fontSize: 11, color: muted)),
                          ],
                        ),
                      ),
                      Text(log.timestamp, style: fsoMonoStyle(fontSize: 11, color: muted)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProgramsTab(AppLanguage lang, Color card, Color muted, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Filières Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(tr(lang, 'Filières universitaires', 'Academic Programs', 'المسالك الجامعية'), style: fsoDisplayStyle(context, fontSize: 15.5, lang: lang)),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: FsoPalette.primary, foregroundColor: Colors.white),
                    onPressed: () {
                      setState(() {
                        _filFormOpen = !_filFormOpen;
                        _editingFilCode = null;
                        _filCodeCtrl.clear();
                        _filFrCtrl.clear();
                        _filEnCtrl.clear();
                        _filArCtrl.clear();
                        _filDeptFrCtrl.clear();
                        _filDeptEnCtrl.clear();
                        _filDeptArCtrl.clear();
                      });
                    },
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(tr(lang, 'Ajouter', 'Add', 'إضافة'), style: const TextStyle(fontSize: 12)),
                  ),
                ],
              ),
              if (_filFormOpen) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? FsoPalette.darkElevated : FsoPalette.lightElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _filCodeCtrl,
                        enabled: _editingFilCode == null,
                        decoration: InputDecoration(labelText: tr(lang, 'Code (ex. SDIA)', 'Code (e.g. CS)', 'الرمز'), border: const OutlineInputBorder()),
                      ),
                      const SizedBox(height: 8),
                      TextField(controller: _filFrCtrl, decoration: InputDecoration(labelText: tr(lang, 'Intitulé (FR)', 'Title (FR)', 'الاسم بالفرنسية'), border: const OutlineInputBorder())),
                      const SizedBox(height: 8),
                      TextField(controller: _filEnCtrl, decoration: InputDecoration(labelText: tr(lang, 'Intitulé (EN)', 'Title (EN)', 'الاسم بالإنجليزية'), border: const OutlineInputBorder())),
                      const SizedBox(height: 8),
                      TextField(controller: _filArCtrl, decoration: InputDecoration(labelText: tr(lang, 'Intitulé (AR)', 'Title (AR)', 'الاسم بالعربية'), border: const OutlineInputBorder())),
                      const SizedBox(height: 8),
                      TextField(controller: _filDeptFrCtrl, decoration: InputDecoration(labelText: tr(lang, 'Département (FR)', 'Department (FR)', 'الشعبة'), border: const OutlineInputBorder())),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(onPressed: () => setState(() => _filFormOpen = false), child: Text(tr(lang, 'Annuler', 'Cancel', 'إلغاء'))),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () {
                              final info = FiliereInfo(
                                code: _editingFilCode ?? _filCodeCtrl.text,
                                nameFr: _filFrCtrl.text,
                                nameEn: _filEnCtrl.text,
                                nameAr: _filArCtrl.text,
                                departmentFr: _filDeptFrCtrl.text,
                                departmentEn: _filDeptEnCtrl.text,
                                departmentAr: _filDeptArCtrl.text,
                              );
                              final res = _editingFilCode == null
                                  ? widget.store.adminAddFiliere(info)
                                  : widget.store.adminUpdateFiliere(_editingFilCode!, info);
                              if (res.ok) setState(() => _filFormOpen = false);
                            },
                            child: Text(tr(lang, 'Enregistrer', 'Save', 'حفظ')),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              for (final f in widget.store.filieres) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${f.code} · ${getFiliereLabel(f, lang)}', style: fsoBodyStyle(context, fontSize: 13.5, fontWeight: FontWeight.w600, lang: lang)),
                  subtitle: Text(getFiliereDeptLabel(f, lang), style: fsoBodyStyle(context, fontSize: 11.5, color: muted, lang: lang)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: () => setState(() {
                          _filFormOpen = true;
                          _editingFilCode = f.code;
                          _filCodeCtrl.text = f.code;
                          _filFrCtrl.text = f.nameFr;
                          _filEnCtrl.text = f.nameEn;
                          _filArCtrl.text = f.nameAr;
                          _filDeptFrCtrl.text = f.departmentFr;
                        }),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, size: 18, color: FsoPalette.redAccent),
                        onPressed: () {
                          final res = widget.store.adminDeleteFiliere(f.code);
                          if (!res.ok && res.error != null) {
                            setState(() => _cascadeFilConfirm = f.code);
                          }
                        },
                      ),
                    ],
                  ),
                ),
                if (_cascadeFilConfirm == f.code)
                  Container(
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(color: FsoPalette.redAccent.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                    child: Row(
                      children: [
                        Expanded(child: Text(tr(lang, 'Confirmer la suppression avec toutes ses séances ?', 'Delete program and all linked sessions?', 'تأكيد حذف المسلك مع جميع حصصه؟'), style: const TextStyle(fontSize: 12, color: FsoPalette.redAccent))),
                        TextButton(onPressed: () => setState(() => _cascadeFilConfirm = null), child: Text(tr(lang, 'Non', 'No', 'لا'))),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: FsoPalette.redAccent, foregroundColor: Colors.white),
                          onPressed: () {
                            widget.store.adminDeleteFiliere(f.code, forceCascade: true);
                            setState(() => _cascadeFilConfirm = null);
                          },
                          child: Text(tr(lang, 'Oui', 'Yes', 'نعم')),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Semestres & Groupes Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr(lang, 'Semestres & Groupes', 'Semesters & Groups', 'الفصول والأفواج'), style: fsoDisplayStyle(context, fontSize: 15.5, lang: lang)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: TextField(controller: _newSemCtrl, decoration: InputDecoration(hintText: tr(lang, 'Nouveau semestre (ex. S7)', 'New semester (e.g. S7)', 'فصل جديد'), isDense: true, border: const OutlineInputBorder()))),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      if (widget.store.adminAddSemestre(_newSemCtrl.text).ok) _newSemCtrl.clear();
                    },
                    child: Text(tr(lang, 'Ajouter', 'Add', 'إضافة')),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.store.semestres.map((s) => Chip(
                  label: Text(s, style: fsoMonoStyle(fontSize: 12)),
                  onDeleted: () {
                    final r = widget.store.adminDeleteSemestre(s);
                    if (!r.ok) setState(() => _cascadeSemConfirm = s);
                  },
                )).toList(),
              ),
              if (_cascadeSemConfirm != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Expanded(child: Text('${tr(lang, 'Supprimer', 'Delete', 'حذف')} $_cascadeSemConfirm ?', style: const TextStyle(color: FsoPalette.redAccent, fontSize: 12))),
                      TextButton(onPressed: () => setState(() => _cascadeSemConfirm = null), child: Text(tr(lang, 'Annuler', 'Cancel', 'إلغاء'))),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: FsoPalette.redAccent, foregroundColor: Colors.white),
                        onPressed: () {
                          widget.store.adminDeleteSemestre(_cascadeSemConfirm!, forceCascade: true);
                          setState(() => _cascadeSemConfirm = null);
                        },
                        child: Text(tr(lang, 'Confirmer', 'Confirm', 'تأكيد')),
                      ),
                    ],
                  ),
                ),
              const Divider(height: 24),
              Row(
                children: [
                  Expanded(child: TextField(controller: _newGrpCtrl, decoration: InputDecoration(hintText: tr(lang, 'Nouveau groupe (ex. G4)', 'New group (e.g. G4)', 'فوج جديد'), isDense: true, border: const OutlineInputBorder()))),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      if (widget.store.adminAddGroupe(_newGrpCtrl.text).ok) _newGrpCtrl.clear();
                    },
                    child: Text(tr(lang, 'Ajouter', 'Add', 'إضافة')),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.store.groupes.map((g) => Chip(
                  label: Text(g, style: fsoMonoStyle(fontSize: 12)),
                  onDeleted: () {
                    final r = widget.store.adminDeleteGroupe(g);
                    if (!r.ok) setState(() => _cascadeGrpConfirm = g);
                  },
                )).toList(),
              ),
              if (_cascadeGrpConfirm != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Expanded(child: Text('${tr(lang, 'Supprimer', 'Delete', 'حذف')} $_cascadeGrpConfirm ?', style: const TextStyle(color: FsoPalette.redAccent, fontSize: 12))),
                      TextButton(onPressed: () => setState(() => _cascadeGrpConfirm = null), child: Text(tr(lang, 'Annuler', 'Cancel', 'إلغاء'))),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: FsoPalette.redAccent, foregroundColor: Colors.white),
                        onPressed: () {
                          widget.store.adminDeleteGroupe(_cascadeGrpConfirm!, forceCascade: true);
                          setState(() => _cascadeGrpConfirm = null);
                        },
                        child: Text(tr(lang, 'Confirmer', 'Confirm', 'تأكيد')),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Timetable Cloner
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr(lang, 'Dupliquer un emploi du temps', 'Clone timetable', 'نسخ جدول الحصص'), style: fsoDisplayStyle(context, fontSize: 15.5, lang: lang)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  DropdownButton<String>(
                    value: widget.store.filieres.any((f) => f.code == _cloneFromFil) ? _cloneFromFil : widget.store.filieres.first.code,
                    items: widget.store.filieres.map((f) => DropdownMenuItem(value: f.code, child: Text('${tr(lang, 'De', 'From', 'من')}: ${f.code}'))).toList(),
                    onChanged: (v) => setState(() => _cloneFromFil = v!),
                  ),
                  DropdownButton<String>(
                    value: widget.store.semestres.contains(_cloneFromSem) ? _cloneFromSem : widget.store.semestres.first,
                    items: widget.store.semestres.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                    onChanged: (v) => setState(() => _cloneFromSem = v!),
                  ),
                  DropdownButton<String>(
                    value: widget.store.groupes.contains(_cloneFromGrp) ? _cloneFromGrp : widget.store.groupes.first,
                    items: widget.store.groupes.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                    onChanged: (v) => setState(() => _cloneFromGrp = v!),
                  ),
                  const Icon(Icons.arrow_forward_rounded, size: 18),
                  DropdownButton<String>(
                    value: widget.store.filieres.any((f) => f.code == _cloneToFil) ? _cloneToFil : widget.store.filieres.first.code,
                    items: widget.store.filieres.map((f) => DropdownMenuItem(value: f.code, child: Text('${tr(lang, 'Vers', 'To', 'إلى')}: ${f.code}'))).toList(),
                    onChanged: (v) => setState(() => _cloneToFil = v!),
                  ),
                  DropdownButton<String>(
                    value: widget.store.semestres.contains(_cloneToSem) ? _cloneToSem : widget.store.semestres.first,
                    items: widget.store.semestres.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                    onChanged: (v) => setState(() => _cloneToSem = v!),
                  ),
                  DropdownButton<String>(
                    value: widget.store.groupes.contains(_cloneToGrp) ? _cloneToGrp : widget.store.groupes.first,
                    items: widget.store.groupes.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                    onChanged: (v) => setState(() => _cloneToGrp = v!),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: FsoPalette.primary, foregroundColor: Colors.white),
                onPressed: () => widget.store.adminDuplicateScopeSessions(
                  fromFil: _cloneFromFil,
                  fromSem: _cloneFromSem,
                  fromGrp: _cloneFromGrp,
                  toFil: _cloneToFil,
                  toSem: _cloneToSem,
                  toGrp: _cloneToGrp,
                ),
                icon: const Icon(Icons.copy_all_rounded, size: 16),
                label: Text(tr(lang, 'Dupliquer les séances', 'Clone sessions', 'نسخ الحصص')),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSessionsTab(AppLanguage lang, Color card, Color muted, bool isDark) {
    final safeFil = widget.store.filieres.any((f) => f.code == _scopeFil) ? _scopeFil : widget.store.filieres.first.code;
    final safeSem = widget.store.semestres.contains(_scopeSem) ? _scopeSem : widget.store.semestres.first;
    final safeGrp = widget.store.groupes.contains(_scopeGrp) ? _scopeGrp : widget.store.groupes.first;
    final scopeSessions = widget.store.serverSessions.where((s) {
      if (s.filiere != safeFil || s.semestre != safeSem || s.groupe != safeGrp) return false;
      if (_sessionSearch.trim().isEmpty) return true;
      final q = _sessionSearch.trim().toLowerCase();
      return s.moduleFr.toLowerCase().contains(q) || s.moduleCode.toLowerCase().contains(q) || s.teacher.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) => a.dayIndex != b.dayIndex ? a.dayIndex.compareTo(b.dayIndex) : a.startHour.compareTo(b.startHour));

    final freeRooms = widget.store.getFreeRoomsForSlot(_sessDay, _sessStart, _editingSessionId);
    final days = kDaysI18n[lang]!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DropdownButton<String>(
                    value: safeFil,
                    items: widget.store.filieres.map((f) => DropdownMenuItem(value: f.code, child: Text(f.code))).toList(),
                    onChanged: (v) {
                      setState(() => _scopeFil = v!);
                      widget.store.ensureScopeSessions(_scopeFil, safeSem, safeGrp);
                    },
                  ),
                  DropdownButton<String>(
                    value: safeSem,
                    items: widget.store.semestres.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                    onChanged: (v) {
                      setState(() => _scopeSem = v!);
                      widget.store.ensureScopeSessions(safeFil, _scopeSem, safeGrp);
                    },
                  ),
                  DropdownButton<String>(
                    value: safeGrp,
                    items: widget.store.groupes.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                    onChanged: (v) {
                      setState(() => _scopeGrp = v!);
                      widget.store.ensureScopeSessions(safeFil, safeSem, _scopeGrp);
                    },
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: FsoPalette.primary, foregroundColor: Colors.white),
                    onPressed: _openCreateSession,
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(tr(lang, 'Nouvelle séance', 'New session', 'حصة جديدة')),
                  ),
                  if (!_confirmClearScope)
                    OutlinedButton(
                      onPressed: () => setState(() => _confirmClearScope = true),
                      child: Text(tr(lang, 'Vider ce groupe', 'Clear group', 'تفريغ الفوج'), style: const TextStyle(color: FsoPalette.redAccent, fontSize: 12)),
                    )
                  else ...[
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: FsoPalette.redAccent, foregroundColor: Colors.white),
                      onPressed: () {
                        widget.store.adminClearScopeSessions(safeFil, safeSem, safeGrp);
                        setState(() => _confirmClearScope = false);
                      },
                      child: Text(tr(lang, 'Confirmer', 'Confirm', 'تأكيد'), style: const TextStyle(fontSize: 12)),
                    ),
                    TextButton(onPressed: () => setState(() => _confirmClearScope = false), child: Text(tr(lang, 'Annuler', 'Cancel', 'إلغاء'))),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                onChanged: (v) => setState(() => _sessionSearch = v),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded, size: 18),
                  hintText: tr(lang, 'Filtrer module, code, enseignant…', 'Filter module, code, teacher…', 'تصفية حسب الوحدة أو الأستاذ…'),
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),

        if (_sessionFormOpen) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: FsoPalette.primary),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _editingSessionId == null ? tr(lang, 'Créer une séance', 'Create session', 'إنشاء حصة') : tr(lang, 'Modifier la séance', 'Edit session', 'تعديل الحصة'),
                  style: fsoDisplayStyle(context, fontSize: 15.5, lang: lang),
                ),
                const SizedBox(height: 10),
                if (_sessError != null)
                  Container(
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(color: FsoPalette.redAccent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                    child: Text(_sessError!, style: const TextStyle(color: FsoPalette.redAccent, fontSize: 12.5, fontWeight: FontWeight.w600)),
                  ),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _modCodeCtrl, decoration: InputDecoration(labelText: 'Code (SMI-M29)', border: const OutlineInputBorder()))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: _teacherCtrl, decoration: InputDecoration(labelText: tr(lang, 'Enseignant', 'Instructor', 'الأستاذ'), border: const OutlineInputBorder()))),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(controller: _modFrCtrl, decoration: InputDecoration(labelText: tr(lang, 'Module (FR)', 'Module (FR)', 'الوحدة (FR)'), border: const OutlineInputBorder())),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _modEnCtrl, decoration: InputDecoration(labelText: 'Module (EN)', border: const OutlineInputBorder()))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: _modArCtrl, decoration: InputDecoration(labelText: 'الوحدة (AR)', border: const OutlineInputBorder()))),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    DropdownButton<FsoSessionType>(
                      value: _sessType,
                      items: FsoSessionType.values.map((t) => DropdownMenuItem(value: t, child: Text(getSessionTypeLabel(t, lang)))).toList(),
                      onChanged: (v) => setState(() => _sessType = v!),
                    ),
                    DropdownButton<int>(
                      value: _sessDay,
                      items: List.generate(6, (i) => DropdownMenuItem(value: i, child: Text(days[i]))),
                      onChanged: (v) => setState(() => _sessDay = v!),
                    ),
                    DropdownButton<double>(
                      value: const [8.5, 10.75, 14.5, 16.75].contains(_sessStart) ? _sessStart : 8.5,
                      items: const [8.5, 10.75, 14.5, 16.75].map((h) => DropdownMenuItem(value: h, child: Text('${formatFsoHour(h)} - ${formatFsoHour(h + 2)}'))).toList(),
                      onChanged: (v) => setState(() {
                        _sessStart = v!;
                        _sessEnd = v + 2.0;
                      }),
                    ),
                    DropdownButton<String>(
                      value: widget.store.rooms.any((r) => r.id == _sessRoomId) ? _sessRoomId : widget.store.rooms.first.id,
                      items: widget.store.rooms.map((r) => DropdownMenuItem(value: r.id, child: Text(getRoomLabel(r, lang)))).toList(),
                      onChanged: (v) => setState(() => _sessRoomId = v!),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(tr(lang, 'Salles libres sur ce créneau :', 'Available rooms for this slot:', 'القاعات الشاغرة في هذا التوقيت:'), style: fsoBodyStyle(context, fontSize: 11.5, color: muted, lang: lang)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: freeRooms.map((r) => ActionChip(
                    label: Text(getRoomLabel(r, lang), style: const TextStyle(fontSize: 11.5)),
                    backgroundColor: r.id == _sessRoomId ? FsoPalette.primary.withValues(alpha: 0.16) : null,
                    onPressed: () => setState(() => _sessRoomId = r.id),
                  )).toList(),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(onPressed: () => setState(() => _sessionFormOpen = false), child: Text(tr(lang, 'Annuler', 'Cancel', 'إلغاء'))),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: FsoPalette.primary, foregroundColor: Colors.white),
                      onPressed: () => _saveSessionForm(lang),
                      child: Text(tr(lang, 'Enregistrer', 'Save', 'حفظ')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),

        for (final s in scopeSessions)
          Builder(builder: (_) {
            final room = widget.store.rooms.where((r) => r.id == s.roomId).firstOrNull;
            final cancelled = s.status == FsoSessionStatus.cancelled;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Theme.of(context).dividerColor),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${days[s.dayIndex]} · ${formatFsoHour(s.startHour)}–${formatFsoHour(s.endHour)} · ${s.moduleCode}',
                          style: fsoMonoStyle(fontSize: 11, color: cancelled ? FsoPalette.redAccent : muted),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          getModuleLabel(s, lang),
                          style: fsoDisplayStyle(context, fontSize: 14, decoration: cancelled ? TextDecoration.lineThrough : null, lang: lang),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${getSessionTypeLabel(s.type, lang)} · ${getRoomLabel(room, lang)} · ${s.teacher}',
                          style: fsoBodyStyle(context, fontSize: 12, color: muted, lang: lang),
                        ),
                      ],
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _openEditSession(s)),
                  IconButton(
                    icon: Icon(cancelled ? Icons.restore_rounded : Icons.block_rounded, size: 18, color: cancelled ? FsoPalette.greenAccent : FsoPalette.amberAccent),
                    onPressed: () => widget.store.adminToggleCancelSession(s.id),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 18, color: FsoPalette.redAccent),
                    onPressed: () => widget.store.adminDeleteSession(s.id),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildRoomsTab(AppLanguage lang, Color card, Color muted, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(tr(lang, 'Locaux & Amphithéâtres', 'Campus Rooms & Lecture Halls', 'القاعات والمدرجات'), style: fsoDisplayStyle(context, fontSize: 16, lang: lang)),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: FsoPalette.primary, foregroundColor: Colors.white),
              onPressed: () => _openRoomForm(),
              icon: const Icon(Icons.add_rounded, size: 16),
              label: Text(tr(lang, 'Nouveau local', 'New room', 'قاعة جديدة')),
            ),
          ],
        ),
        if (_roomFormOpen) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(16), border: Border.all(color: FsoPalette.primary)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(controller: _roomNameCtrl, decoration: InputDecoration(labelText: tr(lang, 'Nom (FR/EN)', 'Room Name', 'اسم القاعة'), border: const OutlineInputBorder())),
                const SizedBox(height: 8),
                TextField(controller: _roomNameArCtrl, decoration: InputDecoration(labelText: tr(lang, 'Nom (AR)', 'Name (AR)', 'الاسم بالعربية'), border: const OutlineInputBorder())),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _roomBldCtrl, decoration: InputDecoration(labelText: tr(lang, 'Bâtiment', 'Building', 'الجناح'), border: const OutlineInputBorder()))),
                    const SizedBox(width: 8),
                    SizedBox(width: 100, child: TextField(controller: _roomCapCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr(lang, 'Places', 'Seats', 'السعة'), border: const OutlineInputBorder()))),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButton<String>(
                  value: _roomCat,
                  items: [
                    DropdownMenuItem(value: 'amphi', child: Text(tr(lang, 'Amphithéâtre', 'Lecture Hall', 'مدرج'))),
                    DropdownMenuItem(value: 'td', child: Text(tr(lang, 'Salle TD', 'TD Room', 'قاعة'))),
                    DropdownMenuItem(value: 'labo', child: Text(tr(lang, 'Laboratoire', 'Laboratory', 'مختبر'))),
                  ],
                  onChanged: (v) => setState(() => _roomCat = v!),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(onPressed: () => setState(() => _roomFormOpen = false), child: Text(tr(lang, 'Annuler', 'Cancel', 'إلغاء'))),
                    const SizedBox(width: 8),
                    ElevatedButton(onPressed: () => _saveRoomForm(lang), child: Text(tr(lang, 'Enregistrer', 'Save', 'حفظ'))),
                  ],
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        for (final r in widget.store.rooms)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(16), border: Border.all(color: Theme.of(context).dividerColor)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(getRoomLabel(r, lang), style: fsoDisplayStyle(context, fontSize: 14, lang: lang)),
                      Text('${getRoomBuildingLabel(r, lang)} · ${r.capacity} ${tr(lang, 'places', 'seats', 'مقعد')}', style: fsoBodyStyle(context, fontSize: 12, color: muted, lang: lang)),
                    ],
                  ),
                ),
                IconButton(icon: const Icon(Icons.edit_outlined, size: 18), onPressed: () => _openRoomForm(r)),
                IconButton(icon: const Icon(Icons.delete_outline_rounded, size: 18, color: FsoPalette.redAccent), onPressed: () => widget.store.adminDeleteRoom(r.id)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSystemTab(AppLanguage lang, Color card, Color muted, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Official Notice Broadcast
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18), border: Border.all(color: Theme.of(context).dividerColor)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr(lang, 'Diffuser une annonce officielle', 'Broadcast official notice', 'نشر إعلان رسمي للطلبة'), style: fsoDisplayStyle(context, fontSize: 15.5, lang: lang)),
              const SizedBox(height: 10),
              TextField(controller: _annTitleFrCtrl, decoration: InputDecoration(labelText: tr(lang, 'Titre (FR)', 'Title (FR)', 'العنوان بالفرنسية'), border: const OutlineInputBorder())),
              const SizedBox(height: 8),
              TextField(controller: _annTitleArCtrl, decoration: InputDecoration(labelText: tr(lang, 'Titre (AR)', 'Title (AR)', 'العنوان بالعربية'), border: const OutlineInputBorder())),
              const SizedBox(height: 8),
              TextField(controller: _annDetFrCtrl, maxLines: 2, decoration: InputDecoration(labelText: tr(lang, 'Détails (FR)', 'Details (FR)', 'التفاصيل'), border: const OutlineInputBorder())),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: FsoPalette.primary, foregroundColor: Colors.white),
                onPressed: () {
                  if (_annTitleFrCtrl.text.trim().isEmpty || _annDetFrCtrl.text.trim().isEmpty) return;
                  widget.store.adminPublishAnnouncement(
                    titleFr: _annTitleFrCtrl.text.trim(),
                    titleEn: _annTitleEnCtrl.text.trim(),
                    titleAr: _annTitleArCtrl.text.trim(),
                    detailFr: _annDetFrCtrl.text.trim(),
                    detailEn: _annDetEnCtrl.text.trim(),
                    detailAr: _annDetArCtrl.text.trim(),
                  );
                  _annTitleFrCtrl.clear();
                  _annTitleEnCtrl.clear();
                  _annTitleArCtrl.clear();
                  _annDetFrCtrl.clear();
                  _annDetEnCtrl.clear();
                  _annDetArCtrl.clear();
                },
                icon: const Icon(Icons.campaign_outlined, size: 18),
                label: Text(tr(lang, 'Diffuser maintenant', 'Broadcast now', 'نشر الإعلان')),
              ),
              if (widget.store.alerts.isNotEmpty) ...[
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${widget.store.alerts.length} ${tr(lang, 'annonce(s) active(s)', 'active notice(s)', 'إعلانات نشطة')}', style: fsoBodyStyle(context, fontSize: 12.5, fontWeight: FontWeight.w600, lang: lang)),
                    if (!_confirmClearAlerts)
                      TextButton(onPressed: () => setState(() => _confirmClearAlerts = true), child: Text(tr(lang, 'Tout effacer', 'Clear all', 'مسح الكل'), style: const TextStyle(color: FsoPalette.redAccent)))
                    else
                      Row(
                        children: [
                          TextButton(onPressed: () => setState(() => _confirmClearAlerts = false), child: Text(tr(lang, 'Non', 'No', 'لا'))),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: FsoPalette.redAccent, foregroundColor: Colors.white),
                            onPressed: () {
                              widget.store.adminClearAllAlerts();
                              setState(() => _confirmClearAlerts = false);
                            },
                            child: Text(tr(lang, 'Confirmer', 'Confirm', 'تأكيد')),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Security Access Code & Backup
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18), border: Border.all(color: Theme.of(context).dividerColor)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr(lang, 'Sécurité & Sauvegarde', 'Security & Backup', 'الأمان والنسخ الاحتياطي'), style: fsoDisplayStyle(context, fontSize: 15.5, lang: lang)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: TextField(controller: _newCodeCtrl, decoration: InputDecoration(labelText: tr(lang, 'Nouveau code d’accès', 'New access code', 'رمز ولوج جديد'), isDense: true, border: const OutlineInputBorder()))),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      if (widget.store.adminChangeAccessCode(_newCodeCtrl.text).ok) _newCodeCtrl.clear();
                    },
                    child: Text(tr(lang, 'Modifier', 'Update', 'تحديث')),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: widget.store.adminExportBackupJson()));
                      widget.store.showToast(tr(lang, 'Sauvegarde JSON copiée.', 'JSON backup copied.', 'تم نسخ النسخة الاحتياطية.'), 'success');
                    },
                    icon: const Icon(Icons.download_rounded, size: 17),
                    label: Text(tr(lang, 'Exporter JSON', 'Export JSON', 'تصدير JSON')),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _showImportDialog(lang),
                    icon: const Icon(Icons.upload_rounded, size: 17),
                    label: Text(tr(lang, 'Importer JSON', 'Import JSON', 'استيراد JSON')),
                  ),
                  if (!_confirmResetAll)
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _confirmResetAll = true),
                      icon: const Icon(Icons.restart_alt_rounded, size: 17, color: FsoPalette.redAccent),
                      label: Text(tr(lang, 'Réinitialiser', 'Reset all', 'إعادة ضبط الكل'), style: const TextStyle(color: FsoPalette.redAccent)),
                    )
                  else
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: FsoPalette.redAccent, foregroundColor: Colors.white),
                      onPressed: () {
                        widget.store.resetAllData();
                        setState(() => _confirmResetAll = false);
                      },
                      child: Text(tr(lang, 'Confirmer la réinitialisation', 'Confirm full reset', 'تأكيد إعادة الضبط')),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

```
