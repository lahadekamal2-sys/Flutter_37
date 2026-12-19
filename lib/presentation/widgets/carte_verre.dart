import 'package:material_ui/material_ui.dart';

/// Carte légèrement translucide façon iOS : fond semi-transparent et filet
/// fin, sans flou ni ombre (léger et fluide, même dans une longue liste).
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
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(rayon),
        color: sombre
            ? Colors.white.withValues(alpha: 0.07)
            : Colors.white.withValues(alpha: 0.82),
        border: Border.all(
          color: sombre
              ? Colors.white.withValues(alpha: 0.10)
              : Colors.black.withValues(alpha: 0.07),
        ),
      ),
      child: child,
    );
  }
}
