import 'package:material_ui/material_ui.dart';

import '../langues.dart';

/// Blason de la faculté, détouré (fond transparent) : il se pose directement
/// sur le fond du thème, sans disque ni bordure : brun en clair, blanc en sombre.
class FsoLogoMark extends StatelessWidget {
  const FsoLogoMark({super.key, this.taille = 40});

  final double taille;

  @override
  Widget build(BuildContext context) {
    final sombre = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: taille,
      height: taille,
      child: Image.asset(
        'assets/splash/logo-fso-transparent.png',
        fit: BoxFit.contain,
        // Thème sombre : blason tout blanc (le détourage garde ses détails).
        color: sombre ? Colors.white : null,
        colorBlendMode: sombre ? BlendMode.srcIn : null,
        filterQuality: FilterQuality.high,
        semanticLabel: t(context, 'Logo de la Faculté des Sciences d’Oujda'),
      ),
    );
  }
}
