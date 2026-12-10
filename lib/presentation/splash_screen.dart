import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'fso_shell.dart';
import 'langues.dart';
import 'providers/reglages_provider.dart';
import 'selection_screen.dart';
import 'ump_splash_animation.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _navigating = false;

  void _openInitialScreen() {
    if (_navigating || !mounted) return;
    _navigating = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const _DestinationInitiale(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 180),
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      UmpSplashAnimation(onDone: _openInitialScreen);
}

class _DestinationInitiale extends StatelessWidget {
  const _DestinationInitiale();

  @override
  Widget build(BuildContext context) => Consumer<ReglagesProvider>(
    builder: (context, reglages, _) {
      if (!reglages.pret) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (reglages.erreur != null || !reglages.profilMemorise) {
        return const SelectionScreen();
      }
      return const FsoShell();
    },
  );
}
