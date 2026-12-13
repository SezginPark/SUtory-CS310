import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Light, slow snow drawn over the whole app (Settings > Snowfall).
///
/// Kept deliberately calm so it never gets in the way of reading: a few
/// small, half-transparent flakes that drift down slowly and fade in when
/// the effect is switched on. It does not catch taps, and only its own
/// layer is repainted every frame, not the widgets below it.
class Snowfall extends StatefulWidget {
  const Snowfall({super.key});

  @override
  State<Snowfall> createState() => _SnowfallState();
}

class _SnowfallState extends State<Snowfall>
    with SingleTickerProviderStateMixin {
  /// Seconds since the snow started. Repaints the painter on every tick
  /// without rebuilding any widget.
  final ValueNotifier<double> _seconds = ValueNotifier<double>(0);
  late final Ticker _ticker;
  final List<_Flake> _flakes = _Flake.generate(40);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((Duration elapsed) {
      _seconds.value = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.infinite,
            painter: _SnowPainter(
              flakes: _flakes,
              seconds: _seconds,
              // White flakes would disappear on the light theme, so they
              // are a soft blue-grey there.
              color: isDark ? Colors.white : const Color(0xFF93A3C4),
              maxOpacity: isDark ? 0.7 : 0.55,
            ),
          ),
        ),
      ),
    );
  }
}

/// One snowflake. Positions are fractions of the screen size, so the same
/// flakes work on every screen.
class _Flake {
  const _Flake({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.sway,
    required this.swaySpeed,
    required this.phase,
    required this.opacity,
  });

  /// Always the same flakes (fixed seed), so the effect looks calm and
  /// screenshots are repeatable.
  static List<_Flake> generate(int count) {
    final math.Random random = math.Random(42);
    return List<_Flake>.generate(count, (int i) {
      // 0 = small, far away flake; 1 = bigger, closer flake.
      final double depth = random.nextDouble();
      return _Flake(
        x: random.nextDouble(),
        y: random.nextDouble(),
        radius: 1.0 + depth * 1.6,
        speed: 10 + depth * 16,
        sway: 6 + random.nextDouble() * 10,
        swaySpeed: 0.25 + random.nextDouble() * 0.35,
        phase: random.nextDouble() * math.pi * 2,
        opacity: 0.45 + depth * 0.55,
      );
    });
  }

  final double x;
  final double y;
  final double radius;

  /// Falling speed in logical pixels per second.
  final double speed;

  /// How far the flake drifts left and right, in logical pixels.
  final double sway;
  final double swaySpeed;
  final double phase;

  /// Share of the painter's maximum opacity.
  final double opacity;
}

class _SnowPainter extends CustomPainter {
  _SnowPainter({
    required this.flakes,
    required this.seconds,
    required this.color,
    required this.maxOpacity,
  }) : super(repaint: seconds);

  final List<_Flake> flakes;
  final ValueNotifier<double> seconds;
  final Color color;
  final double maxOpacity;

  static const double _margin = 6;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final double t = seconds.value;
    // About one flake per 13 000 px², i.e. ~25 on a phone.
    final int count = math.min(
      flakes.length,
      (size.width * size.height / 13000).round(),
    );
    // Fade in during the first second after the effect is turned on.
    final double fadeIn = math.min(1, t);
    final double span = size.height + _margin * 2;
    final Paint paint = Paint()..isAntiAlias = true;

    for (int i = 0; i < count; i++) {
      final _Flake flake = flakes[i];
      final double y = (flake.y * span + flake.speed * t) % span - _margin;
      final double x =
          flake.x * size.width +
          math.sin(t * flake.swaySpeed + flake.phase) * flake.sway;
      paint.color = color.withValues(
        alpha: maxOpacity * flake.opacity * fadeIn,
      );
      canvas.drawCircle(Offset(x, y), flake.radius, paint);
    }
  }

  @override
  bool shouldRepaint(_SnowPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.maxOpacity != maxOpacity ||
        oldDelegate.flakes != flakes;
  }
}
