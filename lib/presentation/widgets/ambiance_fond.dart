import 'package:material_ui/material_ui.dart';

/// Fond d'ambiance : deux halos de couleur très doux derrière le contenu.
/// Les cartes « verre » ont ainsi quelque chose à flouter et se distinguent
/// du fond, sans rien ajouter de bruyant.
class AmbianceFond extends StatelessWidget {
  const AmbianceFond({super.key});

  @override
  Widget build(BuildContext context) {
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final haut = sombre
        ? const Color(0xFF3B6FD8).withValues(alpha: 0.30)
        : const Color(0xFF7FB2FF).withValues(alpha: 0.42);
    final bas = sombre
        ? const Color(0xFF7C4DDB).withValues(alpha: 0.22)
        : const Color(0xFFB9A5FF).withValues(alpha: 0.34);
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.95, -0.85),
                  radius: 0.95,
                  colors: [haut, haut.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-1.0, 0.7),
                  radius: 0.9,
                  colors: [bas, bas.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
