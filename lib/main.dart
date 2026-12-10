import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'app_composition.dart';
import 'data/admin_authorizer.dart';
import 'data/api_planning_repository.dart';
import 'data/catalogue_local_repository.dart';
import 'data/catalogue_stockage.dart';
import 'data/connectivite_plus_repository.dart';
import 'data/migrateur_cache_legacy.dart';
import 'data/planning_initial_provisoire.dart';
import 'data/notifications_locales.dart';
import 'data/planning_persistant_repository.dart';
import 'data/shared_preferences_repository.dart';
import 'data/stockage_planning.dart';
import 'data/stockage_planning_preferences.dart';
import 'data/stockage_planning_source.dart';
import 'data/stockage_planning_sqflite.dart';
import 'domain/repositories.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');
  tzdata.initializeTimeZones();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final stockage = _creerStockage();
  const preferences = SharedPreferencesRepository();
  await MigrateurCacheLegacy(
    stockagePlanning: stockage.planning,
    stockageCatalogue: stockage.catalogue,
    preferences: preferences,
  ).executer();
  await initialiserPlanningProvisoireSiVide(
    catalogue: stockage.catalogue,
    planning: stockage.planning,
  );
  final url = const String.fromEnvironment('SCHEDULE_API_URL').trim();
  final api = url.isEmpty ? null : ApiPlanningRepository(baseUrl: url);
  final SourcePlanning source =
      api ?? StockagePlanningSource(stockage.planning);

  runApp(
    FsoApplication(
      catalogue: CatalogueLocalRepository(
        stockage: stockage.catalogue,
        sourceDistante: api,
      ),
      planning: PlanningPersistantRepository(
        source: source,
        stockage: stockage.planning,
        sourcePrioritaire: api != null,
      ),
      preferences: preferences,
      notifications: NotificationsLocales(),
      adminAuthorizer:
          api ??
          LocalAdminAuthorizer(const String.fromEnvironment('ADMIN_CODE')),
      etatReseau: ConnectivitePlusRepository(),
    ),
  );
}

({StockagePlanning planning, CatalogueStockage catalogue}) _creerStockage() {
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    final stockage = StockagePlanningSqflite();
    return (planning: stockage, catalogue: stockage);
  }
  final stockage = const StockagePlanningPreferences();
  return (planning: stockage, catalogue: stockage);
}
