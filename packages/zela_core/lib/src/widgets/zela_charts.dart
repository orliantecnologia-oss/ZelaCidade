import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/analytics_models.dart';
import '../theme/app_brand_tokens.dart';
import '../theme/app_typography.dart';
import '../utils/formatters.dart';
import 'app_card.dart';

/// Gráfico de tendência temporal (entradas vs. resoluções) com preenchimento suave,
/// seleção interativa de ponto e suporte completo a Tema Claro/Escuro e WCAG AA.
class ZelaTrendAreaChart extends StatefulWidget {
  const ZelaTrendAreaChart({
    super.key,
    required this.buckets,
    this.title = 'Tendência de entradas vs. resoluções',
    this.subtitle = 'Evolução por janela temporal no ciclo selecionado',
  });

  final List<TrendBucket> buckets;
  final String title;
  final String subtitle;

  @override
  State<ZelaTrendAreaChart> createState() => _ZelaTrendAreaChartState();
}

class _ZelaTrendAreaChartState extends State<ZelaTrendAreaChart> {
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    final resolvedColor = tokens.success;
    final maxVal = widget.buckets.fold<int>(
      1,
      (m, b) => math.max(m, math.max(b.openedCount, b.resolvedCount)),
    );
    final selected = (_selectedIndex != null &&
            _selectedIndex! >= 0 &&
            _selectedIndex! < widget.buckets.length)
        ? widget.buckets[_selectedIndex!]
        : null;

    final totalOpened =
        widget.buckets.fold<int>(0, (s, b) => s + b.openedCount);
    final totalResolved =
        widget.buckets.fold<int>(0, (s, b) => s + b.resolvedCount);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      widget.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.subtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  _LegendPill(
                    color: primary,
                    label: 'Abertas ($totalOpened)',
                  ),
                  _LegendPill(
                    color: resolvedColor,
                    label: 'Resolvidas ($totalResolved)',
                  ),
                ],
              ),
            ],
          ),
          if (selected != null) ...[
            const SizedBox(height: 10),
            Semantics(
              container: true,
              liveRegion: true,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: tokens.civicTint,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: tokens.civicBorder),
                ),
                child: Text(
                  'Até ${selected.label}: ${selected.openedCount} aberta(s) • ${selected.resolvedCount} resolvida(s)',
                  style: Theme.of(context).textTheme.labelMedium?.tabular,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Semantics(
            label:
                '${widget.title}. Total no período: $totalOpened abertas e $totalResolved resolvidas.',
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) {
                    if (widget.buckets.isEmpty || width <= 0) return;
                    final idx = ((d.localPosition.dx / width) *
                            widget.buckets.length)
                        .floor()
                        .clamp(0, widget.buckets.length - 1);
                    setState(() => _selectedIndex = idx);
                  },
                  child: SizedBox(
                    height: 196,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _TrendChartPainter(
                        buckets: widget.buckets,
                        maxVal: maxVal,
                        openedColor: primary,
                        resolvedColor: resolvedColor,
                        gridColor: tokens.borderSubtle,
                        labelColor: tokens.textSecondary,
                        selectedIndex: _selectedIndex,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < widget.buckets.length; i++)
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => _selectedIndex = i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        widget.buckets[i].label,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelSmall?.tabular.copyWith(
                              color: _selectedIndex == i
                                  ? primary
                                  : tokens.textSecondary,
                              fontWeight: _selectedIndex == i
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrendChartPainter extends CustomPainter {
  const _TrendChartPainter({
    required this.buckets,
    required this.maxVal,
    required this.openedColor,
    required this.resolvedColor,
    required this.gridColor,
    required this.labelColor,
    required this.selectedIndex,
  });

  final List<TrendBucket> buckets;
  final int maxVal;
  final Color openedColor;
  final Color resolvedColor;
  final Color gridColor;
  final Color labelColor;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty) return;
    const topPad = 14.0;
    const bottomPad = 12.0;
    const leftPad = 28.0;
    const rightPad = 12.0;
    final chartW = (size.width - leftPad - rightPad).clamp(1.0, double.infinity);
    final chartH =
        (size.height - topPad - bottomPad).clamp(1.0, double.infinity);

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    // 4 linhas de grade horizontais com rótulos numéricos
    for (var g = 0; g <= 3; g++) {
      final t = g / 3;
      final y = topPad + chartH * (1 - t);
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(size.width - rightPad, y),
        gridPaint,
      );
      final val = (maxVal * t).round();
      final tp = TextPainter(
        text: TextSpan(
          text: '$val',
          style: TextStyle(
            color: labelColor,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    List<Offset> pointsFor(int Function(TrendBucket) selector) {
      if (buckets.length == 1) {
        final v = selector(buckets.first);
        final y = topPad + chartH * (1 - (v / maxVal));
        return [Offset(leftPad + chartW / 2, y)];
      }
      return [
        for (var i = 0; i < buckets.length; i++)
          Offset(
            leftPad + (chartW * i) / (buckets.length - 1),
            topPad + chartH * (1 - (selector(buckets[i]) / maxVal)),
          ),
      ];
    }

    final openedPts = pointsFor((b) => b.openedCount);
    final resolvedPts = pointsFor((b) => b.resolvedCount);

    void drawSeries(List<Offset> pts, Color color, {bool fillArea = true}) {
      if (pts.isEmpty) return;
      final linePath = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 0; i < pts.length - 1; i++) {
        final p0 = pts[i];
        final p1 = pts[i + 1];
        final cx = (p0.dx + p1.dx) / 2;
        linePath.cubicTo(cx, p0.dy, cx, p1.dy, p1.dx, p1.dy);
      }

      if (fillArea && pts.length > 1) {
        final areaPath = Path.from(linePath)
          ..lineTo(pts.last.dx, topPad + chartH)
          ..lineTo(pts.first.dx, topPad + chartH)
          ..close();
        canvas.drawPath(
          areaPath,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                color.withValues(alpha: 0.22),
                color.withValues(alpha: 0.01),
              ],
            ).createShader(Rect.fromLTWH(leftPad, topPad, chartW, chartH)),
        );
      }

      canvas.drawPath(
        linePath,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round,
      );

      for (var i = 0; i < pts.length; i++) {
        final active = selectedIndex == i;
        canvas.drawCircle(
          pts[i],
          active ? 5.5 : 3.6,
          Paint()..color = color,
        );
        if (active) {
          canvas.drawCircle(
            pts[i],
            8.5,
            Paint()
              ..color = color.withValues(alpha: 0.24)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5,
          );
        }
      }
    }

    if (selectedIndex != null &&
        selectedIndex! >= 0 &&
        selectedIndex! < openedPts.length) {
      final sx = openedPts[selectedIndex!].dx;
      canvas.drawLine(
        Offset(sx, topPad),
        Offset(sx, topPad + chartH),
        Paint()
          ..color = openedColor.withValues(alpha: 0.35)
          ..strokeWidth = 1.4,
      );
    }

    drawSeries(openedPts, openedColor);
    drawSeries(resolvedPts, resolvedColor, fillArea: false);
  }

  @override
  bool shouldRepaint(covariant _TrendChartPainter oldDelegate) =>
      oldDelegate.buckets != buckets ||
      oldDelegate.maxVal != maxVal ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.openedColor != openedColor ||
      oldDelegate.resolvedColor != resolvedColor;
}

/// Gráfico de rosca (Donut Chart) interativo para distribuição de categorias/status.
class ZelaDonutChart extends StatefulWidget {
  const ZelaDonutChart({
    super.key,
    required this.slices,
    required this.title,
    required this.subtitle,
    this.centerLabel = 'Registros',
    this.onSelectSlice,
  });

  final List<CategoryChartSlice> slices;
  final String title;
  final String subtitle;
  final String centerLabel;
  final ValueChanged<CategoryChartSlice>? onSelectSlice;

  @override
  State<ZelaDonutChart> createState() => _ZelaDonutChartState();
}

class _ZelaDonutChartState extends State<ZelaDonutChart> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final total = widget.slices.fold<int>(0, (s, e) => s + e.count);
    final selected = widget.slices.cast<CategoryChartSlice?>().firstWhere(
          (s) => s?.id == _selectedId,
          orElse: () => null,
        );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              widget.title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            widget.subtitle,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          if (widget.slices.isEmpty || total == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'Sem ocorrências no período selecionado.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final stacked = constraints.maxWidth < 460;
                final donut = SizedBox(
                  width: 164,
                  height: 164,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(164, 164),
                        painter: _DonutPainter(
                          slices: widget.slices,
                          total: total,
                          selectedId: _selectedId,
                          trackColor: tokens.surfaceMuted,
                        ),
                      ),
                      ExcludeSemantics(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              AppFormatters.integer(
                                selected?.count ?? total,
                              ),
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.tabular
                                  .copyWith(fontWeight: FontWeight.w800),
                            ),
                            Text(
                              selected != null
                                  ? '${((selected.count / total) * 100).round()}%'
                                  : widget.centerLabel,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(color: tokens.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );

                final legend = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final slice in widget.slices.take(6)) ...[
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          setState(() {
                            _selectedId =
                                _selectedId == slice.id ? null : slice.id;
                          });
                          widget.onSelectSlice?.call(slice);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _selectedId == slice.id
                                ? tokens.civicTint
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: slice.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  slice.name,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: tokens.textPrimary,
                                        fontWeight: _selectedId == slice.id
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${slice.count} (${((slice.count / total) * 100).round()}%)',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.tabular,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                );

                if (stacked) {
                  return Column(
                    children: [
                      Center(child: donut),
                      const SizedBox(height: 16),
                      legend,
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    donut,
                    const SizedBox(width: 18),
                    Expanded(child: legend),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.slices,
    required this.total,
    required this.selectedId,
    required this.trackColor,
  });

  final List<CategoryChartSlice> slices;
  final int total;
  final String? selectedId;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 14;
    const strokeWidth = 22.0;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    if (total <= 0) return;
    var startAngle = -math.pi / 2;
    const gap = 0.035;

    for (final slice in slices) {
      final sweep = (slice.count / total) * (2 * math.pi);
      final isSelected = selectedId == slice.id;
      final paint = Paint()
        ..color = slice.color.withValues(
          alpha: selectedId == null || isSelected ? 1.0 : 0.35,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? strokeWidth + 5 : strokeWidth
        ..strokeCap = StrokeCap.butt;

      final adjustedSweep = math.max(0.05, sweep - gap);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        adjustedSweep,
        false,
        paint,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.slices != slices ||
      oldDelegate.total != total ||
      oldDelegate.selectedId != selectedId;
}

class _LegendPill extends StatelessWidget {
  const _LegendPill({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.tabular,
        ),
      ],
    );
  }
}

/// Item para gráfico de barras horizontais comparativas (SLA por secretaria ou ranking de bairros).
@immutable
class ComparisonBarItem {
  const ComparisonBarItem({
    required this.id,
    required this.label,
    required this.sublabel,
    required this.primaryValue,
    required this.maxValue,
    required this.trailingLabel,
    required this.color,
    this.secondaryLabel,
  });

  final String id;
  final String label;
  final String sublabel;
  final double primaryValue;
  final double maxValue;
  final String trailingLabel;
  final Color color;
  final String? secondaryLabel;
}

/// Gráfico de barras horizontais moderno com numerais tabulares e acessibilidade completa.
class ZelaHorizontalComparisonChart extends StatelessWidget {
  const ZelaHorizontalComparisonChart({
    super.key,
    required this.title,
    required this.subtitle,
    required this.items,
    this.emptyMessage = 'Sem dados disponíveis no período.',
    this.onTapItem,
  });

  final String title;
  final String subtitle;
  final List<ComparisonBarItem> items;
  final String emptyMessage;
  final ValueChanged<ComparisonBarItem>? onTapItem;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                emptyMessage,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          else
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              _ComparisonBarRow(
                item: items[i],
                tokens: tokens,
                onTap: onTapItem == null ? null : () => onTapItem!(items[i]),
              ),
            ],
        ],
      ),
    );
  }
}

class _ComparisonBarRow extends StatelessWidget {
  const _ComparisonBarRow({
    required this.item,
    required this.tokens,
    this.onTap,
  });

  final ComparisonBarItem item;
  final AppBrandTokens tokens;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pct = item.maxValue <= 0
        ? 0.0
        : (item.primaryValue / item.maxValue).clamp(0.0, 1.0);
    final content = MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: item.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      item.label,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
              Text(
                item.trailingLabel,
                style: Theme.of(context).textTheme.labelMedium?.tabular.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 2,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(
                item.sublabel,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
              ),
              if (item.secondaryLabel != null)
                Text(
                  item.secondaryLabel!,
                  style: Theme.of(context).textTheme.labelSmall?.tabular.copyWith(
                        color: item.color,
                        fontWeight: FontWeight.w600,
                      ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 8,
                backgroundColor: tokens.surfaceMuted,
                valueColor: AlwaysStoppedAnimation<Color>(item.color),
              ),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
        child: content,
      ),
    );
  }
}
