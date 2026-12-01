import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'data/api_planning_repository.dart';
import 'presentation/app_theme.dart';
import 'presentation/integration_contracts.dart';
import 'presentation/selection_screen.dart';

const _useDemoData = bool.fromEnvironment('USE_DEMO_DATA', defaultValue: true);
const _scheduleApiUrl = String.fromEnvironment('SCHEDULE_API_URL');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');
  runApp(const MonApp());
}

class MonApp extends StatefulWidget {
  const MonApp({
    super.key,
    this.planningRepository,
    this.catalogueRepository,
    this.preferencesRepository,
    this.adminAuthorizer,
    this.onAjouter,
    this.onModifier,
    this.onSupprimer,
    this.onRappelChanged,
  });

  final PlanningRepository? planningRepository;
  final CatalogueRepository? catalogueRepository;
  final PreferencesRepository? preferencesRepository;
  final AdminAuthorizer? adminAuthorizer;
  final AjouterSeanceCallback? onAjouter;
  final ModifierSeanceCallback? onModifier;
  final SupprimerSeanceCallback? onSupprimer;
  final RappelChangedCallback? onRappelChanged;

  @override
  State<MonApp> createState() => _MonAppState();
}

class _MonAppState extends State<MonApp> {
  final _themeMode = ValueNotifier<ThemeMode>(ThemeMode.dark);
  final _notificationsEnabled = ValueNotifier<bool>(true);
  late final PlanningRepository _planningRepository;
  late final CatalogueRepository _catalogueRepository;
  late final PreferencesRepository _preferencesRepository;
  late final AdminAuthorizer _adminAuthorizer;

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('fr_FR');
    _planningRepository = widget.planningRepository ??
        (_useDemoData
            ? const LocalPlanningRepository()
            : ApiPlanningRepository(baseUrl: _scheduleApiUrl));
    _catalogueRepository = widget.catalogueRepository ??
        (_useDemoData
            ? const LocalPlanningRepository()
            : ApiPlanningRepository(baseUrl: _scheduleApiUrl));
    _preferencesRepository =
        widget.preferencesRepository ?? InMemoryPreferencesRepository();
    _adminAuthorizer = widget.adminAuthorizer ??
        (_useDemoData
            ? const LocalAdminAuthorizer()
            : const SheetManagedAdminAuthorizer());
  }

  @override
  void dispose() {
    _themeMode.dispose();
    _notificationsEnabled.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _themeMode,
      builder: (context, themeMode, _) => MaterialApp(
        title: 'Emploi du Temps FSO',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        home: SelectionScreen(
          themeMode: _themeMode,
          notificationsEnabled: _notificationsEnabled,
          planningRepository: _planningRepository,
          catalogueRepository: _catalogueRepository,
          preferencesRepository: _preferencesRepository,
          adminAuthorizer: _adminAuthorizer,
          onAjouter: widget.onAjouter,
          onModifier: widget.onModifier,
          onSupprimer: widget.onSupprimer,
          onRappelChanged: widget.onRappelChanged,
        ),
      ),
    );
  }
}
