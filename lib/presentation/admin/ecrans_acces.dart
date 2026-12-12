part of '../admin_screen.dart';

/// Écran de configuration du premier code (épuré, fiche §4 écran 8).
class _EcranConfiguration extends StatefulWidget {
  const _EcranConfiguration({required this.onValider});

  final void Function(String code, String confirmation) onValider;

  @override
  State<_EcranConfiguration> createState() => _EcranConfigurationState();
}

class _EcranConfigurationState extends State<_EcranConfiguration> {
  final _code = TextEditingController();
  final _confirmation = TextEditingController();
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(t(context, 'Administration FSO')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: t(context, 'Espace étudiant'),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: FsoLogoMark(taille: 56)),
                const SizedBox(height: 16),
                Text(
                  t(context, 'Configurer le code administrateur'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _code,
                  autofocus: true,
                  obscureText: !_visible,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: t(context, 'Code administrateur'),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _visible
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () => setState(() => _visible = !_visible),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _confirmation,
                  obscureText: !_visible,
                  decoration: InputDecoration(
                    labelText: t(context, 'Confirmer le code'),
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () =>
                      widget.onValider(_code.text, _confirmation.text),
                  child: Text(t(context, 'OK')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Écran de verrouillage épuré : logo + titre + champ mot de passe avec œil
/// + bouton Déverrouiller (fiche §4 écran 8).
class _EcranVerrouille extends StatefulWidget {
  const _EcranVerrouille({
    required this.blocageRestant,
    required this.onDeverrouiller,
  });

  final int blocageRestant;
  final void Function(String code) onDeverrouiller;

  @override
  State<_EcranVerrouille> createState() => _EcranVerrouilleState();
}

class _EcranVerrouilleState extends State<_EcranVerrouille> {
  final _controleur = TextEditingController();
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final bloque = widget.blocageRestant > 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(t(context, 'Administration FSO')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: t(context, 'Espace étudiant'),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: FsoLogoMark(taille: 56)),
                const SizedBox(height: 16),
                Text(
                  t(context, 'Administration FSO'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _controleur,
                  autofocus: !bloque,
                  obscureText: !_visible,
                  enabled: !bloque,
                  onSubmitted: bloque
                      ? null
                      : (valeur) => widget.onDeverrouiller(valeur),
                  decoration: InputDecoration(
                    labelText: t(context, 'Code administrateur'),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _visible
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () => setState(() => _visible = !_visible),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: bloque
                      ? null
                      : () => widget.onDeverrouiller(_controleur.text),
                  child: Text(
                    bloque
                        ? '${t(context, 'Réessayer')} dans '
                              '${widget.blocageRestant} s'
                        : t(context, 'Déverrouiller'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
