import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';
import 'app_theme.dart';

/// Pastel-Bento / Neo-Brutalist Zine color tokens.
class NeoColors {
  // Light Mode Showcase
  static const Color paperCream = Color(0xFFFFFDF4);
  static const Color inkBlack = Color(0xFF111111);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color mustard = Color(0xFFFFE55C);
  static const Color mint = Color(0xFFB8E8D2);
  static const Color coral = Color(0xFFFFB7B2);
  static const Color lavender = Color(0xFFD6C7FF);
  static const Color peach = Color(0xFFFFEBB2);

  // Dark Mode Adaptation
  static const Color darkBg = Color(0xFF141414);
  static const Color darkCard = Color(0xFF1F1F1F);
  static const Color darkInk = Color(0xFFF5F2E8);
  static const Color darkMustard = Color(0xFFD8BE3D);
  static const Color darkMint = Color(0xFF285944);
  static const Color darkCoral = Color(0xFF6B2D2A);
  static const Color darkLavender = Color(0xFF3E3166);
  static const Color darkPeach = Color(0xFF5C4B21);

  static Color inkFor(BuildContext context) =>
      context.palette.isDark ? darkInk : inkBlack;

  static Color cardFor(BuildContext context, Color lightPastel, Color darkPastel) =>
      context.palette.isDark ? darkPastel : lightPastel;

  static Color shadowFor(BuildContext context) =>
      context.palette.isDark ? const Color(0xFF000000) : inkBlack;

  static double borderWidthFor(BuildContext context, {bool heavy = true}) =>
      context.palette.isDark ? 1.5 : (heavy ? 2.0 : 1.5);
}

/// Neo-Brutalist Pastel Bento card with 2px solid ink border and zero-blur
/// hard drop shadow (`offset(3, 3)`). Supports tactile press translation when [onTap] is provided.
class NeoBentoCard extends StatefulWidget {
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
    this.borderRadius = 16,
    this.onTap,
    this.shadowOffset = const Offset(3, 3),
    this.borderWidth,
  });

  @override
  State<NeoBentoCard> createState() => _NeoBentoCardState();
}

class _NeoBentoCardState extends State<NeoBentoCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ink = NeoColors.inkFor(context);
    final bg = widget.backgroundColor ?? p.card;
    final bw = widget.borderWidth ?? NeoColors.borderWidthFor(context, heavy: true);
    final effectiveOffset = _pressed ? Offset.zero : widget.shadowOffset;
    final translate = _pressed && widget.onTap != null
        ? const Offset(2, 2)
        : Offset.zero;

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOut,
      transform: Matrix4.translationValues(translate.dx, translate.dy, 0),
      padding: widget.padding ?? const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(color: ink, width: bw),
        boxShadow: [
          BoxShadow(
            color: NeoColors.shadowFor(context),
            offset: effectiveOffset,
            blurRadius: 0,
            spreadRadius: 0,
          ),
        ],
      ),
      child: widget.child,
    );

    if (widget.onTap == null) {
      return Container(margin: widget.margin, child: card);
    }

    return Container(
      margin: widget.margin,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap?.call();
        },
        child: card,
      ),
    );
  }
}

/// Tactile Neo-Brutalist button with 12px radius, solid ink border, and hard 2px shadow.
class NeoButton extends StatefulWidget {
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
    this.borderRadius = 12,
  });

  @override
  State<NeoButton> createState() => _NeoButtonState();
}

class _NeoButtonState extends State<NeoButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ink = NeoColors.inkFor(context);
    final bg = widget.backgroundColor ?? NeoColors.cardFor(context, NeoColors.mustard, NeoColors.darkMustard);
    final offset = _pressed ? Offset.zero : const Offset(2, 2);
    final translate = _pressed ? const Offset(2, 2) : Offset.zero;

    return GestureDetector(
      onTapDown: widget.onPressed == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onPressed == null ? null : (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onPressed == null
          ? null
          : () {
              HapticFeedback.lightImpact();
              widget.onPressed?.call();
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(translate.dx, translate.dy, 0),
        padding: widget.padding ??
            const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
        decoration: BoxDecoration(
          color: widget.onPressed == null ? p.surfaceSubtle : bg,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(
            color: ink,
            width: NeoColors.borderWidthFor(context, heavy: false),
          ),
          boxShadow: [
            BoxShadow(
              color: NeoColors.shadowFor(context),
              offset: offset,
              blurRadius: 0,
            ),
          ],
        ),
        child: widget.child,
      ),
    );
  }
}

/// Sticker-style pill badge (999px radius, 1.5px ink border).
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
    final ink = NeoColors.inkFor(context);
    final bg = backgroundColor ?? p.card;
    final fg = textColor ?? p.textPrimary;

    final badge = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ink, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(
            label,
            style: AppTypography.caption(
              fg,
              weight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return badge;
    return GestureDetector(onTap: onTap, child: badge);
  }
}
