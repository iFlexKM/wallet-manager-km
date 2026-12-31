import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';
import 'app_theme.dart';

/// Quiet Ledger compatibility aliases mapped away from neo-brutalist styling.
/// No thick borders, hard shadows, pastel blocks, stickers, blur, or gradients.
class NeoColors {
  static const Color paperCream = AppColors.lightBackground;
  static const Color inkBlack = AppColors.textPrimaryLight;
  static const Color surfaceWhite = AppColors.lightCard;
  static const Color mustard = AppColors.accentLight;
  static const Color mint = AppColors.incomeLight;
  static const Color coral = AppColors.expenseLight;
  static const Color lavender = AppColors.transferLight;
  static const Color peach = AppColors.warningLight;

  static const Color darkBg = AppColors.darkBackground;
  static const Color darkCard = AppColors.darkCard;
  static const Color darkInk = AppColors.textPrimaryDark;
  static const Color darkMustard = AppColors.accentDark;
  static const Color darkMint = AppColors.incomeDim;
  static const Color darkCoral = AppColors.expenseDim;
  static const Color darkLavender = AppColors.transferDim;
  static const Color darkPeach = AppColors.warningDim;

  static Color inkFor(BuildContext context) => context.palette.border;
  static Color cardFor(BuildContext context, Color light, Color dark) =>
      context.palette.card;
  static Color shadowFor(BuildContext context) => Colors.transparent;
  static double borderWidthFor(BuildContext context, {bool heavy = false}) => 1.0;
}

class NeoBentoCard extends StatelessWidget {
  final Widget child;
  final Color? backgroundColor;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final VoidCallback? onTap;
  final Offset shadowOffset;
  final double? borderWidth;

  const NeoBentoCard({
    super.key,
    required this.child,
    this.backgroundColor,
    this.padding,
    this.margin,
    this.borderRadius = AppSpacing.cardRadius,
    this.onTap,
    this.shadowOffset = Offset.zero,
    this.borderWidth,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final content = Container(
      padding: padding ?? const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: backgroundColor ?? p.card,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: p.border, width: 1),
      ),
      child: child,
    );

    if (onTap == null) {
      return Container(margin: margin, child: content);
    }

    return Container(
      margin: margin,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(borderRadius),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap?.call();
          },
          child: content,
        ),
      ),
    );
  }
}

class NeoButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;

  const NeoButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.backgroundColor,
    this.padding,
    this.borderRadius = AppSpacing.buttonRadius,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final enabled = onPressed != null;

    return Material(
      color: enabled ? (backgroundColor ?? p.accent) : p.surfaceSubtle,
      borderRadius: BorderRadius.circular(borderRadius),
      child: InkWell(
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                onPressed?.call();
              }
            : null,
        borderRadius: BorderRadius.circular(borderRadius),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTouchTarget,
            minWidth: AppSpacing.minTouchTarget,
          ),
          padding: padding ??
              const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            border: backgroundColor == null && enabled
                ? null
                : Border.all(color: p.border, width: 1),
          ),
          child: child,
        ),
      ),
    );
  }
}

class NeoBadge extends StatelessWidget {
  final String label;
  final Color? backgroundColor;
  final Color? textColor;
  final IconData? icon;
  final VoidCallback? onTap;

  const NeoBadge({
    super.key,
    required this.label,
    this.backgroundColor,
    this.textColor,
    this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bg = backgroundColor ?? p.surfaceSubtle;
    final fg = textColor ?? p.textSecondary;

    final badge = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(
            label,
            style: AppTypography.caption(fg, weight: FontWeight.w500),
          ),
        ],
      ),
    );

    if (onTap == null) return badge;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: badge,
    );
  }
}
