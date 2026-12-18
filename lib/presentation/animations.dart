import 'package:material_ui/material_ui.dart';

/// Durées et courbes communes à toutes les animations internes.
///
/// Règle : 150 à 300 ms pour une interaction, une seule courbe cohérente.
class FsoMouvement {
  static const Duration courte = Duration(milliseconds: 260);
  static const Duration appui = Duration(milliseconds: 120);
  static const Duration decalageCascade = Duration(milliseconds: 45);
  static const Curve courbe = Curves.easeOutCubic;
}

/// Fait apparaître [child] en fondu avec un léger glissement vers le haut.
///
/// Les éléments d'une liste s'enchaînent l'un après l'autre : le décalage
/// dépend de [index] (80 ms par rang, plafonné au 6e). L'animation ne joue
/// qu'à la création du widget : pour la rejouer (autre jour, autre groupe),
/// il suffit de changer sa `key`.
class ApparitionCascade extends StatefulWidget {
  const ApparitionCascade({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<ApparitionCascade> createState() => _ApparitionCascadeState();
}

class _ApparitionCascadeState extends State<ApparitionCascade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progression;

  @override
  void initState() {
    super.initState();
    final rang = widget.index > 5 ? 5 : widget.index;
    final decalageMs = rang * FsoMouvement.decalageCascade.inMilliseconds;
    final totalMs = decalageMs + FsoMouvement.courte.inMilliseconds;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );
    _progression = CurvedAnimation(
      parent: _controller,
      curve: Interval(decalageMs / totalMs, 1, curve: FsoMouvement.courbe),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Respecte le réglage système « réduire les animations ».
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    // FadeTransition + SlideTransition : l'opacité et le décalage sont
    // appliqués au dessin sans reconstruire le sous-arbre à chaque image, et
    // RepaintBoundary isole le contenu animé du reste de l'écran.
    return RepaintBoundary(
      child: FadeTransition(
        opacity: _progression,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(_progression),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Petit effet d'enfoncement : le contenu rétrécit à 98 % pendant l'appui.
///
/// Écoute simplement les pointeurs : ne gêne ni les taps ni le défilement.
class EffetAppui extends StatefulWidget {
  const EffetAppui({super.key, required this.child});

  final Widget child;

  @override
  State<EffetAppui> createState() => _EffetAppuiState();
}

class _EffetAppuiState extends State<EffetAppui> {
  bool _appuye = false;

  void _definir(bool valeur) {
    if (_appuye != valeur) setState(() => _appuye = valeur);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _definir(true),
      onPointerUp: (_) => _definir(false),
      onPointerCancel: (_) => _definir(false),
      child: AnimatedScale(
        scale: _appuye ? 0.98 : 1,
        duration: FsoMouvement.appui,
        curve: FsoMouvement.courbe,
        child: widget.child,
      ),
    );
  }
}

/// Illumine brièvement [child] en bleu quand [valeur] change
/// (salle modifiée, cours annulé ou rétabli).
///
/// Rien ne se passe au premier affichage : seul un vrai changement déclenche
/// l'éclat (1,4 s, qui s'estompe doucement).
class FlashChangement extends StatefulWidget {
  const FlashChangement({super.key, required this.valeur, required this.child});

  final Object? valeur;
  final Widget child;

  @override
  State<FlashChangement> createState() => _FlashChangementState();
}

class _FlashChangementState extends State<FlashChangement>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final Animation<double> _intensite = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 0,
        end: 1,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 30,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1,
        end: 0,
      ).chain(CurveTween(curve: Curves.easeIn)),
      weight: 70,
    ),
  ]).animate(_controller);

  @override
  void didUpdateWidget(FlashChangement ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.valeur != widget.valeur) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final couleur = Theme.of(context).colorScheme.primary;
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _intensite,
              builder: (context, _) => ColoredBox(
                color: couleur.withValues(alpha: 0.16 * _intensite.value),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Fait rebondir [child] (badge d'alertes) quand [valeur] change.
class RebondBadge extends StatefulWidget {
  const RebondBadge({super.key, required this.valeur, required this.child});

  final int valeur;
  final Widget child;

  @override
  State<RebondBadge> createState() => _RebondBadgeState();
}

class _RebondBadgeState extends State<RebondBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  late final Animation<double> _echelle = TweenSequence<double>([
    TweenSequenceItem(tween: Tween<double>(begin: 1, end: 1.6), weight: 35),
    TweenSequenceItem(tween: Tween<double>(begin: 1.6, end: 0.9), weight: 30),
    TweenSequenceItem(tween: Tween<double>(begin: 0.9, end: 1.15), weight: 20),
    TweenSequenceItem(tween: Tween<double>(begin: 1.15, end: 1), weight: 15),
  ]).animate(_controller);

  @override
  void didUpdateWidget(RebondBadge ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.valeur != widget.valeur && widget.valeur > 0) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _echelle, child: widget.child);
}

/// Chargement « squelette » : cartes grises qui pulsent doucement
/// à la place d'un cercle de progression.
class SqueletteChargement extends StatefulWidget {
  const SqueletteChargement({super.key, this.nombre = 4});

  final int nombre;

  @override
  State<SqueletteChargement> createState() => _SqueletteChargementState();
}

class _SqueletteChargementState extends State<SqueletteChargement>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);
  late final Animation<double> _opacite = Tween<double>(
    begin: 1,
    end: 0.45,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final couleur = Theme.of(context).colorScheme.outlineVariant;
    return FadeTransition(
      opacity: _opacite,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
        children: [
          for (var index = 0; index < widget.nombre; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                key: ValueKey('squelette-$index'),
                height: 68,
                decoration: BoxDecoration(
                  color: couleur.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Héros partagé entre le tag de type d'une tuile (CM / TD / TP) et celui de
/// l'en-tête du détail : le tag « voyage » d'un écran à l'autre.
///
/// Sans identifiant de séance, aucun héros n'est créé (évite les doublons).
class HeroSeance extends StatelessWidget {
  const HeroSeance({super.key, required this.seanceId, required this.child});

  final int? seanceId;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final id = seanceId;
    if (id == null) return child;
    return Hero(
      tag: 'seance-type-$id',
      flightShuttleBuilder:
          (flightContext, animation, direction, fromContext, toContext) {
            final destination = toContext.widget as Hero;
            return Material(
              type: MaterialType.transparency,
              child: destination.child,
            );
          },
      child: child,
    );
  }
}
