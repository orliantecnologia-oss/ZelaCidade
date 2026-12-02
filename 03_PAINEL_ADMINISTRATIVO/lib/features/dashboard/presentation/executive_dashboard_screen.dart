import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

import '../../../core/widgets/admin_page_header.dart';

/// Painel Executivo 2.0 — Indicadores dinâmicos por período/secretaria,
/// 4 gráficos analíticos interativos, radar preventivo de SLA e fila prioritária.
class ExecutiveDashboardScreen extends ConsumerWidget {
  const ExecutiveDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    final snapshotAsync = ref.watch(analyticsSnapshotProvider);
    final selectedPeriod = ref.watch(analyticsPeriodProvider);
    final selectedDeptId = ref.watch(analyticsDepartmentFilterProvider);
    final muni = ref.watch(activeMunicipalityProvider).asData?.value;
    final workOrders = ref.watch(workOrdersProvider).asData?.value ?? const [];
    final categories =
        ref.watch(categoriesProvider).asData?.value ?? ItaperunaSeed.categories;
    final departments =
        ref.watch(departmentsProvider).asData?.value ?? ItaperunaSeed.departments;

    return Title(
      title: 'Painel Executivo • ZelaCidade Admin',
      color: primary,
      child: RefreshIndicator(
        onRefresh: () async => ref.read(dataRevisionProvider.notifier).bump(),
        child: Scrollbar(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1380),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AdminPageHeader(
                        title: 'Painel Executivo Urbano',
                        subtitle:
                            'Inteligência operacional, SLA por setor e transparência • ${muni?.displayCity ?? 'Itaperuna • RJ'}',
                        actions: [
                          OutlinedButton.icon(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              context.go('/map');
                            },
                            icon: const Icon(LucideIcons.mapPin, size: 17),
                            label: const Text('Mapa operacional'),
                          ),
                          FilledButton.icon(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              context.go('/triage');
                            },
                            icon: const Icon(LucideIcons.inbox, size: 17),
                            label: const Text('Fila de triagem'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _AnalyticsFilterStrip(
                        selectedPeriod: selectedPeriod,
                        selectedDepartmentId: selectedDeptId,
                        departments: departments,
                        onSelectPeriod: (p) => ref
                            .read(analyticsPeriodProvider.notifier)
                            .setPeriod(p),
                        onSelectDepartment: (d) => ref
                            .read(analyticsDepartmentFilterProvider.notifier)
                            .setDepartment(d),
                      ),
                      const SizedBox(height: 16),
                      snapshotAsync.when(
                        loading: () => const AppSkeletonList(itemCount: 4),
                        error: (_, _) => AppErrorView(
                          message:
                              'Não foi possível carregar os indicadores do painel.',
                          onRetry: () =>
                              ref.read(dataRevisionProvider.notifier).bump(),
                        ),
                        data: (snap) {
                          final awaitingValidationWo = workOrders
                              .where(
                                (w) =>
                                    w.status ==
                                        WorkOrderStatus.awaitingValidation ||
                                    w.status == WorkOrderStatus.completedByTeam,
                              )
                              .length;
                          final resolvedShare =
                              snap.resolutionRatePercent.round();

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppCard(
                                backgroundColor: tokens.civicTint,
                                borderColor: tokens.civicBorder,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                child: Wrap(
                                  spacing: 12,
                                  runSpacing: 8,
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          LucideIcons.zap,
                                          size: 17,
                                          color: primary,
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            muni?.institutionalMode.shortBadge ??
                                                'Operação independente ativa',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.copyWith(color: primary),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        if (snap.inTriageCount > 0)
                                          ActionChip(
                                            materialTapTargetSize:
                                                MaterialTapTargetSize.padded,
                                            label: Text(
                                              '${AppFormatters.integer(snap.inTriageCount)} para triagem',
                                            ),
                                            onPressed: () {
                                              HapticFeedback.lightImpact();
                                              context.go('/triage');
                                            },
                                          ),
                                        if (awaitingValidationWo > 0)
                                          ActionChip(
                                            materialTapTargetSize:
                                                MaterialTapTargetSize.padded,
                                            label: Text(
                                              '${AppFormatters.integer(awaitingValidationWo)} OS aguardando validação',
                                            ),
                                            onPressed: () {
                                              HapticFeedback.lightImpact();
                                              context.go('/work-orders');
                                            },
                                          ),
                                        if (snap.overdueCount > 0)
                                          ActionChip(
                                            materialTapTargetSize:
                                                MaterialTapTargetSize.padded,
                                            backgroundColor: tokens.dangerBg,
                                            side: BorderSide(
                                              color: tokens.danger
                                                  .withValues(alpha: 0.35),
                                            ),
                                            label: Text(
                                              '${AppFormatters.integer(snap.overdueCount)} SLA vencido',
                                              style: TextStyle(
                                                color: tokens.danger,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            onPressed: () {
                                              HapticFeedback.lightImpact();
                                              context.go('/triage');
                                            },
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final cols = constraints.maxWidth >= 1040
                                      ? 4
                                      : constraints.maxWidth >= 620
                                          ? 2
                                          : 1;
                                  final cards = [
                                    _KpiCard(
                                      label: 'Demandas no ciclo',
                                      value: AppFormatters.integer(
                                        snap.totalCount,
                                      ),
                                      badgeText: snap.totalDeltaPercent != null
                                          ? '${snap.totalDeltaPercent! >= 0 ? '+' : ''}${snap.totalDeltaPercent}% vs ant.'
                                          : '${snap.inTriageCount} triagem',
                                      hint:
                                          '${snap.openCount} abertas • ${snap.inTriageCount} em triagem',
                                      icon: LucideIcons.layers,
                                      accent: primary,
                                    ),
                                    _KpiCard(
                                      label: 'Em campo / Setor',
                                      value: AppFormatters.integer(
                                        snap.inExecutionCount,
                                      ),
                                      badgeText:
                                          '${AppFormatters.integer(workOrders.length)} OS',
                                      hint:
                                          'Ordens de serviço em execução e agendadas',
                                      icon: LucideIcons.wrench,
                                      accent: tokens.info,
                                    ),
                                    _KpiCard(
                                      label: 'Resolvidas no ciclo',
                                      value: AppFormatters.integer(
                                        snap.resolvedCount,
                                      ),
                                      badgeText: '$resolvedShare% taxa',
                                      hint:
                                          'Média ${AppFormatters.decimal(snap.avgResolutionHours)}h • Nota ${AppFormatters.decimal(snap.satisfactionAverage)}/5',
                                      icon: LucideIcons.circleCheck,
                                      accent: tokens.success,
                                    ),
                                    _KpiCard(
                                      label: 'SLA vencido / Reabertas',
                                      value: AppFormatters.integer(
                                        snap.overdueCount,
                                      ),
                                      badgeText: snap.overdueCount > 0
                                          ? 'Atenção'
                                          : 'Em dia',
                                      hint:
                                          '${AppFormatters.integer(snap.reopenedCount)} reaberta(s) • ${AppFormatters.integer(snap.slaWatchlist.length)} no radar',
                                      icon: LucideIcons.triangleAlert,
                                      accent: snap.overdueCount > 0
                                          ? tokens.danger
                                          : tokens.success,
                                    ),
                                  ];

                                  if (cols == 1) {
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        for (var i = 0;
                                            i < cards.length;
                                            i++) ...[
                                          cards[i],
                                          if (i < cards.length - 1)
                                            const SizedBox(height: 10),
                                        ],
                                      ],
                                    );
                                  }

                                  if (cols == 2) {
                                    return Column(
                                      children: [
                                        IntrinsicHeight(
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              Expanded(child: cards[0]),
                                              const SizedBox(width: 12),
                                              Expanded(child: cards[1]),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        IntrinsicHeight(
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              Expanded(child: cards[2]),
                                              const SizedBox(width: 12),
                                              Expanded(child: cards[3]),
                                            ],
                                          ),
                                        ),
                                      ],
                                    );
                                  }

                                  return IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        for (var i = 0;
                                            i < cards.length;
                                            i++) ...[
                                          Expanded(child: cards[i]),
                                          if (i < cards.length - 1)
                                            const SizedBox(width: 12),
                                        ],
                                      ],
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 16),
                              // Gráficos principais: Tendência Temporal + Rosca por Categoria
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final wide = constraints.maxWidth >= 920;
                                  final trendChart = ZelaTrendAreaChart(
                                    buckets: snap.trendBuckets,
                                    subtitle:
                                        'Comparativo de entradas e entregas (${snap.period.label})',
                                  );
                                  final donutChart = ZelaDonutChart(
                                    slices: snap.categorySlices,
                                    title: 'Distribuição por categoria',
                                    subtitle:
                                        'Toque em uma categoria para destacar',
                                  );
                                  if (!wide) {
                                    return Column(
                                      children: [
                                        trendChart,
                                        const SizedBox(height: 12),
                                        donutChart,
                                      ],
                                    );
                                  }
                                  return Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(flex: 6, child: trendChart),
                                      const SizedBox(width: 12),
                                      Expanded(flex: 5, child: donutChart),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 16),
                              _OperationalPipelineCard(
                                snap: snap,
                                awaitingValidationWo: awaitingValidationWo,
                                onOpenTriage: () => context.go('/triage'),
                                onOpenWorkOrders: () =>
                                    context.go('/work-orders'),
                              ),
                              const SizedBox(height: 16),
                              // Gráficos comparativos: SLA por Secretaria + Ranking de Bairros
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final twoCols = constraints.maxWidth >= 860;
                                  final maxDeptTotal = snap.departmentSla.isEmpty
                                      ? 1.0
                                      : snap.departmentSla
                                          .map((e) => e.total)
                                          .reduce((a, b) => a > b ? a : b)
                                          .toDouble();
                                  final slaChart =
                                      ZelaHorizontalComparisonChart(
                                    title: 'Desempenho de SLA por secretaria',
                                    subtitle:
                                        'Volume atribuído, cumprimento de prazo e tempo médio',
                                    items: [
                                      for (final d in snap.departmentSla)
                                        ComparisonBarItem(
                                          id: d.id,
                                          label: '${d.acronym} • ${d.name}',
                                          sublabel:
                                              '${d.resolvedCount} concluída(s) • Média ${AppFormatters.decimal(d.avgResolutionHours)}h',
                                          primaryValue: d.total.toDouble(),
                                          maxValue: maxDeptTotal,
                                          trailingLabel:
                                              '${d.total} demanda(s)',
                                          secondaryLabel:
                                              '${d.onTimePercent.round()}% no prazo',
                                          color: d.overdueCount > 0
                                              ? tokens.warning
                                              : tokens.success,
                                        ),
                                    ],
                                    onTapItem: (item) {
                                      ref
                                          .read(
                                            analyticsDepartmentFilterProvider
                                                .notifier,
                                          )
                                          .setDepartment(
                                            selectedDeptId == item.id
                                                ? null
                                                : item.id,
                                          );
                                    },
                                  );

                                  final maxNbTotal =
                                      snap.neighborhoodRanking.isEmpty
                                          ? 1.0
                                          : snap.neighborhoodRanking
                                              .map((e) => e.total)
                                              .reduce((a, b) => a > b ? a : b)
                                              .toDouble();
                                  final nbChart = ZelaHorizontalComparisonChart(
                                    title: 'Ranking de bairros e apoios',
                                    subtitle:
                                        'Concentração territorial e engajamento comunitário',
                                    items: [
                                      for (final n in snap.neighborhoodRanking
                                          .take(6))
                                        ComparisonBarItem(
                                          id: n.id,
                                          label: '${n.name} (Zona ${n.zone})',
                                          sublabel:
                                              '${n.resolved} resolvida(s) • ${n.supportSum} apoio(s)',
                                          primaryValue: n.total.toDouble(),
                                          maxValue: maxNbTotal,
                                          trailingLabel:
                                              '${n.total} registro(s)',
                                          secondaryLabel:
                                              '${n.resolutionRatePercent.round()}% resolvido',
                                          color: primary,
                                        ),
                                    ],
                                  );

                                  if (!twoCols) {
                                    return Column(
                                      children: [
                                        slaChart,
                                        const SizedBox(height: 12),
                                        nbChart,
                                      ],
                                    );
                                  }
                                  return Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(child: slaChart),
                                      const SizedBox(width: 12),
                                      Expanded(child: nbChart),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 16),
                              if (snap.slaWatchlist.isNotEmpty) ...[
                                _SlaWatchlistCard(
                                  items: snap.slaWatchlist,
                                  categories: categories,
                                  onOpenItem: (occ) =>
                                      context.push('/occurrences/${occ.id}'),
                                ),
                                const SizedBox(height: 16),
                              ],
                              AppCard(
                                backgroundColor: tokens.civicTint,
                                borderColor: tokens.civicBorder,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ExcludeSemantics(
                                      child: Icon(
                                        LucideIcons.barChart3,
                                        size: 20,
                                        color: primary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Semantics(
                                            header: true,
                                            child: Text(
                                              'Metodologia transparente dos indicadores (RN030)',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleSmall,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Tempo médio de solução (${AppFormatters.decimal(snap.avgResolutionHours)}h) e taxa de resolução ($resolvedShare%) consideram o ciclo selecionado sem filtrar demandas reabertas ou encerradas sem execução.',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnalyticsFilterStrip extends StatelessWidget {
  const _AnalyticsFilterStrip({
    required this.selectedPeriod,
    required this.selectedDepartmentId,
    required this.departments,
    required this.onSelectPeriod,
    required this.onSelectDepartment,
  });

  final AnalyticsPeriod selectedPeriod;
  final String? selectedDepartmentId;
  final List<Department> departments;
  final ValueChanged<AnalyticsPeriod> onSelectPeriod;
  final ValueChanged<String?> onSelectDepartment;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Icon(LucideIcons.calendar, size: 16, color: tokens.textSecondary),
              Text(
                'Período:',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              for (final period in AnalyticsPeriod.values)
                ChoiceChip(
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  label: Text(period.shortLabel),
                  selected: selectedPeriod == period,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    onSelectPeriod(period);
                  },
                ),
            ],
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 220, maxWidth: 320),
            child: DropdownButtonFormField<String?>(
              initialValue: selectedDepartmentId,
              isExpanded: true,
              isDense: true,
              decoration: const InputDecoration(
                labelText: 'Filtrar por secretaria',
                prefixIcon: Icon(LucideIcons.building2, size: 16),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Todas as secretarias'),
                ),
                for (final dept in departments)
                  DropdownMenuItem<String?>(
                    value: dept.id,
                    child: Text(
                      '${dept.acronym} • ${dept.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: onSelectDepartment,
            ),
          ),
        ],
      ),
    );
  }
}

class _SlaWatchlistCard extends StatelessWidget {
  const _SlaWatchlistCard({
    required this.items,
    required this.categories,
    required this.onOpenItem,
  });

  final List<Occurrence> items;
  final List<OccurrenceCategory> categories;
  final ValueChanged<Occurrence> onOpenItem;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Radar preventivo de SLA',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    'Solicitações abertas ordenadas pelo prazo mais crítico',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Builder(
              builder: (context) {
                final occ = items[i];
                final cat = categories.firstWhere(
                  (c) => c.id == occ.categoryId,
                  orElse: () => categories.first,
                );
                final overdue = occ.isSlaOverdue;
                final remaining = occ.slaDueAt.difference(DateTime.now());
                final slaText = overdue
                    ? 'Vencido há ${remaining.inHours.abs()}h'
                    : remaining.inHours < 24
                        ? 'Vence em ${remaining.inHours.clamp(1, 24)}h'
                        : 'Vence em ${remaining.inDays}d';

                return AppPressable(
                  borderRadius: 14,
                  semanticLabel:
                      'Abrir ${occ.protocol}: ${occ.title}. $slaText. Prioridade ${occ.priority.label}.',
                  onTap: () => onOpenItem(occ),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: overdue ? tokens.dangerBg : tokens.surfaceMuted,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: overdue
                            ? tokens.danger.withValues(alpha: 0.35)
                            : tokens.borderSubtle,
                      ),
                    ),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(cat.iconData, size: 17, color: cat.color),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${occ.protocol} • ${occ.title}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    '${occ.normalizedAddress} • ${occ.status.label}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            PriorityBadge(priority: occ.priority),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: overdue
                                    ? tokens.danger
                                    : tokens.warningBg,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                slaText,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.tabular
                                    .copyWith(
                                      color: overdue
                                          ? Colors.white
                                          : tokens.warning,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _OperationalPipelineCard extends StatelessWidget {
  const _OperationalPipelineCard({
    required this.snap,
    required this.awaitingValidationWo,
    required this.onOpenTriage,
    required this.onOpenWorkOrders,
  });

  final AnalyticsSnapshot snap;
  final int awaitingValidationWo;
  final VoidCallback onOpenTriage;
  final VoidCallback onOpenWorkOrders;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    final triageCount = snap.inTriageCount;
    final fieldCount = snap.inExecutionCount;
    final doneCount = snap.resolvedCount;
    final sum = (triageCount + fieldCount + awaitingValidationWo + doneCount)
        .clamp(1, 999999);

    final stages = [
      (
        label: 'Recebidas e Triagem',
        count: triageCount,
        color: primary,
        onTap: onOpenTriage,
      ),
      (
        label: 'Campo e Setores',
        count: fieldCount,
        color: tokens.warning,
        onTap: onOpenWorkOrders,
      ),
      (
        label: 'Validação de OS',
        count: awaitingValidationWo,
        color: tokens.info,
        onTap: onOpenWorkOrders,
      ),
      (
        label: 'Concluídas',
        count: doneCount,
        color: tokens.success,
        onTap: onOpenTriage,
      ),
    ];

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Fluxo operacional em tempo real',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Distribuição das demandas da entrada à validação final',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: SizedBox(
                height: 10,
                child: Row(
                  children: [
                    for (final stage in stages)
                      if (stage.count > 0)
                        Expanded(
                          flex: stage.count,
                          child: Container(color: stage.color),
                        ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCol = constraints.maxWidth < 760;
              if (twoCol) {
                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _PipelineStageButton(
                            label: stages[0].label,
                            count: stages[0].count,
                            total: sum,
                            color: stages[0].color,
                            onTap: stages[0].onTap,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _PipelineStageButton(
                            label: stages[1].label,
                            count: stages[1].count,
                            total: sum,
                            color: stages[1].color,
                            onTap: stages[1].onTap,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _PipelineStageButton(
                            label: stages[2].label,
                            count: stages[2].count,
                            total: sum,
                            color: stages[2].color,
                            onTap: stages[2].onTap,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _PipelineStageButton(
                            label: stages[3].label,
                            count: stages[3].count,
                            total: sum,
                            color: stages[3].color,
                            onTap: stages[3].onTap,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  for (var i = 0; i < stages.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(
                      child: _PipelineStageButton(
                        label: stages[i].label,
                        count: stages[i].count,
                        total: sum,
                        color: stages[i].color,
                        onTap: stages[i].onTap,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PipelineStageButton extends StatelessWidget {
  const _PipelineStageButton({
    required this.label,
    required this.count,
    required this.total,
    required this.color,
    required this.onTap,
  });

  final String label;
  final int count;
  final int total;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final pct = ((count / total) * 100).round();

    return AppPressable(
      borderRadius: 14,
      semanticLabel: '$label: $count item(ns), $pct por cento. Abrir fila.',
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: tokens.surfaceMuted,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: tokens.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  AppFormatters.integer(count),
                  style: Theme.of(context).textTheme.titleLarge?.tabular,
                ),
                Text(
                  '($pct%)',
                  style: Theme.of(context).textTheme.labelSmall?.tabular.copyWith(
                        color: tokens.textSecondary,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.badgeText,
    required this.hint,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final String badgeText;
  final String hint;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return MergeSemantics(
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 18, color: accent),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: tokens.textSecondary,
                          height: 1.2,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                Text(
                  value,
                  style: Theme.of(context)
                      .textTheme
                      .displayMedium
                      ?.tabular
                      .copyWith(fontSize: 30, fontWeight: FontWeight.w800),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isDark
                        ? tokens.surfaceMuted
                        : accent.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    badgeText,
                    style: Theme.of(context).textTheme.labelSmall?.tabular.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              hint,
              style: Theme.of(context).textTheme.bodySmall?.tabular,
            ),
          ],
        ),
      ),
    );
  }
}
