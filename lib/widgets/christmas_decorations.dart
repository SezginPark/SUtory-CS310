import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Colours of the Christmas lights: red, gold, green and blue, in turn.
const List<Color> _bulbColors = <Color>[
  Color(0xFFFF4D5A),
  Color(0xFFFFC94A),
  Color(0xFF3FD07F),
  Color(0xFF5AA9FF),
];

/// A string of Christmas lights that hangs under the app bar while
/// Christmas mode is on. The bulbs glow softly in turn. When the phone
/// asks for fewer animations they stay lit without blinking.
class ChristmasLights extends StatefulWidget {
  const ChristmasLights({super.key});

  static const double height = 18;

  @override
  State<ChristmasLights> createState() => _ChristmasLightsState();
}

class _ChristmasLightsState extends State<ChristmasLights>
    with TickerProviderStateMixin {
  final ValueNotifier<double> _seconds = ValueNotifier<double>(0);
  Ticker? _ticker;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool still = MediaQuery.of(context).disableAnimations;
    if (still) {
      _ticker?.dispose();
      _ticker = null;
    } else {
      _ticker ??= createTicker((Duration elapsed) {
        _seconds.value =
            elapsed.inMicroseconds / Duration.microsecondsPerSecond;
      })..start();
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: const Size(double.infinity, ChristmasLights.height),
          painter: _LightsPainter(
            seconds: _seconds,
            wire: isDark ? const Color(0xFF2F4A3B) : const Color(0xFF3C6B4E),
          ),
        ),
      ),
    );
  }
}

class _LightsPainter extends CustomPainter {
  _LightsPainter({required this.seconds, required this.wire})
    : super(repaint: seconds);

  final ValueNotifier<double> seconds;
  final Color wire;

  /// About one bulb every 34 logical pixels.
  static const double _spacing = 34;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final double t = seconds.value;
    final int bulbs = math.max(4, (size.width / _spacing).round());
    final double step = size.width / bulbs;

    // The wire sags a little between the hooks.
    final Path path = Path()..moveTo(0, 3);
    for (int i = 0; i < bulbs; i++) {
      final double x0 = i * step;
      path.quadraticBezierTo(x0 + step / 2, 9, x0 + step, 3);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = wire
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..isAntiAlias = true,
    );

    for (int i = 0; i < bulbs; i++) {
      final double x = i * step + step / 2;
      const double y = 6;
      final Color color = _bulbColors[i % _bulbColors.length];
      // Each bulb pulses on its own rhythm, so the string twinkles.
      final double glow = 0.55 + 0.45 * math.sin(t * 2.2 + i * 1.7).abs();

      // Soft halo.
      canvas.drawCircle(
        Offset(x, y + 6),
        7,
        Paint()
          ..color = color.withValues(alpha: 0.28 * glow)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      // Socket.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y + 1), width: 4, height: 3.5),
          const Radius.circular(1),
        ),
        Paint()..color = wire,
      );
      // Bulb.
      final Rect bulb = Rect.fromCenter(
        center: Offset(x, y + 6.5),
        width: 6,
        height: 8.5,
      );
      canvas.drawOval(
        bulb,
        Paint()
          ..color = Color.lerp(color.withValues(alpha: 0.6), color, glow)!,
      );
      // Highlight.
      canvas.drawCircle(
        Offset(x - 1.1, y + 4.6),
        1.1,
        Paint()..color = Colors.white.withValues(alpha: 0.65 * glow),
      );
    }
  }

  @override
  bool shouldRepaint(_LightsPainter oldDelegate) => oldDelegate.wire != wire;
}

/// A little Santa hat that sits on the SUtory logo in Christmas mode.
class SantaHat extends StatelessWidget {
  const SantaHat({super.key, this.size = 22});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(size: Size.square(size), painter: _HatPainter()),
    );
  }
}

class _HatPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Paint red = Paint()
      ..color = const Color(0xFFD62839)
      ..isAntiAlias = true;
    final Paint shade = Paint()..color = const Color(0xFFA51D2C);
    final Paint white = Paint()..color = const Color(0xFFFFFFFF);

    // The red cone, bent over to the right.
    final Path hat = Path()
      ..moveTo(w * 0.10, h * 0.78)
      ..quadraticBezierTo(w * 0.30, h * 0.10, w * 0.62, h * 0.12)
      ..quadraticBezierTo(w * 0.92, h * 0.16, w * 0.86, h * 0.46)
      ..quadraticBezierTo(w * 0.76, h * 0.30, w * 0.66, h * 0.40)
      ..quadraticBezierTo(w * 0.80, h * 0.60, w * 0.86, h * 0.78)
      ..close();
    canvas.drawPath(hat, red);
    // A darker fold for depth.
    final Path fold = Path()
      ..moveTo(w * 0.62, h * 0.12)
      ..quadraticBezierTo(w * 0.92, h * 0.16, w * 0.86, h * 0.46)
      ..quadraticBezierTo(w * 0.80, h * 0.30, w * 0.62, h * 0.12)
      ..close();
    canvas.drawPath(fold, shade);

    // White fur band and pompom.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.02, h * 0.70, w * 0.92, h * 0.22),
        Radius.circular(h * 0.11),
      ),
      white,
    );
    canvas.drawCircle(Offset(w * 0.88, h * 0.50), w * 0.12, white);
  }

  @override
  bool shouldRepaint(_HatPainter oldDelegate) => false;
}
