import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Snow drawn over the whole app in Christmas mode (Settings > Christmas
/// mode).
///
/// Small far-away flakes are soft dots; the bigger, closer ones are real
/// six-armed snow crystals that turn slowly as they fall. It stays calm
/// enough not to get in the way of reading, and fades in when switched
/// on. It does not catch taps, and only its own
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
  final List<_Flake> _flakes = _Flake.generate(70);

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
    required this.spin,
  });

  /// Always the same flakes (fixed seed), so the effect looks calm and
  /// screenshots are repeatable.
  static List<_Flake> generate(int count) {
    final math.Random random = math.Random(42);
    return List<_Flake>.generate(count, (int i) {
      // 0 = small, far away flake; 1 = bigger, closer flake.
      final double depth = random.nextDouble();
      final bool crystal = depth > 0.62;
      return _Flake(
        x: random.nextDouble(),
        y: random.nextDouble(),
        radius: crystal ? 3.2 + depth * 3.2 : 1.0 + depth * 1.8,
        speed: 12 + depth * 22,
        sway: 6 + random.nextDouble() * 12,
        swaySpeed: 0.25 + random.nextDouble() * 0.35,
        phase: random.nextDouble() * math.pi * 2,
        opacity: 0.5 + depth * 0.5,
        spin: crystal ? (random.nextBool() ? 1 : -1) * (0.2 + depth * 0.4) : 0,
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

  /// Turning speed in radians per second. Zero for the small round flakes;
  /// the others are drawn as snow crystals.
  final double spin;

  bool get isCrystal => spin != 0;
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
    // About one flake per 8 000 px², i.e. ~40 on a phone.
    final int count = math.min(
      flakes.length,
      (size.width * size.height / 8000).round(),
    );
    // Fade in during the first second after the effect is turned on.
    final double fadeIn = math.min(1, t);
    final double span = size.height + _margin * 2;
    final Paint paint = Paint()..isAntiAlias = true;
    final Paint stroke = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < count; i++) {
      final _Flake flake = flakes[i];
      final double y = (flake.y * span + flake.speed * t) % span - _margin;
      final double x =
          flake.x * size.width +
          math.sin(t * flake.swaySpeed + flake.phase) * flake.sway;
      final Color tint = color.withValues(
        alpha: maxOpacity * flake.opacity * fadeIn,
      );
      if (flake.isCrystal) {
        stroke
          ..color = tint
          ..strokeWidth = math.max(0.9, flake.radius * 0.16);
        _drawCrystal(
          canvas,
          Offset(x, y),
          flake.radius,
          flake.phase + t * flake.spin,
          stroke,
        );
      } else {
        paint.color = tint;
        canvas.drawCircle(Offset(x, y), flake.radius, paint);
      }
    }
  }

  /// A six-armed snow crystal: each arm has two small branches.
  static void _drawCrystal(
    Canvas canvas,
    Offset center,
    double r,
    double angle,
    Paint paint,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    for (int arm = 0; arm < 6; arm++) {
      canvas.drawLine(Offset.zero, Offset(0, -r), paint);
      final double b = r * 0.32;
      canvas.drawLine(Offset(0, -r * 0.55), Offset(-b, -r * 0.55 - b), paint);
      canvas.drawLine(Offset(0, -r * 0.55), Offset(b, -r * 0.55 - b), paint);
      canvas.rotate(math.pi / 3);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SnowPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.maxOpacity != maxOpacity ||
        oldDelegate.flakes != flakes;
  }
}
