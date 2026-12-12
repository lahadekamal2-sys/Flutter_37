import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding, runApp;
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'data/admin_code.dart';
import 'data/admin_repository.dart';
import 'app_composition.dart';
import 'data/catalogue_local_repository.dart';
import 'data/catalogue_stockage.dart';
import 'data/api_catalogue_repository.dart';
import 'data/api_planning_repository.dart';
import 'data/jeu_de_depart.dart';
import 'data/notifications_locales.dart';
import 'data/planning_persistant_repository.dart';
import 'data/schedule_api_client.dart';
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
  const apiUrl = String.fromEnvironment('SCHEDULE_API_URL');
  final api = apiUrl.isEmpty
      ? null
      : ScheduleApiClient(
          baseUri: Uri.parse(apiUrl),
          tokenStorage: const SecureAdminTokenStorage(),
        );
  const preferences = SharedPreferencesRepository();
  if (api == null) {
    await initialiserJeuDeDepartSiNecessaire(
      catalogue: stockage.catalogue,
      planning: stockage.planning,
      administration: stockage.administration,
    );
  }
  final catalogueLocal = CatalogueLocalRepository(stockage: stockage.catalogue);

  runApp(
    FsoApplication(
      catalogue: api == null
          ? catalogueLocal
          : ApiCatalogueRepository(
              api: api,
              local: catalogueLocal,
              stockage: stockage.catalogue,
            ),
      planning: api == null
          ? PlanningPersistantRepository(
              source: StockagePlanningSource(stockage.planning),
              stockage: stockage.planning,
            )
          : ApiPlanningRepository(api: api, stockage: stockage.planning),
      preferences: preferences,
      notifications: NotificationsLocales(),
      adminSecurise: AdminCodeSecurise(),
      gestionAcademique: AdminRepository(
        catalogue: stockage.catalogue,
        stockagePlanning: stockage.planning,
        administration: stockage.administration,
        listerPlannings: stockage.global.listerPlannings,
      ),
      scheduleApiClient: api,
    ),
  );
}

({
  StockagePlanning planning,
  CatalogueStockage catalogue,
  StockagePlanningGlobal global,
  StockageAdministration administration,
})
_creerStockage() {
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    final stockage = StockagePlanningSqflite();
    return (
      planning: stockage,
      catalogue: stockage,
      global: stockage,
      administration: stockage,
    );
  }
  final stockage = const StockagePlanningPreferences();
  return (
    planning: stockage,
    catalogue: stockage,
    global: stockage,
    administration: const AdministrationPreferences(),
  );
}
