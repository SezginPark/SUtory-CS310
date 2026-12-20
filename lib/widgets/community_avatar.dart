import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/turkish_text.dart';

/// Round avatar of a community: its first letter on a color of its own.
/// The color is picked from the name, so a community looks the same on
/// every screen and every phone, and neighbours in a list are easy to tell
/// apart.
class CommunityAvatar extends StatelessWidget {
  const CommunityAvatar({
    super.key,
    required this.name,
    this.radius = 20,
    this.ring = false,
  });

  final String name;
  final double radius;

  /// Draws a gradient ring around the avatar, like a story you can open.
  final bool ring;

  /// Colors that keep white text readable in both themes.
  static const List<Color> _colors = <Color>[
    Color(0xFF5B47E0), // violet (the brand color)
    Color(0xFFE5484D), // red
    Color(0xFF12A594), // teal
    Color(0xFFF76B15), // orange
    Color(0xFF0090FF), // blue
    Color(0xFFD6409F), // pink
    Color(0xFF8E4EC6), // purple
    Color(0xFF30A46C), // green
  ];

  /// The color of the community called [name].
  static Color colorFor(String name) {
    int hash = 0;
    for (final int unit in name.toLowerCase().codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return _colors[hash % _colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final Color color = colorFor(name);
    final Widget avatar = Container(
      width: radius * 2,
      height: radius * 2,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color.lerp(color, Colors.white, 0.12)!,
            Color.lerp(color, Colors.black, 0.12)!,
          ],
        ),
      ),
      child: Text(
        name.isEmpty ? '?' : TurkishText.upper(name.characters.first),
        style: TextStyle(
          fontFamily: AppTypography.fontFamily,
          color: Colors.white,
          fontSize: radius * 0.9,
          fontWeight: FontWeight.w700,
          height: 1.1,
        ),
      ),
    );
    if (!ring) return avatar;

    final AppPalette p = context.palette;
    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: <Color>[p.accent, p.upvote],
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(shape: BoxShape.circle, color: p.background),
        child: avatar,
      ),
    );
  }
}
