import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_manager/core/theme/app_colors.dart';
import 'package:wallet_manager/core/theme/app_theme.dart';

double _relativeLuminance(Color c) {
  double channel(double v) {
    return v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrastRatio(Color a, Color b) {
  final l1 = _relativeLuminance(a);
  final l2 = _relativeLuminance(b);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('Quiet Ledger Design System tokens', () {
    test('light and dark palettes match exact Quiet Ledger hex values', () {
      expect(AppPalette.light.bg, const Color(0xFFF7F8F7));
      expect(AppPalette.light.card, const Color(0xFFFFFFFF));
      expect(AppPalette.light.border, const Color(0xFFE4E8E5));
      expect(AppPalette.light.textPrimary, const Color(0xFF16201C));
      expect(AppPalette.light.textSecondary, const Color(0xFF5F6B65));
      expect(AppPalette.light.accent, const Color(0xFF175E4C));
      expect(AppPalette.light.onAccent, const Color(0xFFFFFFFF));
      expect(AppPalette.light.income, const Color(0xFF1B7F55));
      expect(AppPalette.light.expense, const Color(0xFFB5423A));
      expect(AppPalette.light.transfer, const Color(0xFF44609C));
      expect(AppPalette.light.warning, const Color(0xFF95610F));

      expect(AppPalette.dark.bg, const Color(0xFF0F1311));
      expect(AppPalette.dark.card, const Color(0xFF171C19));
      expect(AppPalette.dark.border, const Color(0xFF27302B));
      expect(AppPalette.dark.textPrimary, const Color(0xFFEDF2EF));
      expect(AppPalette.dark.textSecondary, const Color(0xFF9DABA3));
      expect(AppPalette.dark.accent, const Color(0xFF6FC2A8));
      expect(AppPalette.dark.onAccent, const Color(0xFF08231B));
      expect(AppPalette.dark.income, const Color(0xFF66C795));
      expect(AppPalette.dark.expense, const Color(0xFFEF918A));
      expect(AppPalette.dark.transfer, const Color(0xFF9DB4EA));
      expect(AppPalette.dark.warning, const Color(0xFFDDB25C));
    });

    test('typography uses Inter, sizes 40/20/15/13, and 8pt/16/12/48 tokens', () {
      expect(AppTypography.fontFamily, 'Inter');
      expect(AppTypography.displaySize, 40.0);
      expect(AppTypography.titleSize, 20.0);
      expect(AppTypography.bodySize, 15.0);
      expect(AppTypography.captionSize, 13.0);

      expect(AppSpacing.side, 20.0);
      expect(AppSpacing.cardRadius, 16.0);
      expect(AppSpacing.buttonRadius, 12.0);
      expect(AppSpacing.minTouchTarget, 48.0);
    });

    test('all foreground/background text pairs meet WCAG AA (>= 4.5:1)', () {
      for (final p in [AppPalette.light, AppPalette.dark]) {
        expect(_contrastRatio(p.textPrimary, p.bg), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(p.textPrimary, p.card), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(p.textSecondary, p.bg), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(p.textSecondary, p.card), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(p.onAccent, p.accent), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(p.income, p.card), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(p.expense, p.card), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(p.transfer, p.card), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(p.warning, p.card), greaterThanOrEqualTo(4.5));
      }
    });

    test('ThemeData configures zero elevation and Inter font', () {
      expect(AppTheme.lightTheme.scaffoldBackgroundColor, const Color(0xFFF7F8F7));
      expect(AppTheme.darkTheme.scaffoldBackgroundColor, const Color(0xFF0F1311));
      expect(AppTheme.lightTheme.appBarTheme.elevation, 0);
      expect(AppTheme.darkTheme.appBarTheme.elevation, 0);
      expect(AppTheme.lightTheme.textTheme.displayLarge?.fontFamily, 'Inter');
      expect(AppTheme.lightTheme.textTheme.bodyMedium?.fontFamily, 'Inter');
    });
  });
}
