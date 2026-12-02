import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_brand_tokens.dart';
import '../theme/app_typography.dart';
import 'app_pressable.dart';

/// Item declarativo exibido em [AppStatusFilterBar].
@immutable
class AppFilterSegment<T> {
  const AppFilterSegment({
    required this.value,
    required this.label,
    this.count,
    this.dotColor,
    this.icon,
  });

  final T value;
  final String label;
  final int? count;
  final Color? dotColor;
  final IconData? icon;
}

/// Barra segmentada adaptativa e moderna para seleção de status/categorias.
///
/// Nunca transborda para fora da largura da tela:
/// - Em telas médias/largas, exibe todos os segmentos alinhados em barra única.
/// - Em telas móveis compactas ou escalas tipográficas ampliadas, reorganiza em
///   grade simétrica dentro de uma bandeja tonal com transição suave e alvos >= 48dp.
class AppStatusFilterBar<T> extends StatelessWidget {
  const AppStatusFilterBar({
    super.key,
    required this.segments,
    required this.selectedValue,
    required this.onSelected,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 8),
    this.semanticActionPrefix = 'Filtrar por',
    this.activeSuffix = 'filtro ativo',
    this.itemUnitLabel = 'ocorrência(s)',
  });

  final List<AppFilterSegment<T>> segments;
  final T selectedValue;
  final ValueChanged<T> onSelected;
  final EdgeInsetsGeometry padding;
  final String semanticActionPrefix;
  final String activeSuffix;
  final String itemUnitLabel;

  @override
  Widget build(BuildContext context) {
    if (segments.isEmpty) return const SizedBox.shrink();

    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final available = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : MediaQuery.sizeOf(context).width;
          final textScale =
              (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(0.9, 2.0);
          final innerWidth = (available - 8).clamp(0.0, double.infinity);
          final singleRowTileWidth =
              (innerWidth - (segments.length - 1) * 4) / segments.length;
          final useSingleRow =
              singleRowTileWidth >= 122 * textScale && segments.length <= 6;

          return DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.surfaceMuted,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.10)
                    : tokens.borderSubtle,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: useSingleRow
                  ? _buildRow(context, segments, singleRow: true)
                  : _buildCompactGrid(context),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRow(
    BuildContext context,
    List<AppFilterSegment<T>> rowSegments, {
    bool singleRow = false,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < rowSegments.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              flex: singleRow
                  ? (rowSegments[i].label.length +
                          (rowSegments[i].count != null ? 6 : 2))
                      .clamp(8, 28)
                  : 1,
              child: _SegmentTile<T>(
                segment: rowSegments[i],
                selected: rowSegments[i].value == selectedValue,
                singleLine: singleRow,
                semanticActionPrefix: semanticActionPrefix,
                activeSuffix: activeSuffix,
                itemUnitLabel: itemUnitLabel,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelected(rowSegments[i].value);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCompactGrid(BuildContext context) {
    final rows = <Widget>[];
    var startIdx = 0;

    // Quando a contagem é ímpar (ex.: 5 status no Painel Admin), destaca o
    // primeiro filtro ("Todas") em largura total para evitar célula órfã abaixo.
    if (segments.length.isOdd && segments.length > 1) {
      rows.add(_buildRow(context, [segments.first]));
      startIdx = 1;
    }

    for (var i = startIdx; i < segments.length; i += 2) {
      final pair = segments.sublist(i, (i + 2).clamp(0, segments.length));
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 4));
      rows.add(_buildRow(context, pair));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

class _SegmentTile<T> extends StatelessWidget {
  const _SegmentTile({
    required this.segment,
    required this.selected,
    required this.onTap,
    required this.semanticActionPrefix,
    required this.activeSuffix,
    required this.itemUnitLabel,
    this.singleLine = false,
  });

  final AppFilterSegment<T> segment;
  final bool selected;
  final VoidCallback onTap;
  final String semanticActionPrefix;
  final String activeSuffix;
  final String itemUnitLabel;
  final bool singleLine;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final primary = theme.colorScheme.primary;
    final onPrimary = theme.colorScheme.onPrimary;

    final labelColor =
        selected ? (isDark ? tokens.textPrimary : primary) : tokens.textPrimary;
    final countBg = selected
        ? primary
        : (isDark ? tokens.surfaceElevated : tokens.borderSubtle);
    final countFg = selected ? onPrimary : tokens.textPrimary;

    final semanticText = selected
        ? '${segment.label}, $activeSuffix'
        : '$semanticActionPrefix ${segment.label}';
    final semanticWithCount = segment.count == null
        ? semanticText
        : '$semanticText, ${segment.count} $itemUnitLabel';

    return AppPressable(
      minSize: 48,
      borderRadius: 14,
      haptic: false,
      selected: selected,
      semanticLabel: semanticWithCount,
      onTap: onTap,
      child: AnimatedContainer(
          duration:
              reduceMotion ? Duration.zero : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? (isDark ? tokens.primarySoft : tokens.surfaceElevated)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? (isDark
                      ? primary.withValues(alpha: 0.65)
                      : primary.withValues(alpha: 0.30))
                  : Colors.transparent,
              width: 1.2,
            ),
            boxShadow: (selected && !isDark)
                ? [
                    BoxShadow(
                      color: primary.withValues(alpha: 0.10),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.max,
            children: [
              if (segment.dotColor != null) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: segment.dotColor,
                    shape: BoxShape.circle,
                    border: selected
                        ? Border.all(
                            color: segment.dotColor!.withValues(alpha: 0.28),
                            width: 2,
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 7),
              ] else if (segment.icon != null) ...[
                Icon(segment.icon, size: 15, color: labelColor),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  segment.label,
                  maxLines: singleLine ? 1 : 3,
                  overflow: singleLine ? TextOverflow.ellipsis : TextOverflow.visible,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: labelColor,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    height: 1.15,
                  ),
                ),
              ),
              if (segment.count != null) ...[
                const SizedBox(width: 6),
                AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: countBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${segment.count}',
                    style: theme.textTheme.labelSmall?.tabular.copyWith(
                      color: countFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
    );
  }
}
