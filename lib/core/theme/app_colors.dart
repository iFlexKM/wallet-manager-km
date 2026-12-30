import 'package:flutter/material.dart';

class AppColors {
  // Editorial Light Mode Palette
  static const Color lightBackground = Color(0xFFF8F7F4);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightCardSubtle = Color(0xFFF1EFEA);
  static const Color lightBorder = Color(0xFFE8E6E1);
  static const Color lightDivider = Color(0xFFE8E6E1);
  static const Color textPrimaryLight = Color(0xFF111318);
  static const Color textSecondaryLight = Color(0xFF6B7280);
  static const Color textMutedLight = Color(0xFF9CA3AF);

  // Editorial Dark Mode Palette
  static const Color darkBackground = Color(0xFF090D16);
  static const Color darkBackgroundDeep = Color(0xFF060911);
  static const Color darkCard = Color(0xFF111827);
  static const Color darkCardElevated = Color(0xFF182235);
  static const Color darkBorder = Color(0xFF1F2937);
  static const Color darkDivider = Color(0xFF1F2937);
  static const Color textPrimaryDark = Color(0xFFF9FAFB);
  static const Color textSecondaryDark = Color(0xFF9CA3AF);
  static const Color textMutedDark = Color(0xFF6B7280);

  // Shared Editorial Brand & Semantic Accents
  static const Color amber = Color(0xFFD99B26);
  static const Color amberSoft = Color(0x1FD99B26);
  static const Color amberDark = Color(0xFFB87F16);

  static const Color income = Color(0xFF10B981); // Emerald
  static const Color incomeLight = Color(0xFF34D399);
  static const Color incomeDim = Color(0x1A10B981);

  static const Color expense = Color(0xFFEF4444); // Coral / Red
  static const Color expenseLight = Color(0xFFF87171);
  static const Color expenseDim = Color(0x1AEF4444);

  static const Color transfer = Color(0xFF6366F1); // Indigo
  static const Color transferDim = Color(0x1A6366F1);

  static const Color warning = Color(0xFFD99B26);
  static const Color asset = Color(0xFF10B981);
  static const Color liability = Color(0xFFEF4444);
  static const Color netWorth = Color(0xFF10B981);

  // Legacy aliases kept for incremental migration compatibility
  static const Color glassSurface = Color(0x0FFFFFFF);
  static const Color glassSurfaceElevated = Color(0x17FFFFFF);
  static const Color glassBorder = Color(0xFF1F2937);
  static const Color accentSky = amber;
  static const Color accentIndigo = Color(0xFF6366F1);
  static const Color accentPink = expense;

  // Badge indicators
  static const Color sundayBadge = Color(0xFFEF4444);
  static const Color saturdayBadge = Color(0xFF3B82F6);

  // Category & Goal Colors Palette
  static const List<Color> categoryPalette = [
    Color(0xFFEF4444), // Coral Red
    Color(0xFFD99B26), // Warm Amber
    Color(0xFF0EA5E9), // Sky Blue
    Color(0xFF10B981), // Emerald
    Color(0xFF8B5CF6), // Violet
    Color(0xFFEC4899), // Rose
    Color(0xFF14B8A6), // Teal
    Color(0xFF3B82F6), // Royal Blue
    Color(0xFFF97316), // Orange
    Color(0xFF64748B), // Slate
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
    cardElevated: Color(0xFFFFFFFF),
    surfaceSubtle: AppColors.lightCardSubtle,
    border: AppColors.lightBorder,
    divider: AppColors.lightDivider,
    textPrimary: AppColors.textPrimaryLight,
    textSecondary: AppColors.textSecondaryLight,
    textMuted: AppColors.textMutedLight,
    accent: AppColors.amber,
    accentSoft: Color(0x1FD99B26),
    onAccent: Color(0xFFFFFFFF),
    income: AppColors.income,
    incomeSoft: Color(0x1A10B981),
    expense: AppColors.expense,
    expenseSoft: Color(0x17EF4444),
    transfer: AppColors.transfer,
    transferSoft: Color(0x176366F1),
    warning: AppColors.amberDark,
    warningSoft: Color(0x1FD99B26),
    chartGrid: Color(0xFFE8E6E1),
    shadow: Color(0x0A111318),
  );

  static const AppPalette dark = AppPalette(
    isDark: true,
    bg: AppColors.darkBackground,
    card: AppColors.darkCard,
    cardElevated: AppColors.darkCardElevated,
    surfaceSubtle: Color(0xFF161F30),
    border: AppColors.darkBorder,
    divider: AppColors.darkDivider,
    textPrimary: AppColors.textPrimaryDark,
    textSecondary: AppColors.textSecondaryDark,
    textMuted: AppColors.textMutedDark,
    accent: AppColors.amber,
    accentSoft: Color(0x26D99B26),
    onAccent: Color(0xFF090D16),
    income: AppColors.income,
    incomeSoft: Color(0x2410B981),
    expense: AppColors.expense,
    expenseSoft: Color(0x24EF4444),
    transfer: AppColors.transfer,
    transferSoft: Color(0x246366F1),
    warning: AppColors.amber,
    warningSoft: Color(0x24D99B26),
    chartGrid: Color(0xFF1F2937),
    shadow: Color(0x40000000),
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
