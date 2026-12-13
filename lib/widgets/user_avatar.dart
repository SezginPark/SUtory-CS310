import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Round placeholder avatar showing the first letter of a name.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.radius = 20});

  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final String initial = name.isEmpty ? '?' : name[0].toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: context.palette.surfaceMuted,
      child: Text(
        initial,
        style: context.text.heading.copyWith(fontSize: radius * 0.9),
      ),
    );
  }
}
