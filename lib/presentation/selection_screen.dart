import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app_theme.dart';
import 'planning_screen.dart';
import 'providers/reglages_provider.dart';
import 'widgets/badge_donnees_provisoires.dart';

class SelectionScreen extends StatefulWidget {
  const SelectionScreen({super.key});

  @override
  State<SelectionScreen> createState() => _SelectionScreenState();
}

class _SelectionScreenState extends State<SelectionScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entryController;
  late final Animation<double> _headerEntry;
  late final Animation<double> _filiereEntry;
  late final Animation<double> _semestreEntry;
  late final Animation<double> _groupeEntry;
  late final Animation<double> _continueEntry;
  bool _memoriserProfil = false;
  bool _preferenceInitialisee = false;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _headerEntry = _entry(0, 0.18);
    _filiereEntry = _entry(0.18, 0.36);
    _semestreEntry = _entry(0.36, 0.54);
    _groupeEntry = _entry(0.54, 0.72);
    _continueEntry = _entry(0.72, 0.9);
    _entryController.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reglages = context.watch<ReglagesProvider>();
    if (!_preferenceInitialisee && reglages.pret) {
      _memoriserProfil = reglages.profilMemorise;
      _preferenceInitialisee = true;
    }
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

  Widget _animateChoice(Widget child) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 240),
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.97, end: 1).animate(animation),
        child: child,
      ),
    ),
    child: child,
  );

  @override
  void dispose() {
    _entryController.dispose();
    super.dispose();
  }

  Future<void> _continuer(BuildContext context) async {
    try {
      await context.read<ReglagesProvider>().validerSelection(
        profilMemorise: _memoriserProfil,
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
    Navigator.pushReplacement(
      context,
      PageRouteBuilder<void>(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const PlanningScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 200),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reglages = context.watch<ReglagesProvider>();

    if (!reglages.pret) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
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
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: reglages.charger,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final selection = reglages.selection!;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 680;
            final hauteurContenu = constraints.maxHeight > 32
                ? constraints.maxHeight - 32
                : constraints.maxHeight;
            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: 20,
                vertical: compact ? 8 : 16,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: hauteurContenu),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Padding(
                      padding: EdgeInsets.all(compact ? 14 : 22),
                      child: Column(
                        key: const ValueKey('selection-content'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _enter(
                            _headerEntry,
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: compact ? 92 : 118,
                                  height: compact ? 92 : 118,
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                      width: 2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: FsoPalette.textPrimaryLight
                                            .withValues(alpha: 0.2),
                                        blurRadius: 24,
                                        offset: Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: ClipOval(
                                    child: Image.asset(
                                      'assets/splash/logo-fso.jpg',
                                      fit: BoxFit.cover,
                                      semanticLabel: 'Logo de la Faculté des Sciences d’Oujda',
                                    ),
                                  ),
                                ),
                                SizedBox(height: compact ? 14 : 24),
                                const Text(
                                  'UNIVERSITÉ MOHAMMED PREMIER',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: FsoPalette.textSecondaryLight,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Emploi du Temps',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: compact ? 24 : 27,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                    color: colors.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  'Faculté des Sciences d’Oujda',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: colors.onSurfaceVariant,
                                    fontSize: 14,
                                  ),
                                ),
                                SizedBox(height: compact ? 4 : 8),
                                Text(
                                  'Choisissez votre filière, votre semestre et votre groupe.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: colors.onSurfaceVariant,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const BadgeDonneesProvisoires(),
                              ],
                            ),
                          ),
                          SizedBox(height: compact ? 14 : 22),
                          _enter(
                            _filiereEntry,
                            _animateChoice(
                              DropdownButtonFormField<String>(
                                key: ValueKey('filiere-${selection.filiere}'),
                                initialValue: selection.filiere,
                                isExpanded: true,
                                dropdownColor: colors.surface,
                                style: TextStyle(
                                  color: colors.onSurface,
                                  fontSize: 15,
                                ),
                                decoration: _decoration(context, 'Filière'),
                                items: reglages.filieres
                                    .map(
                                      (filiere) => DropdownMenuItem(
                                        value: filiere,
                                        child: Text(
                                          libelleFiliere(filiere),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) =>
                                    reglages.choisir(filiere: value),
                              ),
                            ),
                          ),
                          SizedBox(height: compact ? 8 : 14),
                          _enter(
                            _semestreEntry,
                            _animateChoice(
                              DropdownButtonFormField<String>(
                                key: ValueKey(
                                  'semestre-${selection.filiere}-${selection.semestre}',
                                ),
                                initialValue: selection.semestre,
                                isExpanded: true,
                                dropdownColor: colors.surface,
                                style: TextStyle(
                                  color: colors.onSurface,
                                  fontSize: 15,
                                ),
                                decoration: _decoration(context, 'Semestre'),
                                items: reglages.semestres
                                    .map(
                                      (semestre) => DropdownMenuItem(
                                        value: semestre,
                                        child: Text(semestre),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) =>
                                    reglages.choisir(semestre: value),
                              ),
                            ),
                          ),
                          SizedBox(height: compact ? 8 : 14),
                          _enter(
                            _groupeEntry,
                            _animateChoice(
                              DropdownButtonFormField<String>(
                                key: ValueKey('groupe-${selection.cle}'),
                                initialValue: selection.groupe,
                                isExpanded: true,
                                dropdownColor: colors.surface,
                                style: TextStyle(
                                  color: colors.onSurface,
                                  fontSize: 15,
                                ),
                                decoration: _decoration(context, 'Groupe'),
                                items: reglages.groupes
                                    .map(
                                      (groupe) => DropdownMenuItem(
                                        value: groupe,
                                        child: Text(groupe),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) =>
                                    reglages.choisir(groupe: value),
                              ),
                            ),
                          ),
                          SizedBox(height: compact ? 10 : 22),
                          _enter(
                            _continueEntry,
                            Column(
                              children: [
                                CheckboxListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  controlAffinity:
                                      ListTileControlAffinity.leading,
                                  title: const Text(
                                    'Mémoriser mon profil',
                                    style: TextStyle(fontSize: 13),
                                  ),
                                  value: _memoriserProfil,
                                  onChanged: (value) => setState(
                                    () => _memoriserProfil = value ?? false,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: double.infinity,
                                  height: 52,
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: colors.primary,
                                      foregroundColor: colors.onPrimary,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    onPressed: () => _continuer(context),
                                    child: const Text(
                                      'CONTINUER',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.1,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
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

  InputDecoration _decoration(BuildContext context, String label) {
    final colors = Theme.of(context).colorScheme;
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: colors.onSurfaceVariant),
      filled: true,
      fillColor: colors.surface.withValues(alpha: 0.94),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colors.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colors.primary, width: 1.5),
      ),
    );
  }
}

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
