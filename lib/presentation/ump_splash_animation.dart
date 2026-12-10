import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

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
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: _finish,
    child: Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final progress = _controller.value;
            final capProgress = (progress / 0.56).clamp(0.0, 1.0);
            final capY = capProgress < 0.56
                ? lerpDouble(
                    220,
                    -96,
                    Curves.easeOutCubic.transform(capProgress / 0.56),
                  )!
                : lerpDouble(
                    -96,
                    -34,
                    Curves.easeOutBack.transform((capProgress - 0.56) / 0.44),
                  )!;
            final capScale = capProgress < 0.56
                ? lerpDouble(0.7, 1.14, capProgress / 0.56)!
                : lerpDouble(1.14, 1, (capProgress - 0.56) / 0.44)!;
            final capRotation = capProgress < 0.56
                ? lerpDouble(-0.35, 0.17, capProgress / 0.56)!
                : lerpDouble(0.17, 0, (capProgress - 0.56) / 0.44)!;
            final barProgress = ((progress - 0.92) / 0.07).clamp(0.0, 1.0);

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Opacity(
                  opacity: (capProgress * 3).clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(0, capY),
                    child: Transform.rotate(
                      angle: capRotation,
                      child: Transform.scale(
                        scale: capScale,
                        child: const CustomPaint(
                          size: Size(104, 104),
                          painter: _GraduationCapPainter(),
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var index = 0; index < 3; index++)
                      _letter(index, progress),
                  ],
                ),
                const SizedBox(height: 12),
                Transform.scale(
                  scaleX: Curves.easeOutCubic.transform(barProgress),
                  child: Opacity(
                    opacity: barProgress,
                    child: Container(
                      width: 56,
                      height: 4,
                      decoration: BoxDecoration(
                        color: FsoPalette.primary,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _letter(int index, double progress) {
    const letters = ['U', 'M', 'P'];
    final start = 0.56 + index * 0.11;
    final opacity = Curves.easeOutCubic.transform(
      ((progress - start) / 0.12).clamp(0.0, 1.0),
    );
    return Opacity(
      opacity: opacity,
      child: Transform.translate(
        offset: Offset(0, lerpDouble(24, 0, opacity)!),
        child: Transform.scale(
          scale: lerpDouble(0.88, 1, opacity)!,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: lerpDouble(8, 2, opacity)!,
            ),
            child: Text(
              letters[index],
              style: GoogleFonts.plusJakartaSans(
                fontSize: 64,
                fontWeight: FontWeight.w800,
                color: FsoPalette.splashBackground,
                height: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GraduationCapPainter extends CustomPainter {
  const _GraduationCapPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64, size.height / 64);
    final top = Path()
      ..moveTo(32, 11)
      ..lineTo(5, 24)
      ..lineTo(32, 37)
      ..lineTo(59, 24)
      ..close();
    canvas.drawShadow(top, Colors.black, 8, false);
    canvas.drawPath(top, Paint()..color = FsoPalette.splashCap);

    final crown = Path()
      ..moveTo(16, 30.5)
      ..lineTo(16, 43)
      ..cubicTo(16, 47.6, 23.2, 51.5, 32, 51.5)
      ..cubicTo(40.8, 51.5, 48, 47.6, 48, 43)
      ..lineTo(48, 30.5)
      ..lineTo(32, 38)
      ..close();
    canvas.drawPath(crown, Paint()..color = FsoPalette.splashBackground);

    final tassel = Paint()
      ..color = FsoPalette.splashGold
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(53, 26.8), const Offset(53, 42), tassel);
    canvas.drawCircle(
      const Offset(53, 44.2),
      3.2,
      Paint()..color = tassel.color,
    );
    canvas.drawCircle(
      const Offset(32, 24),
      2.3,
      Paint()..color = FsoPalette.splashHighlight,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
