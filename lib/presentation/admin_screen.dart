import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:provider/provider.dart';

import '../data/admin_code.dart';
import '../domain/entities/local.dart';
import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import '../domain/regles/regles_planning.dart';
import '../domain/repositories.dart';
import 'ajouter_seance_screen.dart';
import 'animations.dart';
import 'app_theme.dart';
import 'langues.dart';
import 'providers/planning_provider.dart';
import 'providers/rappels_provider.dart';
import 'widgets/alerte_salle.dart';
import 'widgets/fso_logo_mark.dart';

part 'admin/ecrans_acces.dart';
part 'admin/onglet_apercu.dart';
part 'admin/onglet_filieres.dart';
part 'admin/onglet_seances.dart';
part 'admin/onglet_locaux.dart';
part 'admin/onglet_systeme.dart';

enum _EtatAcces { chargement, aConfigurer, verrouille, ouvert }

/// Console d'administration FSO — fiche §4 écran 8 : configuration locale du
/// code à la première ouverture, vérification SHA-256 salée, blocage
/// temporaire après échecs répétés, verrouillage automatique après 5 min
/// d'inactivité, TabBar de 5 onglets.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  _EtatAcces _etat = _EtatAcces.chargement;
  int _blocageRestant = 0;
  Timer? _compteRebours;
  DateTime _derniereActivite = DateTime.now();
  Timer? _surveillanceInactivite;

  @override
  void initState() {
    super.initState();
    _chargerEtat();
  }

  @override
  void dispose() {
    _compteRebours?.cancel();
    _surveillanceInactivite?.cancel();
    super.dispose();
  }

  AdminCodeSecurise get _code => context.read<AdminCodeSecurise>();

  Future<void> _chargerEtat() async {
    final configure = await _code.estConfigure;
    final blocage = await _code.blocageRestant;
    if (!mounted) return;
    setState(() {
      _etat = configure ? _EtatAcces.verrouille : _EtatAcces.aConfigurer;
      _blocageRestant = blocage;
    });
    _demarrerRebours();
  }

  void _demarrerRebours() {
    _compteRebours?.cancel();
    if (_blocageRestant <= 0) return;
    _compteRebours = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() => _blocageRestant = (_blocageRestant - 1).clamp(0, 1 << 30));
      if (_blocageRestant == 0) timer.cancel();
    });
  }

  void _noterActivite() => _derniereActivite = DateTime.now();

  void _surveillerInactivite() {
    _surveillanceInactivite?.cancel();
    _derniereActivite = DateTime.now();
    _surveillanceInactivite = Timer.periodic(const Duration(seconds: 15), (
      timer,
    ) {
      if (!mounted) return timer.cancel();
      if (DateTime.now().difference(_derniereActivite) >=
          const Duration(minutes: 5)) {
        // Verrouillage automatique après 5 min d'inactivité.
        timer.cancel();
        setState(() {
          _etat = _EtatAcces.verrouille;
          _blocageRestant = 0;
        });
      }
    });
  }

  Future<void> _deverrouiller(String code) async {
    final messager = ScaffoldMessenger.of(context);
    final resultat = await _code.verifier(code);
    if (!mounted) return;
    switch (resultat) {
      case ResultatVerification.reussi:
        setState(() => _etat = _EtatAcces.ouvert);
        _surveillerInactivite();
      case ResultatVerification.echec:
        messager.showSnackBar(
          SnackBar(content: Text(t(context, 'Code incorrect'))),
        );
      case ResultatVerification.bloque:
        final blocage = await _code.blocageRestant;
        if (!mounted) return;
        setState(() => _blocageRestant = blocage);
        _demarrerRebours();
        messager.showSnackBar(
          SnackBar(content: Text('${t(context, 'Réessayer')} : $blocage s.')),
        );
    }
  }

  Future<void> _configurer(String code, String confirmation) async {
    final messager = ScaffoldMessenger.of(context);
    if (code.trim().length < 4) {
      messager.showSnackBar(
        SnackBar(content: const Text('Minimum 4 caractères.')),
      );
      return;
    }
    if (code != confirmation) {
      messager.showSnackBar(
        const SnackBar(content: Text('Les deux codes ne correspondent pas.')),
      );
      return;
    }
    try {
      await _code.configurer(code);
      if (!mounted) return;
      setState(() => _etat = _EtatAcces.ouvert);
      _surveillerInactivite();
    } catch (erreur) {
      messager.showSnackBar(SnackBar(content: Text('$erreur')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return switch (_etat) {
      _EtatAcces.chargement => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      _EtatAcces.aConfigurer => _EcranConfiguration(onValider: _configurer),
      _EtatAcces.verrouille => _EcranVerrouille(
        blocageRestant: _blocageRestant,
        onDeverrouiller: _deverrouiller,
      ),
      _EtatAcces.ouvert => Listener(
        onPointerDown: (_) => _noterActivite(),
        child: _ConsoleAdmin(
          onVerrouiller: () {
            _surveillanceInactivite?.cancel();
            setState(() {
              _etat = _EtatAcces.verrouille;
              _blocageRestant = 0;
            });
          },
        ),
      ),
    };
  }
}

/// Console déverrouillée : AppBar « Administration FSO », retour Espace
/// étudiant, cadenas Verrouiller, TabBar scrollable à 5 onglets.
class _ConsoleAdmin extends StatelessWidget {
  const _ConsoleAdmin({required this.onVerrouiller});

  final VoidCallback onVerrouiller;

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(t(context, 'Administration FSO')),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: t(context, 'Espace étudiant'),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.lock_outline),
              tooltip: t(context, 'Verrouiller'),
              onPressed: onVerrouiller,
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: couleurs.primary,
            unselectedLabelColor: couleurs.onSurfaceVariant,
            tabs: [
              Tab(text: t(context, 'Aperçu')),
              Tab(text: t(context, 'Filières')),
              Tab(text: t(context, 'Séances')),
              Tab(text: t(context, 'Locaux')),
              Tab(text: t(context, 'Système')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            const _OngletApercu(),
            _OngletFilieres(),
            _OngletSeances(),
            const _OngletLocaux(),
            const _OngletSysteme(),
          ],
        ),
      ),
    );
  }
}

/// Interface monochrome ardoise : cartes KPI, listes simples, accent bleu
/// réservé aux actions principales, rouge réservé aux suppressions/erreurs.
Color _encreAdmin(BuildContext context) =>
    Theme.of(context).colorScheme.onSurface;

Widget _carteAdmin(BuildContext context, Widget child, {EdgeInsets? padding}) {
  final couleurs = Theme.of(context).colorScheme;
  return Container(
    width: double.infinity,
    padding: padding ?? const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: couleurs.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: couleurs.outlineVariant),
    ),
    child: child,
  );
}

Text _titreCarteAdmin(BuildContext context, String texte) =>
    Text(texte, style: Theme.of(context).textTheme.titleSmall);
