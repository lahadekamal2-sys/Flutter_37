import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

/// Splash UMP — fiche technique §2.
///
/// Séquence exacte sur 1650 ms, cliquable pour passer immédiatement :
/// 0→34 % montée du mortier avec rebond, 34→60 % cascade des lettres U M P
/// (80 ms d'écart), 64→80 % trait bleu, 74→92 % sous-titre faculté.
class UmpSplashAnimation extends StatefulWidget {
  const UmpSplashAnimation({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<UmpSplashAnimation> createState() => _UmpSplashAnimationState();
}

class _UmpSplashAnimationState extends State<UmpSplashAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _fallbackTimer;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1650),
    )..addStatusListener(_onStatus);
    _fallbackTimer = Timer(const Duration(milliseconds: 1820), _finish);
    _controller.forward();
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _finish();
  }

  void _finish() {
    if (_completed || !mounted) return;
    _completed = true;
    _fallbackTimer?.cancel();
    widget.onDone();
  }

  @override
  void dispose() {
    _fallbackTimer?.cancel();
    _controller
      ..removeStatusListener(_onStatus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final luminosite = Theme.of(context).brightness;
    final clair = luminosite == Brightness.light;
    final fond = clair
        ? FsoPalette.splashBackgroundLight
        : FsoPalette.splashBackgroundDark;
    final encre = clair ? FsoPalette.splashCap : FsoPalette.textPrimaryDark;
    final sousTitre = clair
        ? FsoPalette.textSecondaryLight
        : FsoPalette.textSecondaryDark;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _finish,
      child: Scaffold(
        backgroundColor: fond,
        body: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final progression = _controller.value;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _mortier(progression, fond, clair),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var index = 0; index < 3; index++)
                        _lettre(index, progression, encre),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _trait(progression),
                  const SizedBox(height: 12),
                  _sousTitre(progression, sousTitre),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// 0 % → 34 % : montée de bas en haut avec léger rebond
  /// (easeOutCubic puis easeOutBack) et rotation -0.28 → +0.12 → 0 rad.
  Widget _mortier(double progression, Color fond, bool clair) {
    const finMontee = 0.34;
    final montee = (progression / finMontee).clamp(0.0, 1.0);
    final y = lerpDouble(220, 0, Curves.easeOutCubic.transform(montee))!;
    final echelle = lerpDouble(0.86, 1, Curves.easeOutBack.transform(montee))!;
    final rotation = montee < 1
        ? lerpDouble(-0.28, 0.12, montee)!
        : lerpDouble(0.12, 0, ((progression - 0.34) / 0.10).clamp(0.0, 1.0))!;

    return Opacity(
      opacity: (montee * 3).clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, y),
        child: Transform.rotate(
          angle: rotation,
          child: Transform.scale(
            scale: echelle,
            child: CustomPaint(
              size: const Size(104, 104),
              painter: _GraduationCapPainter(clair: clair, fond: fond),
            ),
          ),
        ),
      ),
    );
  }

  /// 34 % → 60 % : révélation en cascade, 80 ms d'écart entre les lettres.
  Widget _lettre(int index, double progression, Color encre) {
    const debut = 0.34;
    const pas = 80 / 1650;
    final t = ((progression - (debut + index * pas)) / 0.10).clamp(0.0, 1.0);
    final courbe = Curves.easeOutCubic.transform(t);
    return Opacity(
      opacity: courbe,
      child: Transform.translate(
        offset: Offset(0, lerpDouble(20, 0, courbe)!),
        child: Transform.scale(
          scale: lerpDouble(0.88, 1, courbe)!,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: lerpDouble(9, 3, courbe)!,
            ),
            child: Text(
              const ['U', 'M', 'P'][index],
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

  /// 64 % → 80 % : déploiement horizontal du trait bleu 58 × 4 px.
  Widget _trait(double progression) {
    final t = ((progression - 0.64) / 0.16).clamp(0.0, 1.0);
    final courbe = Curves.easeOutCubic.transform(t);
    return Transform.scale(
      scaleX: courbe,
      child: Opacity(
        opacity: courbe,
        child: Container(
          width: 58,
          height: 4,
          decoration: BoxDecoration(
            color: FsoPalette.primary,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
      ),
    );
  }

  /// 74 % → 92 % : fondu du sous-titre faculté.
  Widget _sousTitre(double progression, Color couleur) {
    final t = ((progression - 0.74) / 0.18).clamp(0.0, 1.0);
    final courbe = Curves.easeOutCubic.transform(t);
    return Opacity(
      opacity: courbe,
      child: Transform.translate(
        offset: Offset(0, lerpDouble(8, 0, courbe)!),
        child: Text(
          'Faculté des Sciences · Oujda',
          style: TextStyle(
            fontFamily: FsoTypographie.famille,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: couleur,
          ),
        ),
      ),
    );
  }
}

/// Mortier universitaire vectoriel : toque noire + gland doré.
class _GraduationCapPainter extends CustomPainter {
  const _GraduationCapPainter({required this.clair, required this.fond});

  final bool clair;
  final Color fond;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64, size.height / 64);
    final toque = clair ? FsoPalette.splashCap : FsoPalette.splashCapDark;

    final plateau = Path()
      ..moveTo(32, 11)
      ..lineTo(5, 24)
      ..lineTo(32, 37)
      ..lineTo(59, 24)
      ..close();
    canvas.drawShadow(plateau, Colors.black, 8, false);
    canvas.drawPath(plateau, Paint()..color = toque);

    final calotte = Path()
      ..moveTo(16, 30.5)
      ..lineTo(16, 43)
      ..cubicTo(16, 47.6, 23.2, 51.5, 32, 51.5)
      ..cubicTo(40.8, 51.5, 48, 47.6, 48, 43)
      ..lineTo(48, 30.5)
      ..lineTo(32, 38)
      ..close();
    canvas.drawPath(calotte, Paint()..color = fond);

    final gland = Paint()
      ..color = FsoPalette.splashGold
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(53, 26.8), const Offset(53, 42), gland);
    canvas.drawCircle(
      const Offset(53, 44.2),
      3.2,
      Paint()..color = gland.color,
    );
    canvas.drawCircle(
      const Offset(32, 24),
      2.3,
      Paint()..color = FsoPalette.splashHighlight,
    );
  }

  @override
  bool shouldRepaint(covariant _GraduationCapPainter oldDelegate) =>
      oldDelegate.clair != clair;
}
