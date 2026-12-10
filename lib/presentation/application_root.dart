import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalCupertinoLocalizations, GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../domain/repositories.dart';
import 'app_theme.dart';
import 'langues.dart';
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
      locale: reglages.langue.locale,
      supportedLocales: [for (final langue in Langue.values) langue.locale],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Diffuse la langue + force la direction RTL en arabe (fiche §3).
      builder: (context, enfant) => LangueCourante(
        langue: reglages.langue,
        child: Directionality(
          textDirection: reglages.langue.direction,
          child: enfant ?? const SizedBox.shrink(),
        ),
      ),
      home: const SplashScreen(),
    ),
  );
}
