import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/currency_formatter.dart';

/// Hairline-separated card container for Quiet Ledger lists.
class LedgerCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;

  const LedgerCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      margin: margin,
      padding: padding ?? EdgeInsets.zero,
      decoration: BoxDecoration(
        color: color ?? p.card,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: p.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

/// Calm sentence-case section header with optional right-aligned text action.
class LedgerSectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  const LedgerSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.only(bottom: AppSpacing.sm),
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppTypography.body(p.textSecondary, weight: FontWeight.w500),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 36),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              child: Text(
                actionLabel!,
                style: AppTypography.caption(p.accent, weight: FontWeight.w500),
              ),
            ),
        ],
      ),
    );
  }
}

/// Formats an amount with an explicit sign (+ / − / ↔) so meaning is never
/// conveyed by color alone.
class LedgerAmountText extends StatelessWidget {
  final double amount;
  final String symbol;
  final bool isIncome;
  final bool isExpense;
  final bool isTransfer;
  final bool compact;
  final bool hidden;
  final TextStyle? style;
  final TextAlign? textAlign;

  const LedgerAmountText({
    super.key,
    required this.amount,
    required this.symbol,
    this.isIncome = false,
    this.isExpense = false,
    this.isTransfer = false,
    this.compact = false,
    this.hidden = false,
    this.style,
    this.textAlign,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = isIncome
        ? p.income
        : isExpense
            ? p.expense
            : isTransfer
                ? p.transfer
                : p.textPrimary;

    final prefix = isIncome
        ? '+'
        : isExpense
            ? '−'
            : isTransfer
                ? '⇄ '
                : (amount < 0 ? '−' : '');

    final text = hidden
        ? '$symbol••••'
        : '$prefix${compact ? CurrencyFormatter.formatCompact(amount.abs(), symbol: symbol) : CurrencyFormatter.format(amount.abs(), symbol: symbol)}';

    return Text(
      text,
      textAlign: textAlign,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: (style ?? AppTypography.body(color, weight: FontWeight.w600, tabular: true))
          .copyWith(
        color: color,
        fontFamily: AppTypography.fontFamily,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// Plain-language loading indicator.
class LedgerLoadingState extends StatelessWidget {
  final String message;
  const LedgerLoadingState({super.key, this.message = 'Loading…'});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: p.accent,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              message,
              style: AppTypography.caption(p.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Plain-language error state with retry action.
class LedgerErrorState extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const LedgerErrorState({
    super.key,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.side),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, size: 28, color: p.expense),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Something went wrong',
              style: AppTypography.body(p.textPrimary, weight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              style: AppTypography.caption(p.textSecondary),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
