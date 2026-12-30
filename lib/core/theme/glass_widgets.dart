import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_theme.dart';
import 'neo_widgets.dart';

/// Clean Neo-Brutalist card surface that adapts automatically to Light and Dark modes.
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
    final ink = borderColor ?? NeoColors.inkFor(context);

    return Container(
      margin: margin,
      padding: padding ?? const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: surfaceColor ?? p.card,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: ink,
          width: NeoColors.borderWidthFor(context, heavy: enableBlur),
        ),
        boxShadow: enableBlur
            ? [
                BoxShadow(
                  color: NeoColors.shadowFor(context),
                  offset: const Offset(3, 3),
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}

/// Kept as a clean pass-through wrapper for Neo-Brutalist zero-blur crispness.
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
