import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/image_data.dart';
import '../utils/turkish_text.dart';

/// Round avatar: the user's profile photo, or the first letter of their
/// name when they have none.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.radius = 20,
    this.photo = '',
  });

  final String name;
  final double radius;

  /// The profile photo as a data link (see [ImageData]), or empty.
  final String photo;

  /// Decoded photos by their data link, so a list of posts by the same
  /// user does not decode the same photo again for every card.
  static final Map<String, Uint8List?> _decoded = <String, Uint8List?>{};

  static Uint8List? _bytesOf(String photo) {
    if (photo.isEmpty) return null;
    if (_decoded.length > 200) _decoded.clear();
    return _decoded.putIfAbsent(photo, () => ImageData.decode(photo));
  }

  @override
  Widget build(BuildContext context) {
    final Uint8List? bytes = _bytesOf(photo);
    if (bytes != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: context.palette.surfaceMuted,
        backgroundImage: MemoryImage(bytes),
        onBackgroundImageError: (Object error, StackTrace? stack) {},
      );
    }
    final String initial = name.isEmpty
        ? '?'
        : TurkishText.upper(name.characters.first);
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
