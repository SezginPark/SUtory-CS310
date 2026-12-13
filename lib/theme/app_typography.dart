import 'package:flutter/material.dart';

import 'app_palette.dart';

/// The app's text styles, already colored for the current theme.
///
/// Like [AppPalette] this is a [ThemeExtension]: read it with
/// `context.text` (see `app_theme.dart`), e.g. `style: context.text.meta`.
/// All styles use the bundled custom font (Poppins).
@immutable
class AppTypography extends ThemeExtension<AppTypography> {
  const AppTypography({
    required this.display,
    required this.appBarTitle,
    required this.heading,
    required this.sectionTitle,
    required this.cardTitle,
    required this.body,
    required this.bodyMuted,
    required this.meta,
    required this.label,
    required this.button,
    required this.action,
    required this.pill,
    required this.error,
  });

  /// Builds every style from the colors of [palette].
  factory AppTypography.fromPalette(AppPalette palette) {
    TextStyle style(
      double size,
      FontWeight weight, {
      Color? color,
      double? height,
      double letterSpacing = 0,
    }) {
      return TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        color: color,
      );
    }

    return AppTypography(
      display: style(
        26,
        FontWeight.w700,
        color: palette.textPrimary,
        height: 1.2,
        letterSpacing: -0.6,
      ),
      appBarTitle: style(
        18,
        FontWeight.w600,
        color: palette.textPrimary,
        letterSpacing: -0.3,
      ),
      heading: style(
        17,
        FontWeight.w600,
        color: palette.textPrimary,
        height: 1.3,
        letterSpacing: -0.3,
      ),
      sectionTitle: style(
        14,
        FontWeight.w600,
        color: palette.textPrimary,
        letterSpacing: -0.1,
      ),
      cardTitle: style(
        15.5,
        FontWeight.w600,
        color: palette.textPrimary,
        height: 1.35,
        letterSpacing: -0.2,
      ),
      body: style(
        14,
        FontWeight.w400,
        color: palette.textPrimary,
        height: 1.5,
      ),
      bodyMuted: style(
        14,
        FontWeight.w400,
        color: palette.textSecondary,
        height: 1.5,
      ),
      meta: style(12, FontWeight.w400, color: palette.textSecondary),
      label: style(13, FontWeight.w500, color: palette.textPrimary),
      // No color: buttons paint their text with their own foreground color.
      button: style(15, FontWeight.w600, letterSpacing: -0.1),
      action: style(12.5, FontWeight.w500, color: palette.textSecondary),
      pill: style(13, FontWeight.w500, color: palette.textPrimary),
      error: style(12, FontWeight.w400, color: palette.error),
    );
  }

  static const String fontFamily = 'Poppins';

  /// Large title on the login and sign-up screens.
  final TextStyle display;
  final TextStyle appBarTitle;
  final TextStyle heading;
  final TextStyle sectionTitle;
  final TextStyle cardTitle;
  final TextStyle body;
  final TextStyle bodyMuted;

  /// Small grey line such as "su/Courses · 3h · @user".
  final TextStyle meta;

  /// Label shown above a form field.
  final TextStyle label;
  final TextStyle button;

  /// Small tappable text such as "Report" or "Reply".
  final TextStyle action;
  final TextStyle pill;

  /// Inline validation errors.
  final TextStyle error;

  @override
  AppTypography copyWith({
    TextStyle? display,
    TextStyle? appBarTitle,
    TextStyle? heading,
    TextStyle? sectionTitle,
    TextStyle? cardTitle,
    TextStyle? body,
    TextStyle? bodyMuted,
    TextStyle? meta,
    TextStyle? label,
    TextStyle? button,
    TextStyle? action,
    TextStyle? pill,
    TextStyle? error,
  }) {
    return AppTypography(
      display: display ?? this.display,
      appBarTitle: appBarTitle ?? this.appBarTitle,
      heading: heading ?? this.heading,
      sectionTitle: sectionTitle ?? this.sectionTitle,
      cardTitle: cardTitle ?? this.cardTitle,
      body: body ?? this.body,
      bodyMuted: bodyMuted ?? this.bodyMuted,
      meta: meta ?? this.meta,
      label: label ?? this.label,
      button: button ?? this.button,
      action: action ?? this.action,
      pill: pill ?? this.pill,
      error: error ?? this.error,
    );
  }

  @override
  AppTypography lerp(AppTypography? other, double t) {
    if (other == null) return this;
    TextStyle mix(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return AppTypography(
      display: mix(display, other.display),
      appBarTitle: mix(appBarTitle, other.appBarTitle),
      heading: mix(heading, other.heading),
      sectionTitle: mix(sectionTitle, other.sectionTitle),
      cardTitle: mix(cardTitle, other.cardTitle),
      body: mix(body, other.body),
      bodyMuted: mix(bodyMuted, other.bodyMuted),
      meta: mix(meta, other.meta),
      label: mix(label, other.label),
      button: mix(button, other.button),
      action: mix(action, other.action),
      pill: mix(pill, other.pill),
      error: mix(error, other.error),
    );
  }
}
