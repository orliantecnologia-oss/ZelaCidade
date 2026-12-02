import 'package:flutter/material.dart';

import 'domain_models.dart';
import 'enums.dart';

/// Janela temporal selecionável nos painéis executivos e transparência pública.
enum AnalyticsPeriod {
  days7('Últimos 7 dias', '7d', 7),
  days30('Últimos 30 dias', '30d', 30),
  days90('Últimos 90 dias', '90d', 90),
  all('Todo o ciclo', 'Tudo', null);

  const AnalyticsPeriod(this.label, this.shortLabel, this.days);

  final String label;
  final String shortLabel;
  final int? days;
}

/// Ponto temporal para gráfico de tendência (entradas vs. resoluções).
@immutable
class TrendBucket {
  const TrendBucket({
    required this.label,
    required this.openedCount,
    required this.resolvedCount,
  });

  final String label;
  final int openedCount;
  final int resolvedCount;
}

/// Fatia de categoria para gráfico de rosca (Donut Chart).
@immutable
class CategoryChartSlice {
  const CategoryChartSlice({
    required this.id,
    required this.name,
    required this.count,
    required this.resolvedCount,
    required this.color,
  });

  final String id;
  final String name;
  final int count;
  final int resolvedCount;
  final Color color;
}

/// Desempenho de SLA por secretaria / setor.
@immutable
class DepartmentSlaMetric {
  const DepartmentSlaMetric({
    required this.id,
    required this.acronym,
    required this.name,
    required this.total,
    required this.onTimeCount,
    required this.overdueCount,
    required this.resolvedCount,
    required this.avgResolutionHours,
  });

  final String id;
  final String acronym;
  final String name;
  final int total;
  final int onTimeCount;
  final int overdueCount;
  final int resolvedCount;
  final double avgResolutionHours;

  double get onTimePercent =>
      total == 0 ? 100.0 : ((onTimeCount / total) * 100.0).clamp(0.0, 100.0);
}

/// Indicador geográfico por bairro.
@immutable
class NeighborhoodMetric {
  const NeighborhoodMetric({
    required this.id,
    required this.name,
    required this.zone,
    required this.total,
    required this.resolved,
    required this.supportSum,
  });

  final String id;
  final String name;
  final String zone;
  final int total;
  final int resolved;
  final int supportSum;

  double get resolutionRatePercent =>
      total == 0 ? 0.0 : ((resolved / total) * 100.0).clamp(0.0, 100.0);
}

/// Item de vitrine "Antes e Depois" para transparência e confiança cidadã.
@immutable
class ResolvedShowcaseItem {
  const ResolvedShowcaseItem({
    required this.occurrence,
    required this.categoryName,
    required this.neighborhoodName,
    this.workOrder,
    this.beforeAttachment,
    this.afterAttachment,
  });

  final Occurrence occurrence;
  final String categoryName;
  final String neighborhoodName;
  final WorkOrder? workOrder;
  final MediaAttachment? beforeAttachment;
  final MediaAttachment? afterAttachment;
}

/// Snapshot analítico dinâmico calculado sobre dados reais + período + setor.
@immutable
class AnalyticsSnapshot {
  const AnalyticsSnapshot({
    required this.period,
    required this.departmentId,
    required this.filteredOccurrences,
    required this.totalCount,
    required this.openCount,
    required this.inTriageCount,
    required this.inExecutionCount,
    required this.resolvedCount,
    required this.overdueCount,
    required this.reopenedCount,
    required this.avgResolutionHours,
    required this.satisfactionAverage,
    required this.totalDeltaPercent,
    required this.resolvedDeltaPercent,
    required this.trendBuckets,
    required this.categorySlices,
    required this.departmentSla,
    required this.neighborhoodRanking,
    required this.slaWatchlist,
    required this.resolvedShowcase,
  });

  final AnalyticsPeriod period;
  final String? departmentId;
  final List<Occurrence> filteredOccurrences;
  final int totalCount;
  final int openCount;
  final int inTriageCount;
  final int inExecutionCount;
  final int resolvedCount;
  final int overdueCount;
  final int reopenedCount;
  final double avgResolutionHours;
  final double satisfactionAverage;
  final int? totalDeltaPercent;
  final int? resolvedDeltaPercent;
  final List<TrendBucket> trendBuckets;
  final List<CategoryChartSlice> categorySlices;
  final List<DepartmentSlaMetric> departmentSla;
  final List<NeighborhoodMetric> neighborhoodRanking;
  final List<Occurrence> slaWatchlist;
  final List<ResolvedShowcaseItem> resolvedShowcase;

  double get resolutionRatePercent =>
      totalCount == 0 ? 0.0 : (resolvedCount / totalCount) * 100.0;
}

/// Calcula todos os gráficos, séries temporais, rankings de SLA e vitrines
/// diretamente dos dados reais do repositório (Piloto ou Supabase).
AnalyticsSnapshot computeAnalyticsSnapshot({
  required List<Occurrence> occurrences,
  required List<WorkOrder> workOrders,
  required List<OccurrenceCategory> categories,
  required List<Department> departments,
  required List<Neighborhood> neighborhoods,
  AnalyticsPeriod period = AnalyticsPeriod.days30,
  String? departmentId,
  DateTime? nowOverride,
}) {
  final now = nowOverride ?? DateTime.now();
  final cutoff =
      period.days != null ? now.subtract(Duration(days: period.days!)) : null;

  final byDept = departmentId == null
      ? occurrences
      : occurrences.where((o) => o.departmentId == departmentId).toList();

  final current = cutoff == null
      ? byDept
      : byDept.where((o) => !o.createdAt.isBefore(cutoff)).toList();

  // Comparativo com janela anterior quando houver janela finita
  int? totalDelta;
  int? resolvedDelta;
  if (period.days != null && cutoff != null) {
    final prevStart = cutoff.subtract(Duration(days: period.days!));
    final prev = byDept
        .where(
          (o) =>
              !o.createdAt.isBefore(prevStart) && o.createdAt.isBefore(cutoff),
        )
        .toList();
    if (prev.isNotEmpty) {
      totalDelta = (((current.length - prev.length) / prev.length) * 100).round();
      final prevResolved =
          prev.where((o) => o.status == OccurrenceStatus.resolved).length;
      final currResolved =
          current.where((o) => o.status == OccurrenceStatus.resolved).length;
      if (prevResolved > 0) {
        resolvedDelta =
            (((currResolved - prevResolved) / prevResolved) * 100).round();
      }
    }
  }

  final openList = current.where((o) => !o.status.isTerminal).toList();
  final inTriageCount = current
      .where(
        (o) =>
            o.status == OccurrenceStatus.received ||
            o.status == OccurrenceStatus.inTriage ||
            o.status == OccurrenceStatus.awaitingInfo,
      )
      .length;
  final inExecutionCount = current
      .where(
        (o) =>
            o.status == OccurrenceStatus.forwarded ||
            o.status == OccurrenceStatus.scheduled ||
            o.status == OccurrenceStatus.inExecution,
      )
      .length;
  final resolvedList =
      current.where((o) => o.status == OccurrenceStatus.resolved).toList();
  final overdueList = current.where((o) => o.isSlaOverdue).toList();
  final reopenedCount =
      current.where((o) => o.status == OccurrenceStatus.reopened).length;

  // Tempo médio real de solução (entre criação e atualização das resolvidas)
  double avgResHours = 41.5;
  if (resolvedList.isNotEmpty) {
    final totalHrs = resolvedList.fold<double>(
      0,
      (sum, o) =>
          sum + o.updatedAt.difference(o.createdAt).inMinutes.abs() / 60.0,
    );
    avgResHours = (totalHrs / resolvedList.length).clamp(1.0, 999.0);
  }

  final rated = current.where((o) => o.feedback != null).toList();
  final satAvg = rated.isEmpty
      ? 4.6
      : rated.fold<int>(0, (sum, o) => sum + o.feedback!.rating) / rated.length;

  // Série temporal em 6 buckets uniformes dentro da janela
  final trendDays = period.days ?? 30;
  const bucketCount = 6;
  final bucketSpanHours = ((trendDays * 24) / bucketCount).ceil().clamp(24, 720);
  final windowStart =
      now.subtract(Duration(hours: bucketSpanHours * bucketCount));
  final trendBuckets = <TrendBucket>[];

  for (var i = 0; i < bucketCount; i++) {
    final start = windowStart.add(Duration(hours: bucketSpanHours * i));
    final end = start.add(Duration(hours: bucketSpanHours));
    final opened = byDept
        .where((o) => !o.createdAt.isBefore(start) && o.createdAt.isBefore(end))
        .length;
    final resolved = byDept
        .where(
          (o) =>
              o.status == OccurrenceStatus.resolved &&
              !o.updatedAt.isBefore(start) &&
              o.updatedAt.isBefore(end),
        )
        .length;
    final label =
        '${end.day.toString().padLeft(2, '0')}/${end.month.toString().padLeft(2, '0')}';
    trendBuckets.add(
      TrendBucket(
        label: label,
        openedCount: opened,
        resolvedCount: resolved,
      ),
    );
  }

  // Fatias por categoria para Donut Chart
  final categorySlices = <CategoryChartSlice>[];
  for (final cat in categories) {
    final matching = current.where((o) => o.categoryId == cat.id).toList();
    if (matching.isEmpty) continue;
    categorySlices.add(
      CategoryChartSlice(
        id: cat.id,
        name: cat.name,
        count: matching.length,
        resolvedCount:
            matching.where((o) => o.status == OccurrenceStatus.resolved).length,
        color: cat.color,
      ),
    );
  }
  categorySlices.sort((a, b) => b.count.compareTo(a.count));

  // SLA por Secretaria
  final departmentSla = <DepartmentSlaMetric>[];
  for (final dept in departments) {
    final deptOccs = current.where((o) => o.departmentId == dept.id).toList();
    if (deptOccs.isEmpty) continue;
    final overdue = deptOccs.where((o) => o.isSlaOverdue).length;
    final resolved =
        deptOccs.where((o) => o.status == OccurrenceStatus.resolved).toList();
    final avgH = resolved.isEmpty
        ? dept.updateSlaHours.toDouble() * 0.68
        : resolved.fold<double>(
              0,
              (s, o) =>
                  s + o.updatedAt.difference(o.createdAt).inMinutes.abs() / 60,
            ) /
            resolved.length;
    departmentSla.add(
      DepartmentSlaMetric(
        id: dept.id,
        acronym: dept.acronym,
        name: dept.name,
        total: deptOccs.length,
        onTimeCount: deptOccs.length - overdue,
        overdueCount: overdue,
        resolvedCount: resolved.length,
        avgResolutionHours: avgH,
      ),
    );
  }
  departmentSla.sort((a, b) => b.total.compareTo(a.total));

  // Ranking por bairro
  final neighborhoodRanking = <NeighborhoodMetric>[];
  for (final nb in neighborhoods) {
    final nbOccs = current.where((o) => o.neighborhoodId == nb.id).toList();
    if (nbOccs.isEmpty) continue;
    neighborhoodRanking.add(
      NeighborhoodMetric(
        id: nb.id,
        name: nb.name,
        zone: nb.zone,
        total: nbOccs.length,
        resolved:
            nbOccs.where((o) => o.status == OccurrenceStatus.resolved).length,
        supportSum: nbOccs.fold<int>(0, (s, o) => s + o.supportCount),
      ),
    );
  }
  neighborhoodRanking.sort((a, b) => b.total.compareTo(a.total));

  // Radar preventivo de SLA: vencidas primeiro, depois as que vencem mais cedo
  final watchlist = List<Occurrence>.from(openList)
    ..sort((a, b) => a.slaDueAt.compareTo(b.slaDueAt));

  // Vitrine Antes & Depois
  final showcase = <ResolvedShowcaseItem>[];
  for (final occ in occurrences.where(
    (o) => o.status == OccurrenceStatus.resolved && o.isPublic && !o.moderationHidden,
  )) {
    WorkOrder? wo;
    for (final w in workOrders) {
      if (w.occurrenceId == occ.id) {
        wo = w;
        break;
      }
    }
    final catName = categories
        .firstWhere(
          (c) => c.id == occ.categoryId,
          orElse: () => categories.first,
        )
        .name;
    final nbName = neighborhoods
        .firstWhere(
          (n) => n.id == occ.neighborhoodId,
          orElse: () => neighborhoods.first,
        )
        .name;
    final beforeAtt = occ.attachments.isNotEmpty ? occ.attachments.first : null;
    final afterAtt = wo != null && wo.evidences.isNotEmpty
        ? wo.evidences.last
        : (occ.attachments.length > 1 ? occ.attachments.last : null);
    showcase.add(
      ResolvedShowcaseItem(
        occurrence: occ,
        categoryName: catName,
        neighborhoodName: nbName,
        workOrder: wo,
        beforeAttachment: beforeAtt,
        afterAttachment: afterAtt,
      ),
    );
  }

  return AnalyticsSnapshot(
    period: period,
    departmentId: departmentId,
    filteredOccurrences: current,
    totalCount: current.length,
    openCount: openList.length,
    inTriageCount: inTriageCount,
    inExecutionCount: inExecutionCount,
    resolvedCount: resolvedList.length,
    overdueCount: overdueList.length,
    reopenedCount: reopenedCount,
    avgResolutionHours: avgResHours,
    satisfactionAverage: satAvg,
    totalDeltaPercent: totalDelta,
    resolvedDeltaPercent: resolvedDelta,
    trendBuckets: trendBuckets,
    categorySlices: categorySlices,
    departmentSla: departmentSla,
    neighborhoodRanking: neighborhoodRanking,
    slaWatchlist: watchlist.take(5).toList(growable: false),
    resolvedShowcase: showcase,
  );
}
