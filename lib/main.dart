import 'package:material_ui/material_ui.dart';

import 'presentation/app_theme.dart';
import 'presentation/selection_screen.dart';

void main() {
  runApp(const MonApp());
}

class MonApp extends StatefulWidget {
  const MonApp({super.key});

  @override
  State<MonApp> createState() => _MonAppState();
}

class _MonAppState extends State<MonApp> {
  final _themeMode = ValueNotifier<ThemeMode>(ThemeMode.dark);
  final _notificationsEnabled = ValueNotifier<bool>(true);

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
        ),
      ),
    );
  }
}
