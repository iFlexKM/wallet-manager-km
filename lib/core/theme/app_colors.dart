import 'package:flutter/material.dart';

/// Quiet Ledger color tokens (WCAG AA compliant on both light and dark surfaces).
class AppColors {
  // Light Mode
  static const Color lightBackground = Color(0xFFF7F8F7);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightCardSubtle = Color(0xFFF0F3F1);
  static const Color lightBorder = Color(0xFFE4E8E5); // hairline
  static const Color lightDivider = Color(0xFFE4E8E5);
  static const Color textPrimaryLight = Color(0xFF16201C);
  static const Color textSecondaryLight = Color(0xFF5F6B65);
  static const Color textMutedLight = Color(0xFF5F6B65);

  // Dark Mode
  static const Color darkBackground = Color(0xFF0F1311);
  static const Color darkBackgroundDeep = Color(0xFF0F1311);
  static const Color darkCard = Color(0xFF171C19);
  static const Color darkCardElevated = Color(0xFF1F2622);
  static const Color darkBorder = Color(0xFF27302B); // hairline
  static const Color darkDivider = Color(0xFF27302B);
  static const Color textPrimaryDark = Color(0xFFEDF2EF);
  static const Color textSecondaryDark = Color(0xFF9DABA3);
  static const Color textMutedDark = Color(0xFF9DABA3);

  // Quiet Ledger Accents & Semantic Colors (Light)
  static const Color accentLight = Color(0xFF175E4C);
  static const Color onAccentLight = Color(0xFFFFFFFF);
  static const Color accentDark = Color(0xFF6FC2A8);
  static const Color onAccentDark = Color(0xFF08231B);

  static const Color income = Color(0xFF1B7F55);
  static const Color incomeDark = Color(0xFF66C795);
  static const Color incomeLight = Color(0xFFE9F4EE);
  static const Color incomeDim = Color(0xFF1B2D24);

  static const Color expense = Color(0xFFB5423A);
  static const Color expenseDark = Color(0xFFEF918A);
  static const Color expenseLight = Color(0xFFFAEDEC);
  static const Color expenseDim = Color(0xFF2D1F1E);

  static const Color transfer = Color(0xFF44609C);
  static const Color transferDark = Color(0xFF9DB4EA);
  static const Color transferLight = Color(0xFFEDF1F8);
  static const Color transferDim = Color(0xFF1E2430);

  static const Color warning = Color(0xFF95610F);
  static const Color warningDark = Color(0xFFDDB25C);
  static const Color warningLight = Color(0xFFF6F0E4);
  static const Color warningDim = Color(0xFF2C2518);

  // Semantic aliases kept for backwards compatibility across feature files
  static const Color amber = accentLight;
  static const Color amberSoft = Color(0x1F175E4C);
  static const Color amberDark = accentDark;
  static const Color asset = income;
  static const Color liability = expense;
  static const Color netWorth = income;

  static const Color glassSurface = lightCard;
  static const Color glassSurfaceElevated = lightCardSubtle;
  static const Color glassBorder = lightBorder;
  static const Color accentSky = accentLight;
  static const Color accentIndigo = transfer;
  static const Color accentPink = expense;

  static const Color sundayBadge = expense;
  static const Color saturdayBadge = transfer;

  // Muted, restrained category palette aligned with Quiet Ledger
  static const List<Color> categoryPalette = [
    Color(0xFF175E4C),
    Color(0xFF44609C),
    Color(0xFFB5423A),
    Color(0xFF95610F),
    Color(0xFF1B7F55),
    Color(0xFF6B5B8E),
    Color(0xFF3E7075),
    Color(0xFF8A5A44),
    Color(0xFF5F6B65),
    Color(0xFF4F5D75),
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
    divider: AppColors.lightDivider,
    textPrimary: AppColors.textPrimaryLight,
    textSecondary: AppColors.textSecondaryLight,
    textMuted: AppColors.textMutedLight,
    accent: AppColors.accentLight,
    accentSoft: Color(0xFFE8F1EE),
    onAccent: AppColors.onAccentLight,
    income: AppColors.income,
    incomeSoft: AppColors.incomeLight,
    expense: AppColors.expense,
    expenseSoft: AppColors.expenseLight,
    transfer: AppColors.transfer,
    transferSoft: AppColors.transferLight,
    warning: AppColors.warning,
    warningSoft: AppColors.warningLight,
    chartGrid: AppColors.lightBorder,
    shadow: Colors.transparent,
  );

  static const AppPalette dark = AppPalette(
    isDark: true,
    bg: AppColors.darkBackground,
    card: AppColors.darkCard,
    cardElevated: AppColors.darkCardElevated,
    surfaceSubtle: Color(0xFF1F2622),
    border: AppColors.darkBorder,
    divider: AppColors.darkDivider,
    textPrimary: AppColors.textPrimaryDark,
    textSecondary: AppColors.textSecondaryDark,
    textMuted: AppColors.textMutedDark,
    accent: AppColors.accentDark,
    accentSoft: Color(0xFF1B2B25),
    onAccent: AppColors.onAccentDark,
    income: AppColors.incomeDark,
    incomeSoft: AppColors.incomeDim,
    expense: AppColors.expenseDark,
    expenseSoft: AppColors.expenseDim,
    transfer: AppColors.transferDark,
    transferSoft: AppColors.transferDim,
    warning: AppColors.warningDark,
    warningSoft: AppColors.warningDim,
    chartGrid: AppColors.darkBorder,
    shadow: Colors.transparent,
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
