import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';

/// Sélecteur à segments façon iOS : une pastille glisse d'un choix à l'autre
/// (au lieu de changer de couleur d'un coup) et le texte s'adapte en douceur.
class SegmentCoulissant extends StatelessWidget {
  const SegmentCoulissant({
    super.key,
    required this.libelles,
    required this.index,
    required this.onChanged,
    this.hauteur = 40,
  });

  final List<String> libelles;
  final int index;
  final ValueChanged<int> onChanged;
  final double hauteur;

  static const _duree = Duration(milliseconds: 260);

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final n = libelles.length;
    final position = n <= 1 ? 0.0 : -1 + 2 * index / (n - 1);
    return Container(
      height: hauteur,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: sombre ? FsoPalette.darkSegmentBg : FsoPalette.lightSegmentBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: _duree,
            curve: Curves.easeOutCubic,
            alignment: Alignment(position, 0),
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: sombre ? const Color(0xFF3B455A) : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: sombre ? 0.30 : 0.10,
                      ),
                      blurRadius: 6,
                      offset: const Offset(0, 1.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < n; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(i),
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: _duree,
                        curve: Curves.easeOutCubic,
                        style: TextStyle(
                          fontFamily: FsoTypographie.famille,
                          fontSize: 12.5,
                          fontWeight: i == index
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: i == index
                              ? couleurs.onSurface
                              : couleurs.onSurfaceVariant,
                        ),
                        child: Text(libelles[i]),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
