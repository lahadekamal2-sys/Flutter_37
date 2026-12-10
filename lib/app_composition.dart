import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'domain/repositories.dart';
import 'presentation/application_root.dart';
import 'presentation/providers/planning_provider.dart';
import 'presentation/providers/rappels_provider.dart';
import 'presentation/providers/reglages_provider.dart';

class FsoApplication extends StatelessWidget {
  const FsoApplication({
    super.key,
    required this.catalogue,
    required this.planning,
    required this.preferences,
    required this.notifications,
    required this.adminAuthorizer,
    this.child,
  });

  final CatalogueRepository catalogue;
  final PlanningRepository planning;
  final PreferencesRepository preferences;
  final ServiceNotifications notifications;
  final AdminAuthorizer adminAuthorizer;
  final Widget? child;

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      Provider<AdminAuthorizer>.value(value: adminAuthorizer),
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
