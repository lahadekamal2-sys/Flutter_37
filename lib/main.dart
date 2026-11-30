import 'package:material_ui/material_ui.dart';

import 'presentation/app_theme.dart';
import 'presentation/integration_contracts.dart';
import 'presentation/selection_screen.dart';

void main() {
  runApp(const MonApp());
}

class MonApp extends StatefulWidget {
  const MonApp({
    super.key,
    this.planningRepository,
    this.preferencesRepository,
    this.adminAuthorizer,
    this.onAjouter,
    this.onModifier,
    this.onSupprimer,
    this.onRappelChanged,
  });

  final PlanningRepository? planningRepository;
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
  late final PreferencesRepository _preferencesRepository;
  late final AdminAuthorizer _adminAuthorizer;

  @override
  void initState() {
    super.initState();
    _planningRepository =
        widget.planningRepository ?? const LocalPlanningRepository();
    _preferencesRepository =
        widget.preferencesRepository ?? InMemoryPreferencesRepository();
    _adminAuthorizer = widget.adminAuthorizer ?? const LocalAdminAuthorizer();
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
