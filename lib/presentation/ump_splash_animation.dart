import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Écran de lancement illustré, remplacé automatiquement après 1650 ms.
class FsoSplashAnimation extends StatefulWidget {
  const FsoSplashAnimation({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<FsoSplashAnimation> createState() => _FsoSplashAnimationState();
}

class _FsoSplashAnimationState extends State<FsoSplashAnimation>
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
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _finish,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => Opacity(
              opacity: Curves.easeOut.transform(_controller.value),
              child: Transform.scale(
                scale: lerpDouble(0.96, 1, _controller.value)!,
                child: Image.asset(
                  'assets/splash/launch_screen.png',
                  key: const ValueKey('splash-opening-image'),
                  width: MediaQuery.sizeOf(context).width,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
