import 'dart:ui';
import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_theme.dart';

/// Clean editorial card surface that adapts automatically to Light and Dark modes.
/// Set [enableBlur] to true strictly on elevated floating layers (hero cards,
/// bottom navigation bars, docked headers, dialogs).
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
    this.borderRadius = 16,
    this.enableBlur = false,
    this.surfaceColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final resolvedSurface = surfaceColor ??
        (enableBlur
            ? p.card.withValues(alpha: p.isDark ? 0.86 : 0.90)
            : p.card);

    final content = Container(
      padding: padding ?? const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: resolvedSurface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor ?? p.border,
          width: 1,
        ),
        boxShadow: p.isDark
            ? null
            : [
                BoxShadow(
                  color: p.shadow,
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: child,
    );

    if (!enableBlur) {
      return Container(
        margin: margin,
        child: content,
      );
    }

    return Container(
      margin: margin,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: content,
        ),
      ),
    );
  }
}

/// Restrained editorial radial ambient glow behind primary hero cards / top canvas.
/// Uses subtle Amber (#D99B26) or semantic flow tint (~8% dark / ~5% light).
class AmbientMeshGlow extends StatelessWidget {
  final Widget child;
  final Color? glowColor;

  const AmbientMeshGlow({
    super.key,
    required this.child,
    this.glowColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final primaryTint = glowColor ?? p.accent;
    final primaryAlpha = p.isDark ? 0.09 : 0.05;
    final secondaryAlpha = p.isDark ? 0.06 : 0.03;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: -32,
          right: -16,
          child: IgnorePointer(
            child: Container(
              width: 192,
              height: 192,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    primaryTint.withValues(alpha: primaryAlpha),
                    primaryTint.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -24,
          left: -16,
          child: IgnorePointer(
            child: Container(
              width: 144,
              height: 144,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    p.accent.withValues(alpha: secondaryAlpha),
                    p.accent.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
