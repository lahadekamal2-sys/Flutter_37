import 'package:material_ui/material_ui.dart';

class BadgeDonneesProvisoires extends StatelessWidget {
  const BadgeDonneesProvisoires({super.key});

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: couleurs.tertiaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'Données provisoires · à valider',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: couleurs.onTertiaryContainer,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
