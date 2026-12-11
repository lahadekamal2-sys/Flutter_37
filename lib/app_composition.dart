import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/admin_code.dart';
import 'data/schedule_api_client.dart';
import '../domain/repositories.dart';
import 'presentation/application_root.dart';
import 'presentation/providers/planning_provider.dart';
import 'presentation/providers/rappels_provider.dart';
import 'presentation/providers/reglages_provider.dart';

/// Assemblage des dépendances et des providers de l'application.
class FsoApplication extends StatelessWidget {
  const FsoApplication({
    super.key,
    required this.catalogue,
    required this.planning,
    required this.preferences,
    required this.notifications,
    required this.adminSecurise,
    required this.gestionAcademique,
    this.scheduleApiClient,
    this.child,
  });

  final CatalogueRepository catalogue;
  final PlanningRepository planning;
  final PreferencesRepository preferences;
  final ServiceNotifications notifications;
  final AdminCodeSecurise adminSecurise;
  final GestionAcademique gestionAcademique;
  final ScheduleApiClient? scheduleApiClient;
  final Widget? child;

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      Provider<AdminCodeSecurise>.value(value: adminSecurise),
      Provider<GestionAcademique>.value(value: gestionAcademique),
      Provider<ScheduleApiClient?>.value(value: scheduleApiClient),
      ChangeNotifierProvider(
        create: (_) =>
            ReglagesProvider(preferences: preferences, catalogue: catalogue)
              ..charger(),
      ),
      ChangeNotifierProvider(create: (_) => PlanningProvider(planning)),
      ChangeNotifierProvider(
        create: (_) => RappelsProvider(
          preferences: preferences,
          notifications: notifications,
        )..charger(),
      ),
    ],
    child: child ?? const ApplicationRoot(),
  );
}
