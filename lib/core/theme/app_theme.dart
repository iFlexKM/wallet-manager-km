import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';

/// 8pt spacing grid and Quiet Ledger shape/touch constants.
class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double side = 20.0; // standard horizontal page padding
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;

  static const double cardRadius = 16.0;
  static const double buttonRadius = 12.0;
  static const double minTouchTarget = 48.0;
  static const Duration motionDuration = Duration(milliseconds: 180);
}

/// Strictly 4 font sizes (40 / 20 / 15 / 13) and 3 weights (400 / 500 / 600)
/// rendered with locally bundled Inter and tabular figures for money values.
class AppTypography {
  static const String fontFamily = 'Inter';
  static const double displaySize = 40.0;
  static const double titleSize = 20.0;
  static const double bodySize = 15.0;
  static const double captionSize = 13.0;

  static TextStyle display(
    Color color, {
    FontWeight weight = FontWeight.w600,
    bool tabular = true,
  }) =>
      TextStyle(
        fontFamily: fontFamily,
        color: color,
        fontSize: displaySize,
        fontWeight: weight,
        height: 1.15,
        letterSpacing: -1.0,
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
      );

  static TextStyle title(
    Color color, {
    FontWeight weight = FontWeight.w600,
    bool tabular = false,
  }) =>
      TextStyle(
        fontFamily: fontFamily,
        color: color,
        fontSize: titleSize,
        fontWeight: weight,
        height: 1.25,
        letterSpacing: -0.3,
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
      );

  static TextStyle body(
    Color color, {
    FontWeight weight = FontWeight.w400,
    bool tabular = false,
  }) =>
      TextStyle(
        fontFamily: fontFamily,
        color: color,
        fontSize: bodySize,
        fontWeight: weight,
        height: 1.4,
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
      );

  static TextStyle caption(
    Color color, {
    FontWeight weight = FontWeight.w400,
    bool tabular = false,
    double? letterSpacing,
  }) =>
      TextStyle(
        fontFamily: fontFamily,
        color: color,
        fontSize: captionSize,
        fontWeight: weight,
        height: 1.35,
        letterSpacing: letterSpacing,
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
      );
}

/// Calm, minimalist "Quiet Ledger" Material 3 light & dark themes.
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
            onSecondary: p.onAccent,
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

    final baseText = TextTheme(
      displayLarge: AppTypography.display(p.textPrimary),
      displayMedium: AppTypography.display(p.textPrimary),
      headlineLarge: AppTypography.title(p.textPrimary),
      headlineMedium: AppTypography.title(p.textPrimary),
      titleLarge: AppTypography.title(p.textPrimary),
      titleMedium: AppTypography.body(p.textPrimary, weight: FontWeight.w600),
      titleSmall: AppTypography.body(p.textPrimary, weight: FontWeight.w500),
      bodyLarge: AppTypography.body(p.textPrimary),
      bodyMedium: AppTypography.body(p.textPrimary),
      bodySmall: AppTypography.caption(p.textSecondary),
      labelLarge: AppTypography.body(p.textPrimary, weight: FontWeight.w500),
      labelMedium: AppTypography.caption(p.textSecondary, weight: FontWeight.w500),
      labelSmall: AppTypography.caption(p.textSecondary),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: AppTypography.fontFamily,
      scaffoldBackgroundColor: p.bg,
      colorScheme: colorScheme,
      textTheme: baseText,
      extensions: [p],
      appBarTheme: AppBarTheme(
        backgroundColor: p.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: overlayStyleFor(brightness),
        titleTextStyle: AppTypography.title(p.textPrimary),
        iconTheme: IconThemeData(color: p.textPrimary, size: 22),
      ),
      cardTheme: CardThemeData(
        color: p.card,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          side: BorderSide(color: p.border, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          elevation: 0,
          minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          ),
          textStyle: AppTypography.body(p.onAccent, weight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.textPrimary,
          side: BorderSide(color: p.border, width: 1),
          elevation: 0,
          minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          ),
          textStyle: AppTypography.body(p.textPrimary, weight: FontWeight.w500),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accent,
          minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          ),
          textStyle: AppTypography.body(p.accent, weight: FontWeight.w500),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.minTouchTarget),
        ),
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: 12,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 2),
        titleTextStyle: AppTypography.body(p.textPrimary, weight: FontWeight.w500),
        subtitleTextStyle: AppTypography.caption(p.textSecondary),
        iconColor: p.textSecondary,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.isDark ? p.cardElevated : AppColors.textPrimaryLight,
        contentTextStyle: AppTypography.body(Colors.white, weight: FontWeight.w400),
        actionTextColor: AppColors.accentDark,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.card,
        modalBackgroundColor: p.card,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSpacing.cardRadius),
          ),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        indicatorColor: p.accent,
        labelColor: p.textPrimary,
        unselectedLabelColor: p.textSecondary,
        labelStyle: AppTypography.body(p.textPrimary, weight: FontWeight.w600),
        unselectedLabelStyle: AppTypography.body(p.textSecondary, weight: FontWeight.w400),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: p.border,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          side: BorderSide(color: p.border, width: 1),
        ),
        titleTextStyle: AppTypography.title(p.textPrimary),
        contentTextStyle: AppTypography.body(p.textSecondary),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: p.divider,
        thickness: 1,
        space: 1,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.onAccent;
          return p.card;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.accent;
          return p.border;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceSubtle,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          borderSide: BorderSide(color: p.border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          borderSide: BorderSide(color: p.border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          borderSide: BorderSide(color: p.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          borderSide: BorderSide(color: p.expense, width: 1),
        ),
        hintStyle: AppTypography.body(p.textSecondary),
        labelStyle: AppTypography.caption(p.textSecondary, weight: FontWeight.w500),
      ),
    );
  }
}
