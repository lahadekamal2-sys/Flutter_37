import 'package:material_ui/material_ui.dart';

import '../langues.dart';

/// Blason de la faculté, détouré (fond transparent) : il se pose directement
/// sur le fond du thème, clair ou sombre, sans disque blanc ni bordure.
class FsoLogoMark extends StatelessWidget {
  const FsoLogoMark({super.key, this.taille = 40});

  final double taille;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: taille,
      height: taille,
      child: Image.asset(
        'assets/splash/logo-fso-transparent.png',
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        semanticLabel: t(context, 'Logo de la Faculté des Sciences d’Oujda'),
      ),
    );
  }
}
