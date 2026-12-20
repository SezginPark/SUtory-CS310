import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_palette.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

export 'app_palette.dart';
export 'app_typography.dart';

/// Builds the light and dark [ThemeData] of the app from [AppPalette] and
/// [AppTypography], so every screen gets the same colors, font, buttons,
/// inputs, cards and dialogs in both themes.
class AppTheme {
  AppTheme._();

  static final ThemeData light = _build(AppPalette.light, Brightness.light);
  static final ThemeData dark = _build(AppPalette.dark, Brightness.dark);

  /// Used while Christmas mode is on (Settings > Christmas mode).
  static final ThemeData christmasLight = _build(
    AppPalette.christmasLight,
    Brightness.light,
  );
  static final ThemeData christmasDark = _build(
    AppPalette.christmasDark,
    Brightness.dark,
  );

  static ThemeData _build(AppPalette p, Brightness brightness) {
    final AppTypography text = AppTypography.fromPalette(p);
    final bool isDark = brightness == Brightness.dark;

    final ColorScheme scheme = ColorScheme(
      brightness: brightness,
      primary: p.accent,
      onPrimary: p.onAccent,
      primaryContainer: p.accentSoft,
      onPrimaryContainer: p.textPrimary,
      secondary: p.accent,
      onSecondary: p.onAccent,
      secondaryContainer: p.accentSoft,
      onSecondaryContainer: p.textPrimary,
      error: p.error,
      onError: Colors.white,
      surface: p.surface,
      onSurface: p.textPrimary,
      onSurfaceVariant: p.textSecondary,
      surfaceContainerLowest: p.surface,
      surfaceContainerLow: p.surface,
      surfaceContainer: p.surface,
      surfaceContainerHigh: p.surface,
      surfaceContainerHighest: p.surfaceMuted,
      outline: p.border,
      outlineVariant: p.border,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: p.textPrimary,
      onInverseSurface: p.background,
      inversePrimary: p.accentSoft,
      surfaceTint: Colors.transparent,
    );

    // Inputs are filled and borderless until they get focus or an error.
    final OutlineInputBorder inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide.none,
    );

    final TextStyle navLabel = TextStyle(
      fontFamily: AppTypography.fontFamily,
      fontSize: 11,
      fontWeight: FontWeight.w500,
      color: p.textSecondary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      fontFamily: AppTypography.fontFamily,
      dividerColor: p.border,
      splashFactory: InkRipple.splashFactory,
      splashColor: p.textPrimary.withValues(alpha: 0.06),
      highlightColor: p.textPrimary.withValues(alpha: 0.04),
      hoverColor: p.textPrimary.withValues(alpha: 0.04),
      extensions: <ThemeExtension<dynamic>>[p, text],
      iconTheme: IconThemeData(color: p.textPrimary, size: 24),
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.appBarTitle,
        iconTheme: IconThemeData(color: p.textPrimary),
        shape: Border(bottom: BorderSide(color: p.border, width: 0.6)),
        // Dark status bar icons on the light theme and the other way round.
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: p.background,
              )
            : SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: p.background,
              ),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: p.border),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.border, thickness: 0.6, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceMuted,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 14,
        ),
        hintStyle: text.body.copyWith(color: p.textTertiary),
        errorStyle: text.error,
        errorMaxLines: 2,
        prefixIconColor: p.textSecondary,
        suffixIconColor: p.textSecondary,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: p.accent, width: 1.5),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: p.error),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: p.error, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          disabledBackgroundColor: p.surfaceMuted,
          disabledForegroundColor: p.textTertiary,
          textStyle: text.button,
          elevation: 0,
          minimumSize: const Size(64, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.textPrimary,
          textStyle: text.button,
          minimumSize: const Size(64, 50),
          side: BorderSide(color: p.border),
          shape: const StadiumBorder(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accent,
          textStyle: text.label.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: p.textPrimary),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        elevation: 2,
        focusElevation: 2,
        hoverElevation: 3,
        highlightElevation: 3,
        shape: const CircleBorder(),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        type: BottomNavigationBarType.fixed,
        backgroundColor: p.background,
        selectedItemColor: p.textPrimary,
        unselectedItemColor: p.textSecondary,
        selectedLabelStyle: navLabel.copyWith(fontWeight: FontWeight.w600),
        unselectedLabelStyle: navLabel,
        selectedIconTheme: const IconThemeData(size: 26),
        unselectedIconTheme: const IconThemeData(size: 26),
        elevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: text.heading,
        contentTextStyle: text.bodyMuted,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: isDark ? BorderSide(color: p.border) : BorderSide.none,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: p.border,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: Colors.black.withValues(alpha: isDark ? 0.5 : 0.12),
        textStyle: text.body,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: p.border),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.textSecondary,
        textColor: p.textPrimary,
        titleTextStyle: text.body.copyWith(fontWeight: FontWeight.w500),
        subtitleTextStyle: text.meta,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      ),
      // Toasts use inverted colors, like on iOS and most large apps.
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.textPrimary,
        contentTextStyle: text.body.copyWith(color: p.background),
        actionTextColor: p.background,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.accent),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((Set<WidgetState> s) {
          return s.contains(WidgetState.selected)
              ? Colors.white
              : p.textTertiary;
        }),
        trackColor: WidgetStateProperty.resolveWith((Set<WidgetState> s) {
          return s.contains(WidgetState.selected) ? p.accent : p.surfaceMuted;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((
          Set<WidgetState> s,
        ) {
          return s.contains(WidgetState.selected)
              ? Colors.transparent
              : p.border;
        }),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.accent,
        selectionColor: p.accent.withValues(alpha: 0.25),
        selectionHandleColor: p.accent,
      ),
    );
  }
}

/// Short access to the theme colors and text styles from any widget:
/// `context.palette.accent`, `context.text.meta`.
extension AppThemeContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;

  AppTypography get text => Theme.of(this).extension<AppTypography>()!;
}
