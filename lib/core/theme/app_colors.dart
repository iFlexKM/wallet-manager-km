import 'package:flutter/material.dart';

class AppColors {
  // Pastel-Bento Light Mode Palette
  static const Color lightBackground = Color(0xFFFFFDF4); // Warm Cream Paper
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightCardSubtle = Color(0xFFF7F3E3);
  static const Color lightBorder = Color(0xFF111111); // Rich Black Ink
  static const Color lightDivider = Color(0xFF111111);
  static const Color textPrimaryLight = Color(0xFF111111);
  static const Color textSecondaryLight = Color(0xFF4B4B4B);
  static const Color textMutedLight = Color(0xFF757575);

  // Neo-Brutalist Dark Mode Palette
  static const Color darkBackground = Color(0xFF141414);
  static const Color darkBackgroundDeep = Color(0xFF0E0E0E);
  static const Color darkCard = Color(0xFF1F1F1F);
  static const Color darkCardElevated = Color(0xFF2A2A2A);
  static const Color darkBorder = Color(0xFFF5F2E8);
  static const Color darkDivider = Color(0xFF3A3A3A);
  static const Color textPrimaryDark = Color(0xFFF5F2E8);
  static const Color textSecondaryDark = Color(0xFFB8B4A8);
  static const Color textMutedDark = Color(0xFF8E8A7E);

  // Shared Pastel-Bento Accents
  static const Color amber = Color(0xFFFFE55C); // Mustard Yellow
  static const Color amberSoft = Color(0x40FFE55C);
  static const Color amberDark = Color(0xFFD8BE3D);

  static const Color income = Color(0xFF0F7A4D); // Deep Mint Text / Semantic
  static const Color incomeLight = Color(0xFFB8E8D2); // Mint Pastel Surface
  static const Color incomeDim = Color(0xFFB8E8D2);

  static const Color expense = Color(0xFFC81E1E); // High-Contrast Coral Text
  static const Color expenseLight = Color(0xFFFFB7B2); // Coral Pastel Surface
  static const Color expenseDim = Color(0xFFFFB7B2);

  static const Color transfer = Color(0xFF4F46E5);
  static const Color transferDim = Color(0xFFD6C7FF);

  static const Color warning = Color(0xFFB45309);
  static const Color asset = Color(0xFF0F7A4D);
  static const Color liability = Color(0xFFC81E1E);
  static const Color netWorth = Color(0xFF0F7A4D);

  // Legacy aliases kept for incremental migration compatibility
  static const Color glassSurface = Color(0xFFFFFFFF);
  static const Color glassSurfaceElevated = Color(0xFFF7F3E3);
  static const Color glassBorder = Color(0xFF111111);
  static const Color accentSky = amber;
  static const Color accentIndigo = Color(0xFF4F46E5);
  static const Color accentPink = expense;

  // Badge indicators
  static const Color sundayBadge = Color(0xFFC81E1E);
  static const Color saturdayBadge = Color(0xFF2563EB);

  // Category & Goal Colors Palette
  static const List<Color> categoryPalette = [
    Color(0xFFC81E1E),
    Color(0xFFD97706),
    Color(0xFF0284C7),
    Color(0xFF0F7A4D),
    Color(0xFF7C3AED),
    Color(0xFFDB2777),
    Color(0xFF0D9488),
    Color(0xFF2563EB),
    Color(0xFFEA580C),
    Color(0xFF475569),
  ];
}

/// Semantic theme extension so every screen adapts seamlessly between Light and Dark modes.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  final bool isDark;
  final Color bg;
  final Color card;
  final Color cardElevated;
  final Color surfaceSubtle;
  final Color border;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color accentSoft;
  final Color onAccent;
  final Color income;
  final Color incomeSoft;
  final Color expense;
  final Color expenseSoft;
  final Color transfer;
  final Color transferSoft;
  final Color warning;
  final Color warningSoft;
  final Color chartGrid;
  final Color shadow;

  const AppPalette({
    required this.isDark,
    required this.bg,
    required this.card,
    required this.cardElevated,
    required this.surfaceSubtle,
    required this.border,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentSoft,
    required this.onAccent,
    required this.income,
    required this.incomeSoft,
    required this.expense,
    required this.expenseSoft,
    required this.transfer,
    required this.transferSoft,
    required this.warning,
    required this.warningSoft,
    required this.chartGrid,
    required this.shadow,
  });

  static const AppPalette light = AppPalette(
    isDark: false,
    bg: AppColors.lightBackground,
    card: AppColors.lightCard,
    cardElevated: AppColors.lightCard,
    surfaceSubtle: AppColors.lightCardSubtle,
    border: AppColors.lightBorder,
    divider: Color(0xFF111111),
    textPrimary: AppColors.textPrimaryLight,
    textSecondary: AppColors.textSecondaryLight,
    textMuted: AppColors.textMutedLight,
    accent: AppColors.amber,
    accentSoft: Color(0xFFFFEBB2),
    onAccent: Color(0xFF111111),
    income: AppColors.income,
    incomeSoft: Color(0xFFB8E8D2),
    expense: AppColors.expense,
    expenseSoft: Color(0xFFFFB7B2),
    transfer: AppColors.transfer,
    transferSoft: Color(0xFFD6C7FF),
    warning: AppColors.warning,
    warningSoft: Color(0xFFFFE55C),
    chartGrid: Color(0xFFE5DFC9),
    shadow: Color(0xFF111111),
  );

  static const AppPalette dark = AppPalette(
    isDark: true,
    bg: AppColors.darkBackground,
    card: AppColors.darkCard,
    cardElevated: AppColors.darkCardElevated,
    surfaceSubtle: Color(0xFF282828),
    border: AppColors.darkBorder,
    divider: Color(0xFF3A3A3A),
    textPrimary: AppColors.textPrimaryDark,
    textSecondary: AppColors.textSecondaryDark,
    textMuted: AppColors.textMutedDark,
    accent: AppColors.amberDark,
    accentSoft: Color(0xFF5C4B21),
    onAccent: Color(0xFF111111),
    income: Color(0xFF69C9A0),
    incomeSoft: Color(0xFF285944),
    expense: Color(0xFFF28C85),
    expenseSoft: Color(0xFF6B2D2A),
    transfer: Color(0xFFA799FF),
    transferSoft: Color(0xFF3E3166),
    warning: Color(0xFFE8CE4A),
    warningSoft: Color(0xFF5C4B21),
    chartGrid: Color(0xFF2E2E2E),
    shadow: Color(0xFF000000),
  );

  @override
  AppPalette copyWith({
    bool? isDark,
    Color? bg,
    Color? card,
    Color? cardElevated,
    Color? surfaceSubtle,
    Color? border,
    Color? divider,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? accentSoft,
    Color? onAccent,
    Color? income,
    Color? incomeSoft,
    Color? expense,
    Color? expenseSoft,
    Color? transfer,
    Color? transferSoft,
    Color? warning,
    Color? warningSoft,
    Color? chartGrid,
    Color? shadow,
  }) {
    return AppPalette(
      isDark: isDark ?? this.isDark,
      bg: bg ?? this.bg,
      card: card ?? this.card,
      cardElevated: cardElevated ?? this.cardElevated,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      onAccent: onAccent ?? this.onAccent,
      income: income ?? this.income,
      incomeSoft: incomeSoft ?? this.incomeSoft,
      expense: expense ?? this.expense,
      expenseSoft: expenseSoft ?? this.expenseSoft,
      transfer: transfer ?? this.transfer,
      transferSoft: transferSoft ?? this.transferSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      chartGrid: chartGrid ?? this.chartGrid,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      bg: Color.lerp(bg, other.bg, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardElevated: Color.lerp(cardElevated, other.cardElevated, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      border: Color.lerp(border, other.border, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      income: Color.lerp(income, other.income, t)!,
      incomeSoft: Color.lerp(incomeSoft, other.incomeSoft, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      expenseSoft: Color.lerp(expenseSoft, other.expenseSoft, t)!,
      transfer: Color.lerp(transfer, other.transfer, t)!,
      transferSoft: Color.lerp(transferSoft, other.transferSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      chartGrid: Color.lerp(chartGrid, other.chartGrid, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

extension AppPaletteBuildContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? AppPalette.dark
          : AppPalette.light);
}
