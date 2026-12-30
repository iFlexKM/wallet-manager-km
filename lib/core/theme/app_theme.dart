import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';

/// Strict 8-point grid spacing tokens (`xs` = 4 only for micro-gaps).
class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;
}

/// Strictly 4 font sizes across the entire app (32 / 18 / 14 / 12).
/// Hierarchy is built with weight (400/500/600/700) and color/opacity.
class AppTypography {
  static const double displaySize = 32.0;
  static const double titleSize = 18.0;
  static const double bodySize = 14.0;
  static const double captionSize = 12.0;

  static TextStyle display(
    Color color, {
    FontWeight weight = FontWeight.w700,
    bool tabular = true,
  }) =>
      TextStyle(
        color: color,
        fontSize: displaySize,
        fontWeight: weight,
        letterSpacing: -0.8,
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
      );

  static TextStyle title(
    Color color, {
    FontWeight weight = FontWeight.w700,
    bool tabular = false,
  }) =>
      TextStyle(
        color: color,
        fontSize: titleSize,
        fontWeight: weight,
        letterSpacing: -0.3,
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
      );

  static TextStyle body(
    Color color, {
    FontWeight weight = FontWeight.w500,
    bool tabular = false,
  }) =>
      TextStyle(
        color: color,
        fontSize: bodySize,
        fontWeight: weight,
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
      );

  static TextStyle caption(
    Color color, {
    FontWeight weight = FontWeight.w500,
    bool tabular = false,
    double? letterSpacing,
  }) =>
      TextStyle(
        color: color,
        fontSize: captionSize,
        fontWeight: weight,
        letterSpacing: letterSpacing,
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
      );
}

/// Sikka-inspired editorial Light and Dark Material 3 themes.
class AppTheme {
  static ThemeData get lightTheme => _buildTheme(AppPalette.light);
  static ThemeData get darkTheme => _buildTheme(AppPalette.dark);

  static SystemUiOverlayStyle overlayStyleFor(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarDividerColor: Colors.transparent,
    );
  }

  static ThemeData _buildTheme(AppPalette p) {
    final brightness = p.isDark ? Brightness.dark : Brightness.light;
    final colorScheme = brightness == Brightness.dark
        ? ColorScheme.dark(
            primary: p.accent,
            secondary: p.transfer,
            surface: p.card,
            surfaceContainerHighest: p.cardElevated,
            error: p.expense,
            onPrimary: p.onAccent,
            onSecondary: Colors.white,
            onSurface: p.textPrimary,
            outline: p.border,
          )
        : ColorScheme.light(
            primary: p.accent,
            secondary: p.transfer,
            surface: p.card,
            surfaceContainerHighest: p.surfaceSubtle,
            error: p.expense,
            onPrimary: p.onAccent,
            onSecondary: Colors.white,
            onSurface: p.textPrimary,
            outline: p.border,
          );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: p.bg,
      colorScheme: colorScheme,
      extensions: [p],
      appBarTheme: AppBarTheme(
        backgroundColor: p.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: overlayStyleFor(brightness),
        titleTextStyle: AppTypography.title(p.textPrimary),
        iconTheme: IconThemeData(color: p.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: p.card,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.border, width: 1),
        ),
        margin: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.isDark ? p.cardElevated : AppColors.textPrimaryLight,
        contentTextStyle: AppTypography.body(Colors.white, weight: FontWeight.w500),
        actionTextColor: p.accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        modalBackgroundColor: Colors.transparent,
        elevation: 0,
      ),
      tabBarTheme: TabBarThemeData(
        indicatorColor: p.accent,
        labelColor: p.textPrimary,
        unselectedLabelColor: p.textSecondary,
        labelStyle: AppTypography.body(p.textPrimary, weight: FontWeight.w700),
        unselectedLabelStyle:
            AppTypography.body(p.textSecondary, weight: FontWeight.w500),
        indicatorSize: TabBarIndicatorSize.tab,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.card.withValues(alpha: p.isDark ? 0.94 : 0.96),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: p.border, width: 1),
        ),
        titleTextStyle: AppTypography.title(p.textPrimary),
        contentTextStyle:
            AppTypography.body(p.textSecondary, weight: FontWeight.w400),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      dividerTheme: DividerThemeData(
        color: p.divider,
        thickness: 1,
        space: 1,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return p.isDark ? const Color(0xFFD1D5DB) : Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.accent;
          return p.isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1);
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceSubtle,
        contentPadding: const EdgeInsets.all(AppSpacing.md),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: p.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: p.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: p.accent, width: 1.5),
        ),
        hintStyle: AppTypography.body(p.textMuted, weight: FontWeight.w400),
        labelStyle: AppTypography.body(p.textSecondary, weight: FontWeight.w500),
      ),
    );
  }
}
