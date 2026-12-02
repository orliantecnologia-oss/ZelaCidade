import 'package:flutter/material.dart';

import '../theme/app_brand_tokens.dart';

/// Cartão limpo padrão ZelaCidade: superfície nítida com borda hairline `1px`
/// OU elevação tonal sutil quando `elevated = true` (nunca borda + sombra pesada simultâneos).
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.backgroundColor,
    this.borderColor,
    this.radius,
    this.elevated = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final double? radius;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final effectiveRadius = radius ?? tokens.cardRadius;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (elevated && borderColor == null) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: backgroundColor ?? tokens.surfaceElevated,
          borderRadius: BorderRadius.circular(effectiveRadius),
          border: isDark
              ? Border.all(color: tokens.borderSubtle, width: 1)
              : null,
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: AppColors.lightPrimary.withValues(alpha: 0.055),
                    blurRadius: 22,
                    offset: const Offset(0, 8),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.025),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(effectiveRadius),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      );
    }

    return Material(
      color: backgroundColor ?? tokens.surfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(effectiveRadius),
        side: BorderSide(
          color: borderColor ?? tokens.borderSubtle,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}
