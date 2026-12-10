import 'package:material_ui/material_ui.dart';

import '../../domain/entities/seance.dart';
import '../langues.dart';

/// Alerte visuelle : ancienne salle barrée, puis nouvelle salle.
class AlerteSalle extends StatelessWidget {
  const AlerteSalle({super.key, required this.seance});

  final Seance seance;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label:
          '${t(context, 'Salle modifiée :')} ${seance.ancienneSalle} '
          '${t(context, 'remplacée par')} ${seance.salle}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: colors.errorContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.warning_amber_rounded,
              size: 16,
              color: colors.onErrorContainer,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '${t(context, 'SALLE MODIFIÉE')}  '),
                    TextSpan(
                      text: seance.ancienneSalle,
                      style: const TextStyle(
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                    TextSpan(text: ' → ${seance.salle}'),
                  ],
                ),
                style: TextStyle(
                  color: colors.onErrorContainer,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
