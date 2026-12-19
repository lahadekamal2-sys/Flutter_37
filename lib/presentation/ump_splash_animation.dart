import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

/// Splash FSO : 1 050 ms pilotées par un contrôleur unique.
///
/// Chorégraphie (en millisecondes) :
/// - 0 → 247 : la coiffe monte (easeOutCubic), 247 → 441 : elle retombe avec
///   un rebond (easeOutBack) ;
/// - 210 → 536 : les lettres F, S, O apparaissent en cascade (58 ms d'écart) ;
/// - un minuteur de secours à 1 200 ms et un toucher n'importe où terminent
///   l'intro immédiatement.
///
/// Le fondu vers l'écran suivant est géré par `SplashScreen`.
class FsoSplashAnimation extends StatefulWidget {
  const FsoSplashAnimation({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<FsoSplashAnimation> createState() => _FsoSplashAnimationState();
}

class _FsoSplashAnimationState extends State<FsoSplashAnimation>
    with SingleTickerProviderStateMixin {
  static const int _dureeMs = 1050;
  static const int _secoursMs = 1200;
  static const List<int> _debutsLettres = [210, 268, 326];

  late final AnimationController _controller;
  Timer? _minuteurSecours;
  bool _termine = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _dureeMs),
    )..addStatusListener(_surStatut);
    _minuteurSecours = Timer(const Duration(milliseconds: _secoursMs), _finir);
    _controller.forward(from: 0);
  }

  void _surStatut(AnimationStatus statut) {
    if (statut == AnimationStatus.completed) _finir();
  }

  void _finir() {
    if (_termine || !mounted) return;
    _termine = true;
    _minuteurSecours?.cancel();
    widget.onDone();
  }

  @override
  void dispose() {
    _minuteurSecours?.cancel();
    _controller
      ..removeStatusListener(_surStatut)
      ..dispose();
    super.dispose();
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  Widget build(BuildContext context) {
    final clair = Theme.of(context).brightness == Brightness.light;
    final fond = clair
        ? FsoPalette.splashBackgroundLight
        : FsoPalette.splashBackgroundDark;
    final encre = clair ? FsoPalette.splashCap : FsoPalette.textPrimaryDark;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _finir,
      child: Scaffold(
        backgroundColor: fond,
        body: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value * _dureeMs;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _coiffe(t, clair),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var index = 0; index < 3; index++)
                        _lettre(index, t, encre),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Montée rapide (0 → 247 ms), puis atterrissage avec rebond (247 → 441 ms).
  Widget _coiffe(double t, bool clair) {
    final double y;
    final double echelle;
    final double rotation;
    final double opacite;
    if (t <= 247) {
      final e = Curves.easeOutCubic.transform(t / 247);
      y = _lerp(72, -30, e);
      echelle = _lerp(0.78, 1.08, e);
      rotation = _lerp(-0.22, 0.10, e);
      opacite = (t / 62).clamp(0.0, 1.0);
    } else if (t <= 441) {
      final e = Curves.easeOutBack.transform((t - 247) / 194);
      y = _lerp(-30, -10, e);
      echelle = _lerp(1.08, 1, e);
      rotation = _lerp(0.10, 0, e);
      opacite = 1;
    } else {
      y = -10;
      echelle = 1;
      rotation = 0;
      opacite = 1;
    }

    return Opacity(
      opacity: opacite,
      child: Transform.translate(
        offset: Offset(0, y),
        child: Transform.rotate(
          angle: rotation,
          child: Transform.scale(
            scale: echelle,
            child: CustomPaint(
              key: const ValueKey('splash-graduation-cap'),
              size: const Size(104, 87),
              painter: _CoiffePainter(clair: clair),
            ),
          ),
        ),
      ),
    );
  }

  /// Chaque lettre apparaît en 210 ms : fondu, glissement de 20 px, zoom de
  /// 0,88× à 1× et resserrement de l'espacement (7 px → 2 px).
  Widget _lettre(int index, double t, Color encre) {
    final k = Curves.easeOutCubic.transform(
      ((t - _debutsLettres[index]) / 210).clamp(0.0, 1.0),
    );
    return Opacity(
      opacity: k,
      child: Transform.translate(
        offset: Offset(0, _lerp(20, 0, k)),
        child: Transform.scale(
          scale: _lerp(0.88, 1, k),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: _lerp(7, 2, k)),
            child: Text(
              const ['F', 'S', 'O'][index],
              style: TextStyle(
                fontFamily: FsoTypographie.famille,
                fontSize: 56,
                fontWeight: FontWeight.w800,
                color: encre,
                height: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Coiffe universitaire vectorielle (variante « classique relevé ») :
/// plateau noir en losange avec reflet diagonal, calotte, bouton gris et
/// gland doré qui pend du coin droit. Dessinée dans un repère 120 × 100.
class _CoiffePainter extends CustomPainter {
  const _CoiffePainter({required this.clair});

  final bool clair;

  static const Color _calotte = Color(0xFF09090B);
  static const Color _tranche = Color(0xFF0F0F11);
  static const Color _liseretSombre = Color(0xFF3F3F46);
  static const Color _orFonce = Color(0xFFB8860B);

  Path _polygone(List<Offset> points) {
    final chemin = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      chemin.lineTo(point.dx, point.dy);
    }
    return chemin..close();
  }

  /// Remplit la forme ; en mode sombre, un fin liseré la détache du fond.
  void _remplir(Canvas canvas, Path chemin, Paint remplissage) {
    canvas.drawPath(chemin, remplissage);
    if (!clair) {
      canvas.drawPath(
        chemin,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = _liseretSombre,
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final echelle = size.width / 120 < size.height / 100
        ? size.width / 120
        : size.height / 100;
    canvas.save();
    canvas.translate(
      (size.width - 120 * echelle) / 2,
      (size.height - 100 * echelle) / 2,
    );
    canvas.scale(echelle, echelle);

    // Ombre portée douce sous le plateau.
    canvas.drawPath(
      _polygone(const [
        Offset(60, 19),
        Offset(112, 39),
        Offset(60, 59),
        Offset(8, 39),
      ]),
      Paint()..color = Colors.black.withValues(alpha: 0.14),
    );

    // Calotte, avec un petit reflet courbe sur son côté gauche.
    final calotte = Path()
      ..moveTo(32, 46)
      ..lineTo(32, 70)
      ..quadraticBezierTo(60, 88, 88, 70)
      ..lineTo(88, 46)
      ..close();
    _remplir(canvas, calotte, Paint()..color = _calotte);
    canvas.drawPath(
      Path()
        ..moveTo(38, 58)
        ..quadraticBezierTo(40, 72, 52, 78),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF2A2A2F),
    );

    // Tranche du plateau (épaisseur visible).
    _remplir(
      canvas,
      _polygone(const [
        Offset(8, 34),
        Offset(60, 54),
        Offset(112, 34),
        Offset(112, 40),
        Offset(60, 60),
        Offset(8, 40),
      ]),
      Paint()..color = _tranche,
    );

    // Face supérieure : une seule pièce, reflet doux en diagonale.
    _remplir(
      canvas,
      _polygone(const [
        Offset(60, 14),
        Offset(112, 34),
        Offset(60, 54),
        Offset(8, 34),
      ]),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(8, 14),
          const Offset(112, 54),
          const [Color(0xFF2E2E33), Color(0xFF1A1A1D), Color(0xFF141416)],
          const [0, 0.55, 1],
        ),
    );

    // Cordon doré du coin droit, nœud et gland.
    final or = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = FsoPalette.splashGold;
    canvas.drawPath(
      Path()
        ..moveTo(60, 34)
        ..quadraticBezierTo(84, 41, 104, 37)
        ..lineTo(104, 62),
      or,
    );
    final orPlein = Paint()..color = FsoPalette.splashGold;
    canvas.drawCircle(const Offset(104, 62), 3.2, orPlein);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(100.5, 64, 7, 17),
        const Radius.circular(2.5),
      ),
      orPlein,
    );
    final fils = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = _orFonce;
    for (final x in const [102.5, 104.0, 105.5]) {
      canvas.drawLine(Offset(x, 67), Offset(x, 80), fils);
    }

    // Bouton central gris avec son point de lumière.
    canvas.drawCircle(
      const Offset(60, 34),
      4.5,
      Paint()..color = FsoPalette.splashHighlight,
    );
    canvas.drawCircle(
      const Offset(58.5, 32.5),
      1.5,
      Paint()..color = const Color(0xFFA1A1AA),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CoiffePainter ancien) =>
      ancien.clair != clair;
}
