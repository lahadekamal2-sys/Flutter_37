import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

/// Splash FSO — fiche technique §2.
///
/// Montée du mortier avec rebond, puis révélation en cascade de FSO.
class FsoSplashAnimation extends StatefulWidget {
  const FsoSplashAnimation({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<FsoSplashAnimation> createState() => _FsoSplashAnimationState();
}

class _FsoSplashAnimationState extends State<FsoSplashAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _entreeMortier;
  Timer? _fallbackTimer;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1650),
    )..addStatusListener(_onStatus);
    _entreeMortier = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.48, curve: Curves.easeOutCubic),
    );
    _fallbackTimer = Timer(const Duration(milliseconds: 1820), _finish);
    _controller.forward(from: 0);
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
                  _mortier(_entreeMortier.value, clair),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var index = 0; index < 3; index++)
                        _lettre(index, progression, encre),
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

  /// Montée ample, légère bascule et rebond du chapeau dès le premier affichage.
  Widget _mortier(double progression, bool clair) {
    final montee = progression.clamp(0.0, 1.0);
    final rebond = Curves.easeOutBack.transform(montee);
    final y = lerpDouble(150, 0, rebond)!;
    final echelle = lerpDouble(0.78, 1, rebond)!;
    final rotation = lerpDouble(
      -0.34,
      0,
      Curves.easeOutCubic.transform(montee),
    )!;

    return Opacity(
      opacity: (montee * 3).clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, y),
        child: Transform.rotate(
          angle: rotation,
          child: Transform.scale(
            scale: echelle,
            child: CustomPaint(
              key: const ValueKey('splash-graduation-cap'),
              size: const Size.square(144),
              painter: _GraduationCapPainter(clair: clair),
            ),
          ),
        ),
      ),
    );
  }

  /// Révélation en cascade de FSO, avec 80 ms d'écart entre les lettres.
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

/// Mortier universitaire vectoriel : toque noire + gland doré.
class _GraduationCapPainter extends CustomPainter {
  const _GraduationCapPainter({required this.clair});

  final bool clair;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 80;
    canvas.save();
    canvas.translate(
      (size.width - 80 * scale) / 2 + 8 * scale,
      (size.height - 80 * scale) / 2 + 8 * scale,
    );
    canvas.scale(scale, scale);
    final toque = clair ? FsoPalette.splashCap : FsoPalette.splashCapDark;

    final calotte = Path()
      ..moveTo(16, 29)
      ..lineTo(16, 42)
      ..cubicTo(16, 47.6, 23.2, 51.5, 32, 51.5)
      ..cubicTo(40.8, 51.5, 48, 47.6, 48, 42)
      ..lineTo(48, 29)
      ..lineTo(32, 37)
      ..close();
    canvas.drawPath(
      calotte,
      Paint()
        ..color = clair ? const Color(0xFF303036) : const Color(0xFF202127),
    );

    final plateau = Path()
      ..moveTo(32, 11)
      ..lineTo(5, 24)
      ..lineTo(32, 37)
      ..lineTo(59, 24)
      ..close();
    canvas.drawShadow(plateau, Colors.black, 8, false);
    canvas.drawPath(plateau, Paint()..color = toque);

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
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GraduationCapPainter oldDelegate) =>
      oldDelegate.clair != clair;
}
