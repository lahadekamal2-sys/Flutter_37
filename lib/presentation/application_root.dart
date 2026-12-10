import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../domain/repositories.dart';
import 'app_theme.dart';
import 'providers/reglages_provider.dart';
import 'splash_screen.dart';

class ApplicationRoot extends StatelessWidget {
  const ApplicationRoot({super.key});

  @override
  Widget build(BuildContext context) => Consumer<ReglagesProvider>(
    builder: (context, reglages, _) => MaterialApp(
      title: 'Emploi du temps FSO',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: switch (reglages.preferenceTheme) {
        ThemePreference.clair => ThemeMode.light,
        ThemePreference.sombre => ThemeMode.dark,
        ThemePreference.automatique => ThemeMode.system,
      },
      supportedLocales: const [Locale('fr'), Locale('en'), Locale('ar')],
      home: const SplashScreen(),
    ),
  );
}
