import 'package:material_ui/material_ui.dart';

import '../langues.dart';

/// Blason de la faculté en avatar circulaire — fiche §2 (FsoLogoMark) :
/// fond blanc, bordure fine, aucune répétition décorative.
class FsoLogoMark extends StatelessWidget {
  const FsoLogoMark({super.key, this.taille = 40});

  final double taille;

  @override
  Widget build(BuildContext context) {
    final contour = Theme.of(context).colorScheme.outlineVariant;
    return Container(
      width: taille,
      height: taille,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: contour, width: 1),
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/splash/logo-fso.jpg',
          fit: BoxFit.cover,
          semanticLabel: t(context, 'Logo de la Faculté des Sciences d’Oujda'),
        ),
      ),
    );
  }
}
