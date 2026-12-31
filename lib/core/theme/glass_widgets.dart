import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_theme.dart';

/// Calm flat Quiet Ledger surface card with 1px hairline border (no blur, no shadow).
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final bool enableBlur;
  final Color? surfaceColor;
  final Color? borderColor;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = AppSpacing.cardRadius,
    this.enableBlur = false,
    this.surfaceColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Container(
      margin: margin,
      padding: padding ?? const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: surfaceColor ?? p.card,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor ?? p.border,
          width: 1,
        ),
      ),
      child: child,
    );
  }
}

/// Pass-through wrapper retained so existing call sites stay clean with zero glow/blur.
class AmbientMeshGlow extends StatelessWidget {
  final Widget child;
  final Color? glowColor;

  const AmbientMeshGlow({
    super.key,
    required this.child,
    this.glowColor,
  });

  @override
  Widget build(BuildContext context) => child;
}
