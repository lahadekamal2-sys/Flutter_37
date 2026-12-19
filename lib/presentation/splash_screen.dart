import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'fso_shell.dart';
import 'providers/reglages_provider.dart';
import 'selection_screen.dart';
import 'ump_splash_animation.dart';

/// Écran de démarrage : l'écran suivant est construit dès le lancement,
/// sous l'intro (dans un [Stack]), puis révélé par un fondu de 220 ms. Il n'y
/// a donc aucun temps de chargement entre l'animation et l'application.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const Duration _dureeFondu = Duration(milliseconds: 220);

  bool _fondu = false;
  bool _retiree = false;

  void _lancerFondu() {
    if (_fondu || !mounted) return;
    setState(() => _fondu = true);
  }

  void _retirerIntro() {
    if (_retiree || !mounted) return;
    setState(() => _retiree = true);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Non cliquable tant que l'intro est affichée.
        IgnorePointer(ignoring: !_fondu, child: const _DestinationInitiale()),
        if (!_retiree)
          IgnorePointer(
            ignoring: _fondu,
            child: AnimatedOpacity(
              opacity: _fondu ? 0 : 1,
              duration: _dureeFondu,
              curve: Curves.easeOutCubic,
              onEnd: _retirerIntro,
              child: FsoSplashAnimation(onDone: _lancerFondu),
            ),
          ),
      ],
    );
  }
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
