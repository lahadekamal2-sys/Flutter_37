import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'accueil_screen.dart';
import 'animations.dart';
import 'app_theme.dart';
import 'langues.dart';
import 'notifications_screen.dart';
import 'parametres_screen.dart';
import 'planning_screen.dart';
import 'profil_screen.dart';
import 'selection_screen.dart';
import '../domain/entities/selection.dart';
import '../domain/regles/regles_planning.dart';
import 'providers/planning_provider.dart';
import 'providers/rappels_provider.dart';
import 'providers/reglages_provider.dart';
import 'widgets/fso_logo_mark.dart';

/// Coquille de navigation — fiche technique §3.
///
/// Mobile (< 860 px) : barre basse fondue bord-à-bord, translucide (94 %),
/// flou 16, filet supérieur 1 px, aucune pilule de surbrillance.
/// Tablette et bureau (≥ 860 px) : barre latérale fixe de 246 px.
class FsoShell extends StatefulWidget {
  const FsoShell({super.key});

  @override
  State<FsoShell> createState() => _FsoShellState();
}

class _FsoShellState extends State<FsoShell> with WidgetsBindingObserver {
  static const double seuilBureau = 860;
  static const double largeurLaterale = 246;

  int _onglet = 0;
  Selection? _selectionChargee;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Le planning doit être chargé dès l'ouverture de la coquille : les
    // tuiles « Aujourd'hui » s'appuient sur les données locales.
    WidgetsBinding.instance.addPostFrameCallback((_) => _synchroniser());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final selection = context.read<ReglagesProvider>().selection;
    if (selection != null && selection != _selectionChargee) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _synchroniser());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_synchroniser());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Recharge les données locales et resynchronise les rappels (fiche §4 —
  /// pull-to-refresh de l'accueil ; mêmes règles au démarrage).
  Future<void> _synchroniser() async {
    if (!mounted) return;
    final selection = context.read<ReglagesProvider>().selection;
    if (selection == null) return;
    _selectionChargee = selection;
    final planning = context.read<PlanningProvider>();
    final rappels = context.read<RappelsProvider>();
    final ancien = copierPlanning(planning.seances);
    await planning.charger(selection);
    if (planning.erreur != null || planning.selection != selection) return;
    try {
      await rappels.enregistrerModifications(
        selection: selection,
        ancien: ancien,
        nouveau: planning.seances,
      );
      await rappels.synchroniser(selection, planning.seances);
    } catch (_) {
      // Les rappels sont renouvelés à la prochaine ouverture.
    }
  }

  void _allerVers(int onglet) => setState(() => _onglet = onglet);

  void _changerSelection() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => const SelectionScreen(),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: AppMotion.page,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reglages = context.watch<ReglagesProvider>();
    final alertesNonLues = context
        .watch<RappelsProvider>()
        .nombreAlertesNonLues;
    final selection = reglages.selection!;
    final laterale = MediaQuery.sizeOf(context).width >= seuilBureau;

    Widget contenu = switch (_onglet) {
      0 => AccueilScreen(
        selection: selection,
        onVoirSemaine: () => _allerVers(1),
        onChangerGroupe: _changerSelection,
      ),
      1 => const PlanningScreen(),
      2 => const NotificationsScreen(),
      3 => ProfilScreen(
        selection: selection,
        onOpenSettings: () => _allerVers(4),
        onChangeSelection: _changerSelection,
      ),
      _ => const ParametresScreen(),
    };

    return Scaffold(
      body: Row(
        children: [
          if (laterale)
            _BarreLaterale(
              onglet: _onglet,
              alertesNonLues: alertesNonLues,
              onOnglet: _allerVers,
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: AppMotion.page,
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.015),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: KeyedSubtree(
                key: ValueKey('onglet-$_onglet'),
                child: contenu,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: laterale
          ? null
          : _BarreBasse(
              onglet: _onglet,
              alertesNonLues: alertesNonLues,
              onOnglet: _allerVers,
            ),
    );
  }
}

/// Un onglet de la barre basse : icône + label 9.5 px, actif signalé
/// uniquement par la couleur primaire, la graisse w700 et l'icône pleine.
class _OngletBasse extends StatelessWidget {
  const _OngletBasse({
    required this.actif,
    required this.label,
    required this.onTap,
    this.icone,
    this.iconeActive,
    this.badge = 0,
  });

  final bool actif;
  final String label;
  final VoidCallback onTap;
  final IconData? icone;
  final IconData? iconeActive;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    final primaire = couleurs.primary;
    final attenuer = couleurs.onSurfaceVariant;

    Widget iconeCourante;
    if (actif && iconeActive != null) {
      iconeCourante = Icon(iconeActive, color: primaire, size: 23);
    } else {
      iconeCourante = Icon(icone, color: actif ? primaire : attenuer, size: 23);
    }
    iconeCourante = RebondBadge(
      valeur: badge,
      child: badge > 0
          ? Badge(
              isLabelVisible: true,
              label: Text('$badge'),
              backgroundColor: FsoPalette.redAccent,
              textStyle: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
              child: iconeCourante,
            )
          : iconeCourante,
    );

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              iconeCourante,
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: FsoTypographie.famille,
                  fontSize: 9.5,
                  fontWeight: actif ? FontWeight.w700 : FontWeight.w500,
                  color: actif ? primaire : attenuer,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Barre basse fusionnée : translucide 94 % sur le fond de la page, flou 16,
/// filet supérieur 1 px (fiche §3).
class _BarreBasse extends StatelessWidget {
  const _BarreBasse({
    required this.onglet,
    required this.alertesNonLues,
    required this.onOnglet,
  });

  final int onglet;
  final int alertesNonLues;
  final ValueChanged<int> onOnglet;

  @override
  Widget build(BuildContext context) {
    final canvas = Theme.of(context).scaffoldBackgroundColor;
    final contour = Theme.of(context).colorScheme.outlineVariant;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          decoration: BoxDecoration(
            color: canvas.withValues(alpha: 0.94),
            border: Border(top: BorderSide(color: contour)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  _OngletBasseAvecIcone(
                    actif: onglet == 0,
                    label: t(context, "Aujourd'hui"),
                    onTap: () => onOnglet(0),
                    icone: _MergedDateBadgeIcon(actif: onglet == 0),
                  ),
                  _OngletBasse(
                    actif: onglet == 1,
                    label: t(context, 'Planning'),
                    onTap: () => onOnglet(1),
                    icone: Icons.calendar_month_outlined,
                    iconeActive: Icons.calendar_month_rounded,
                  ),
                  _OngletBasse(
                    actif: onglet == 2,
                    label: t(context, 'Alertes'),
                    onTap: () => onOnglet(2),
                    icone: Icons.notifications_none_rounded,
                    iconeActive: Icons.notifications_rounded,
                    badge: alertesNonLues,
                  ),
                  _OngletBasse(
                    actif: onglet == 3,
                    label: t(context, 'Profil'),
                    onTap: () => onOnglet(3),
                    icone: Icons.person_outline_rounded,
                    iconeActive: Icons.person_rounded,
                  ),
                  _OngletBasse(
                    actif: onglet == 4,
                    label: t(context, 'Paramètres'),
                    onTap: () => onOnglet(4),
                    icone: Icons.settings_outlined,
                    iconeActive: Icons.settings_rounded,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Onglet avec icône personnalisée (calendrier fusionné du jour réel).
class _OngletBasseAvecIcone extends StatelessWidget {
  const _OngletBasseAvecIcone({
    required this.actif,
    required this.label,
    required this.icone,
    required this.onTap,
  });

  final bool actif;
  final String label;
  final Widget icone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: 23, child: Center(child: icone)),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: FsoTypographie.famille,
                  fontSize: 9.5,
                  fontWeight: actif ? FontWeight.w700 : FontWeight.w500,
                  color: actif ? couleurs.primary : couleurs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Barre latérale fixe 246 px (≥ 860 px) : en-tête logo + « FSO Oujda »,
/// boutons verticaux à coins 12 px, badge aligné à droite (fiche §3).
class _BarreLaterale extends StatelessWidget {
  const _BarreLaterale({
    required this.onglet,
    required this.alertesNonLues,
    required this.onOnglet,
  });

  final int onglet;
  final int alertesNonLues;
  final ValueChanged<int> onOnglet;

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    return Container(
      width: _FsoShellState.largeurLaterale,
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        border: Border(right: BorderSide(color: couleurs.outlineVariant)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                const FsoLogoMark(taille: 38),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    t(context, 'FSO Oujda'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _BoutonLateral(
            actif: onglet == 0,
            label: t(context, "Aujourd'hui"),
            icone: onglet == 0 ? Icons.home_rounded : Icons.home_outlined,
            onTap: () => onOnglet(0),
          ),
          _BoutonLateral(
            actif: onglet == 1,
            label: t(context, 'Planning'),
            icone: Icons.calendar_month_outlined,
            onTap: () => onOnglet(1),
          ),
          _BoutonLateral(
            actif: onglet == 2,
            label: t(context, 'Alertes'),
            icone: Icons.notifications_none_rounded,
            badge: alertesNonLues,
            onTap: () => onOnglet(2),
          ),
          _BoutonLateral(
            actif: onglet == 3,
            label: t(context, 'Profil'),
            icone: Icons.person_outline_rounded,
            onTap: () => onOnglet(3),
          ),
          _BoutonLateral(
            actif: onglet == 4,
            label: t(context, 'Paramètres'),
            icone: Icons.settings_outlined,
            onTap: () => onOnglet(4),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

class _BoutonLateral extends StatelessWidget {
  const _BoutonLateral({
    required this.actif,
    required this.label,
    required this.icone,
    required this.onTap,
    this.badge = 0,
  });

  final bool actif;
  final String label;
  final IconData icone;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: actif ? couleurs.secondaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(
                  icone,
                  size: 21,
                  color: actif ? couleurs.primary : couleurs.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: FsoTypographie.famille,
                      fontSize: 13,
                      fontWeight: actif ? FontWeight.w700 : FontWeight.w500,
                      color: actif ? couleurs.primary : couleurs.onSurface,
                    ),
                  ),
                ),
                if (badge > 0) ...[
                  const SizedBox(width: 6),
                  RebondBadge(
                    valeur: badge,
                    child: Badge(
                      isLabelVisible: true,
                      label: Text('$badge'),
                      backgroundColor: FsoPalette.redAccent,
                      textStyle: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Icône calendrier fusionnée — fiche §3 : barre supérieure + numéro du jour
/// réel centré ; contour fin quand inactif, remplie accent quand active.
class _MergedDateBadgeIcon extends StatefulWidget {
  const _MergedDateBadgeIcon({required this.actif});

  final bool actif;

  @override
  State<_MergedDateBadgeIcon> createState() => _MergedDateBadgeIconState();
}

class _MergedDateBadgeIconState extends State<_MergedDateBadgeIcon> {
  late DateTime _jour = DateTime.now();
  Timer? _minuteur;

  @override
  void initState() {
    super.initState();
    _programmerProchainJour();
  }

  void _programmerProchainJour() {
    final maintenant = DateTime.now();
    final prochainJour = DateTime(
      maintenant.year,
      maintenant.month,
      maintenant.day + 1,
    );
    _minuteur = Timer(prochainJour.difference(maintenant), () {
      if (!mounted) return;
      setState(() => _jour = DateTime.now());
      _programmerProchainJour();
    });
  }

  @override
  void dispose() {
    _minuteur?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    return CustomPaint(
      size: const Size(23, 23),
      painter: _MergedDateBadgePainter(
        actif: widget.actif,
        accent: couleurs.primary,
        contour: widget.actif ? couleurs.primary : couleurs.onSurfaceVariant,
        chiffre: _jour.day,
      ),
    );
  }
}

class _MergedDateBadgePainter extends CustomPainter {
  const _MergedDateBadgePainter({
    required this.actif,
    required this.accent,
    required this.contour,
    required this.chiffre,
  });

  final bool actif;
  final Color accent;
  final Color contour;
  final int chiffre;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Rect.fromLTWH(w * 0.08, h * 0.10, w * 0.84, h * 0.82);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(w * 0.16));

    final remplissage = Paint()
      ..color = actif ? accent : Colors.transparent
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rrect, remplissage);

    final trait = Paint()
      ..color = contour
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.07;
    canvas.drawRRect(rrect, trait);

    // Barre supérieure du calendrier.
    final barre = Paint()
      ..color = actif ? Colors.white.withValues(alpha: 0.9) : contour
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.07;
    canvas.drawLine(
      Offset(rect.left + w * 0.02, rect.top + h * 0.20),
      Offset(rect.right - w * 0.02, rect.top + h * 0.20),
      barre,
    );

    // Numéro du jour réel, centré.
    final peintre = TextPainter(
      text: TextSpan(
        text: '$chiffre',
        style: TextStyle(
          fontSize: w * 0.5,
          fontWeight: FontWeight.w800,
          color: actif ? Colors.white : accent,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    peintre.paint(
      canvas,
      Offset(
        rect.center.dx - peintre.width / 2,
        rect.center.dy + h * 0.10 - peintre.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _MergedDateBadgePainter ancien) =>
      ancien.actif != actif ||
      ancien.chiffre != chiffre ||
      ancien.contour != contour;
}
