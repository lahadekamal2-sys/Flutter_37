import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'data/admin_authorizer.dart';
import 'data/api_planning_repository.dart';
import 'data/demo_planning_repository.dart';
import 'data/notifications_locales.dart';
import 'data/planning_persistant_repository.dart';
import 'data/shared_preferences_repository.dart';
import 'data/stockage_planning.dart';
import 'data/stockage_planning_preferences.dart';
import 'data/stockage_planning_sqflite.dart';
import 'domain/repositories.dart';
import 'presentation/app_theme.dart';
import 'presentation/providers/planning_provider.dart';
import 'presentation/providers/rappels_provider.dart';
import 'presentation/providers/reglages_provider.dart';
import 'presentation/selection_screen.dart';

const _useDemoData = bool.fromEnvironment('USE_DEMO_DATA', defaultValue: true);
const _scheduleApiUrl = String.fromEnvironment('SCHEDULE_API_URL');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');
  tz.initializeTimeZones();
  runApp(const MonApp());
}

/// Assemble les couches : `data/` fournit les implémentations, `domain/` les
/// contrats, et `presentation/` les consomme via Provider.
class MonApp extends StatefulWidget {
  const MonApp({
    super.key,
    this.source,
    this.catalogue,
    this.stockage,
    this.preferences,
    this.adminAuthorizer,
    this.notifications,
  });

  /// Surcharges pour les tests.
  final SourcePlanning? source;
  final CatalogueRepository? catalogue;
  final StockagePlanning? stockage;
  final PreferencesRepository? preferences;
  final AdminAuthorizer? adminAuthorizer;
  final ServiceNotifications? notifications;

  @override
  State<MonApp> createState() => _MonAppState();
}

class _MonAppState extends State<MonApp> {
  late final ApiPlanningRepository? _api;
  late final PreferencesRepository _preferences;
  late final PlanningRepository _planning;

  @override
  void initState() {
    super.initState();
    // Nécessaire au calendrier (locale fr_FR), y compris dans les tests.
    initializeDateFormatting('fr_FR');
    _api = _useDemoData
        ? null
        : ApiPlanningRepository(baseUrl: _scheduleApiUrl);
    _preferences = widget.preferences ?? const SharedPreferencesRepository();
    _planning = PlanningPersistantRepository(
      source: widget.source ?? _api ?? const DemoPlanningSource(),
      stockage:
          widget.stockage ??
          (kIsWeb ||
                  (defaultTargetPlatform != TargetPlatform.android &&
                      defaultTargetPlatform != TargetPlatform.iOS)
              ? const StockagePlanningPreferences()
              : StockagePlanningSqflite()),
      sourcePrioritaire: _api != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AdminAuthorizer>.value(
          value:
              widget.adminAuthorizer ??
              (_useDemoData ? const LocalAdminAuthorizer() : _api!),
        ),
        ChangeNotifierProvider(
          create: (_) => ReglagesProvider(
            preferences: _preferences,
            catalogue: widget.catalogue ?? _api ?? const DemoPlanningSource(),
          )..charger(),
        ),
        ChangeNotifierProvider(create: (_) => PlanningProvider(_planning)),
        ChangeNotifierProvider(
          create: (_) => RappelsProvider(
            preferences: _preferences,
            notifications: widget.notifications ?? NotificationsLocales(),
          )..charger(),
        ),
      ],
      child: Consumer<ReglagesProvider>(
        builder: (context, reglages, _) => MaterialApp(
          title: 'Emploi du Temps FSO',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: reglages.themeSombre ? ThemeMode.dark : ThemeMode.light,
          home: const SelectionScreen(),
        ),
      ),
    );
  }
}
