import 'package:flutter/material.dart';

/// Every color the UI uses, in a light and a dark version.
///
/// The palette is a [ThemeExtension], so it lives inside [ThemeData] and
/// switches automatically with the theme. Read it with `context.palette`
/// (see `app_theme.dart`) instead of hard-coding colors in widgets.
///
/// The neutrals are slightly tinted towards violet, and the single accent
/// color is taken from the SUtory logo.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.upvote,
    required this.downvote,
    required this.error,
    required this.success,
  });

  /// Screen background.
  final Color background;

  /// Cards, sheets, dialogs and the bottom bar.
  final Color surface;

  /// Filled inputs, the search field, chips and image placeholders.
  final Color surfaceMuted;

  /// Hairline borders and dividers.
  final Color border;

  final Color textPrimary;
  final Color textSecondary;

  /// Hints, placeholders and inactive icons.
  final Color textTertiary;

  /// Brand color: primary buttons, links and selected states.
  final Color accent;

  /// Text and icons on top of [accent].
  final Color onAccent;

  /// Light tint of [accent] for selected backgrounds and badges.
  final Color accentSoft;

  /// Active up arrow and its score.
  final Color upvote;

  /// Active down arrow and its score.
  final Color downvote;

  final Color error;
  final Color success;

  static const AppPalette light = AppPalette(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF4F3F8),
    border: Color(0xFFE8E6EF),
    textPrimary: Color(0xFF16141D),
    textSecondary: Color(0xFF6B6779),
    textTertiary: Color(0xFFA4A0B2),
    accent: Color(0xFF5B47E0),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFEFECFE),
    upvote: Color(0xFFF2602B),
    downvote: Color(0xFF5B7CF7),
    error: Color(0xFFD7373F),
    success: Color(0xFF1F9D57),
  );

  static const AppPalette dark = AppPalette(
    background: Color(0xFF0D0C11),
    surface: Color(0xFF17161D),
    surfaceMuted: Color(0xFF211F29),
    border: Color(0xFF2B2934),
    textPrimary: Color(0xFFF3F2F7),
    textSecondary: Color(0xFFA19DAF),
    textTertiary: Color(0xFF6E6A7C),
    accent: Color(0xFFA597FF),
    onAccent: Color(0xFF15121F),
    accentSoft: Color(0xFF26213F),
    upvote: Color(0xFFFF7A45),
    downvote: Color(0xFF7D97FF),
    error: Color(0xFFFF6B72),
    success: Color(0xFF3FCF82),
  );

  /// Christmas mode on the light theme: warm snow-white background,
  /// Christmas red as the accent and pine green for success.
  static final AppPalette christmasLight = light.copyWith(
    background: const Color(0xFFFFFCF7),
    surface: const Color(0xFFFFFFFF),
    surfaceMuted: const Color(0xFFF6F0E6),
    border: const Color(0xFFEDE3D3),
    accent: const Color(0xFFC62B3B),
    onAccent: const Color(0xFFFFFFFF),
    accentSoft: const Color(0xFFFCE9EA),
    upvote: const Color(0xFFD9932B),
    success: const Color(0xFF1E7A46),
  );

  /// Christmas mode on the dark theme: a deep pine-green night with red
  /// accents and golden upvotes, like lights on a tree.
  static final AppPalette christmasDark = dark.copyWith(
    background: const Color(0xFF09130F),
    surface: const Color(0xFF0F1D17),
    surfaceMuted: const Color(0xFF17291F),
    border: const Color(0xFF213629),
    textSecondary: const Color(0xFFA3B3A9),
    textTertiary: const Color(0xFF6A7E72),
    accent: const Color(0xFFFF5A64),
    onAccent: const Color(0xFF1A0507),
    accentSoft: const Color(0xFF3A1519),
    upvote: const Color(0xFFF4C152),
    success: const Color(0xFF4FD28A),
  );

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? accent,
    Color? onAccent,
    Color? accentSoft,
    Color? upvote,
    Color? downvote,
    Color? error,
    Color? success,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentSoft: accentSoft ?? this.accentSoft,
      upvote: upvote ?? this.upvote,
      downvote: downvote ?? this.downvote,
      error: error ?? this.error,
      success: success ?? this.success,
    );
  }

  /// Blends two palettes, so switching themes fades the colors smoothly.
  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceMuted: mix(surfaceMuted, other.surfaceMuted),
      border: mix(border, other.border),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      textTertiary: mix(textTertiary, other.textTertiary),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      accentSoft: mix(accentSoft, other.accentSoft),
      upvote: mix(upvote, other.upvote),
      downvote: mix(downvote, other.downvote),
      error: mix(error, other.error),
      success: mix(success, other.success),
    );
  }
}
