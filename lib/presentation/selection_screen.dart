import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../domain/entities/selection.dart';
import 'admin_screen.dart';
import 'app_theme.dart';
import 'fso_shell.dart';
import 'langues.dart';
import 'providers/reglages_provider.dart';
import 'widgets/fso_logo_mark.dart';

/// Écran de sélection du parcours — fiche §4 écran 1 : fond suivant le thème,
/// logo 88 px avec appui long vers la console d'administration cachée,
/// bulle université, carte unifiée à sélecteurs en cascade, CTA CONTINUER.
class SelectionScreen extends StatefulWidget {
  const SelectionScreen({super.key});

  @override
  State<SelectionScreen> createState() => _SelectionScreenState();
}

class _SelectionScreenState extends State<SelectionScreen>
    with SingleTickerProviderStateMixin {
  bool? _memoriserProfil;
  late final AnimationController _entryController;
  late final Animation<double> _headerEntry;
  late final Animation<double> _carteEntry;
  late final Animation<double> _ctaEntry;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _headerEntry = _entry(0, 0.22);
    _carteEntry = _entry(0.22, 0.55);
    _ctaEntry = _entry(0.55, 0.85);
    _entryController.forward();
  }

  Animation<double> _entry(double start, double end) => CurvedAnimation(
    parent: _entryController,
    curve: Interval(start, end, curve: Curves.easeOutCubic),
  );

  Widget _enter(Animation<double> animation, Widget child) {
    final position = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(animation);
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(position: position, child: child),
    );
  }

  @override
  void dispose() {
    _entryController.dispose();
    super.dispose();
  }

  Future<void> _continuer(
    BuildContext context, {
    required bool memoriserProfil,
  }) async {
    try {
      await context.read<ReglagesProvider>().validerSelection(
        profilMemorise: memoriserProfil,
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Impossible d’enregistrer la sélection : $error'),
        ),
      );
      return;
    }
    if (!context.mounted) return;
    // pushAndRemoveUntil : l'ancienne coque (ouverte avant « Modifier »)
    // disparaît, sinon les onglets affichent une flèche retour parasite.
    Navigator.pushAndRemoveUntil(
      context,
      PageRouteBuilder<void>(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const FsoShell(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: AppMotion.page,
      ),
      (route) => false,
    );
  }

  void _ouvrirConsoleAdmin() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => const AdminScreen(),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: AppMotion.page,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reglages = context.watch<ReglagesProvider>();

    if (!reglages.pret) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (reglages.erreur != null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Impossible de charger les filières et groupes.'),
                  const SizedBox(height: 8),
                  Text(
                    '${reglages.erreur}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: reglages.charger,
                    child: Text(t(context, 'Réessayer')),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final selection = reglages.selection!;

    final theme = Theme.of(context);
    final secondaire =
        theme.textTheme.bodyMedium?.color ?? theme.colorScheme.onSurface;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, contraintes) {
            final compact = contraintes.maxHeight < 680;
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: contraintes.maxHeight > 32
                      ? contraintes.maxHeight - 32
                      : contraintes.maxHeight,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Padding(
                      padding: EdgeInsets.all(compact ? 14 : 22),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _enter(
                            _headerEntry,
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Appui long = console d'administration
                                // cachée ; le simple tap ne déclenche rien.
                                GestureDetector(
                                  onLongPress: _ouvrirConsoleAdmin,
                                  child: const FsoLogoMark(taille: 88),
                                ),
                                SizedBox(height: compact ? 14 : 20),
                                _bulleUniversite(context),
                                SizedBox(height: compact ? 12 : 20),
                                Text(
                                  'Faculté des Sciences d’Oujda',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: secondaire,
                                    fontSize: 14,
                                  ),
                                ),
                                SizedBox(height: compact ? 4 : 8),
                                Text(
                                  t(
                                    context,
                                    'Choisissez votre filière, votre semestre et votre groupe.',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: compact ? 14 : 22),
                          _enter(
                            _carteEntry,
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _carteSelecteurs(context, selection, reglages),
                                const SizedBox(height: 10),
                                CheckboxListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  controlAffinity:
                                      ListTileControlAffinity.leading,
                                  value:
                                      _memoriserProfil ??
                                      reglages.profilMemorise,
                                  title: Text(
                                    t(context, 'Mémoriser mon profil'),
                                    style: TextStyle(
                                      color: theme.colorScheme.onSurface,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    t(
                                      context,
                                      'Rouvrir directement mon planning sur cet appareil.',
                                    ),
                                    style: TextStyle(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  onChanged: (value) {
                                    if (value == null) return;
                                    setState(() => _memoriserProfil = value);
                                  },
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: compact ? 12 : 20),
                          _enter(
                            _ctaEntry,
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: FsoPalette.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                onPressed: () => _continuer(
                                  context,
                                  memoriserProfil:
                                      _memoriserProfil ??
                                      reglages.profilMemorise,
                                ),
                                child: Text(
                                  t(context, 'CONTINUER'),
                                  style: const TextStyle(
                                    fontFamily: FsoTypographie.famille,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// Bulle blanche ajustée contenant uniquement « Université Mohammed Ier ».
  Widget _bulleUniversite(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      child: IntrinsicWidth(
        child: Container(
          key: const ValueKey('university-name-bubble'),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border.all(color: theme.colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(14),
            boxShadow: FsoPalette.ombreDouce(theme.brightness, blur: 8),
          ),
          child: Text(
            t(context, 'Université Mohammed Ier'),
            style: TextStyle(
              fontFamily: FsoTypographie.famille,
              color: theme.colorScheme.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  /// Carte unifiée : filière pleine largeur, semestre | groupe en deux
  /// colonnes séparées par un filet vertical (fiche §4 écran 1).
  Widget _carteSelecteurs(
    BuildContext context,
    Selection selection,
    ReglagesProvider reglages,
  ) {
    final theme = Theme.of(context);
    final contour = theme.colorScheme.outlineVariant;
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: contour),
        borderRadius: BorderRadius.circular(18),
        boxShadow: FsoPalette.ombreDouce(theme.brightness),
      ),
      child: Column(
        children: [
          _ligneSelection(
            context,
            label: t(context, 'Filière'),
            valeur: libelleFiliere(selection.filiere),
            onTap: () => _tiroirChoix(
              context,
              titre: t(context, 'Filière'),
              options: reglages.filieres,
              selectionnee: selection.filiere,
              libelle: (f) => libelleFiliere(f),
              onChoisi: (f) => reglages.choisir(filiere: f),
            ),
          ),
          Divider(height: 1, color: contour),
          Row(
            children: [
              Expanded(
                child: _ligneSelection(
                  context,
                  label: t(context, 'Semestre'),
                  valeur: selection.semestre,
                  onTap: () => _tiroirChoix(
                    context,
                    titre: t(context, 'Semestre'),
                    options: reglages.semestres,
                    selectionnee: selection.semestre,
                    libelle: (s) => s,
                    onChoisi: (s) => reglages.choisir(semestre: s),
                  ),
                ),
              ),
              Container(width: 1, height: 64, color: contour),
              Expanded(
                child: _ligneSelection(
                  context,
                  label: t(context, 'Groupe'),
                  valeur: selection.groupe,
                  onTap: () => _tiroirChoix(
                    context,
                    titre: t(context, 'Groupe'),
                    options: reglages.groupes,
                    selectionnee: selection.groupe,
                    libelle: (g) => g,
                    onChoisi: (g) => reglages.choisir(groupe: g),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _ligneSelection(
    BuildContext context, {
    required String label,
    required String valeur,
    required VoidCallback onTap,
  }) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: cs.onSurfaceVariant,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    valeur,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: cs.onSurface,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              color: cs.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  /// Tiroir du bas avec coches de sélection (fiche §4 écran 1).
  void _tiroirChoix(
    BuildContext context, {
    required String titre,
    required List<String> options,
    required String selectionnee,
    required String Function(String) libelle,
    required ValueChanged<String> onChoisi,
  }) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  titre,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (final option in options)
                        ListTile(
                          title: Text(
                            libelle(option),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          trailing: option == selectionnee
                              ? Icon(
                                  Icons.check_rounded,
                                  color: Theme.of(context).colorScheme.primary,
                                )
                              : null,
                          onTap: () {
                            onChoisi(option);
                            Navigator.pop(context);
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Libellé propre d'une filière, sans suffixe semestre/groupe inutile.
String libelleFiliere(String filiere) {
  final nettoyee = filiere
      .replaceAll(
        RegExp(r'\s*[-,|]?\s*\(?S[1-6]\)?', caseSensitive: false),
        ' ',
      )
      .replaceAll(RegExp(r'\s*[-,|]?\s*G\d+\s*$', caseSensitive: false), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'[-,|]\s*$'), '')
      .trim();
  return RegExp(
        r'^(.+?)\s+\1$',
        caseSensitive: false,
      ).firstMatch(nettoyee)?.group(1) ??
      nettoyee;
}
