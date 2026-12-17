import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Carte « verre dépoli » façon iOS : fond translucide, flou léger de ce qui
/// se trouve derrière, filet lumineux fin. Sans ombre portée.
class CarteVerre extends StatelessWidget {
  const CarteVerre({
    super.key,
    required this.child,
    this.rayon = 18,
    this.padding,
  });

  final Widget child;
  final double rayon;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final forme = BorderRadius.circular(rayon);
    return ClipRRect(
      borderRadius: forme,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: forme,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: sombre
                  ? [
                      Colors.white.withValues(alpha: 0.10),
                      Colors.white.withValues(alpha: 0.04),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.85),
                      Colors.white.withValues(alpha: 0.55),
                    ],
            ),
            border: Border.all(
              color: sombre
                  ? Colors.white.withValues(alpha: 0.12)
                  : Colors.black.withValues(alpha: 0.06),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
