import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding, runApp;
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'app_composition.dart';
import 'data/admin_authorizer.dart';
import 'data/catalogue_local_repository.dart';
import 'data/catalogue_stockage.dart';
import 'data/planning_initial_provisoire.dart';
import 'data/notifications_locales.dart';
import 'data/planning_persistant_repository.dart';
import 'data/shared_preferences_repository.dart';
import 'data/stockage_planning.dart';
import 'data/stockage_planning_preferences.dart';
import 'data/stockage_planning_source.dart';
import 'data/stockage_planning_sqflite.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');
  tzdata.initializeTimeZones();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final stockage = _creerStockage();
  const preferences = SharedPreferencesRepository();
  await initialiserPlanningProvisoireSiVide(
    catalogue: stockage.catalogue,
    planning: stockage.planning,
  );

  runApp(
    FsoApplication(
      catalogue: CatalogueLocalRepository(stockage: stockage.catalogue),
      planning: PlanningPersistantRepository(
        source: StockagePlanningSource(stockage.planning),
        stockage: stockage.planning,
      ),
      preferences: preferences,
      notifications: NotificationsLocales(),
      adminAuthorizer: LocalAdminAuthorizer(
        const String.fromEnvironment('ADMIN_CODE'),
      ),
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
