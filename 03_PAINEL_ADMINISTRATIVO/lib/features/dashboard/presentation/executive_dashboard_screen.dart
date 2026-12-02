import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

import '../../../core/widgets/admin_page_header.dart';

/// Painel Executivo de Indicadores, SLA e Transparência.
class ExecutiveDashboardScreen extends ConsumerWidget {
  const ExecutiveDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    final metricsAsync = ref.watch(dashboardMetricsProvider);
    final occurrencesAsync = ref.watch(allOccurrencesProvider);
    final muni = ref.watch(activeMunicipalityProvider).asData?.value;
    final workOrders = ref.watch(workOrdersProvider).asData?.value ?? const [];
    final categories =
        ref.watch(categoriesProvider).asData?.value ?? ItaperunaSeed.categories;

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
                            'Panorama operacional em tempo real • ${muni?.displayCity ?? 'Itaperuna • RJ'}',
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
                      const SizedBox(height: 16),
                      metricsAsync.when(
                        loading: () => const AppSkeletonList(itemCount: 4),
                        error: (_, _) => AppErrorView(
                          message:
                              'Não foi possível carregar os indicadores do painel.',
                          onRetry: () =>
                              ref.read(dataRevisionProvider.notifier).bump(),
                        ),
                        data: (m) {
                          final awaitingValidationWo = workOrders
                              .where(
                                (w) =>
                                    w.status ==
                                        WorkOrderStatus.awaitingValidation ||
                                    w.status == WorkOrderStatus.completedByTeam,
                              )
                              .length;
                          final needsTriageCount = m.newCount + m.inTriage;
                          final resolvedShare = m.total == 0
                              ? 0
                              : ((m.resolved / m.total) * 100).round();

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
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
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
                                        if (needsTriageCount > 0)
                                          ActionChip(
                                            materialTapTargetSize:
                                                MaterialTapTargetSize.padded,
                                            label: Text(
                                              '${AppFormatters.integer(needsTriageCount)} para triagem',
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
                                        if (m.overdueSla > 0)
                                          ActionChip(
                                            materialTapTargetSize:
                                                MaterialTapTargetSize.padded,
                                            backgroundColor: tokens.dangerBg,
                                            side: BorderSide(
                                              color: tokens.danger
                                                  .withValues(alpha: 0.35),
                                            ),
                                            label: Text(
                                              '${AppFormatters.integer(m.overdueSla)} SLA vencido',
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
                                      label: 'Total registradas',
                                      value: AppFormatters.integer(m.total),
                                      badgeText:
                                          '${AppFormatters.integer(needsTriageCount)} em fila',
                                      hint:
                                          '${m.newCount} nova(s) • ${m.inTriage} em triagem',
                                      icon: LucideIcons.layers,
                                      accent: primary,
                                    ),
                                    _KpiCard(
                                      label: 'Em campo / Setor',
                                      value: AppFormatters.integer(
                                        m.inExecution + m.awaitingSector,
                                      ),
                                      badgeText:
                                          '${AppFormatters.integer(workOrders.length)} OS',
                                      hint:
                                          'Ordens de serviço em atendimento',
                                      icon: LucideIcons.wrench,
                                      accent: tokens.info,
                                    ),
                                    _KpiCard(
                                      label: 'Resolvidas e validadas',
                                      value: AppFormatters.integer(m.resolved),
                                      badgeText: '$resolvedShare% taxa',
                                      hint:
                                          'Média ${AppFormatters.decimal(m.avgResolutionHours)}h • Nota ${AppFormatters.decimal(m.satisfactionAverage)}/5',
                                      icon: LucideIcons.circleCheck,
                                      accent: tokens.success,
                                    ),
                                    _KpiCard(
                                      label: 'SLA vencido / Reabertas',
                                      value: AppFormatters.integer(m.overdueSla),
                                      badgeText: m.overdueSla > 0
                                          ? 'Atenção'
                                          : 'Em dia',
                                      hint:
                                          '${AppFormatters.integer(m.reopened)} reaberta(s) • ${AppFormatters.integer(m.duplicateRatePercent.round())}% duplicidade',
                                      icon: LucideIcons.triangleAlert,
                                      accent: m.overdueSla > 0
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
                              _OperationalPipelineCard(
                                metrics: m,
                                awaitingValidationWo: awaitingValidationWo,
                                onOpenTriage: () => context.go('/triage'),
                                onOpenWorkOrders: () =>
                                    context.go('/work-orders'),
                              ),
                              const SizedBox(height: 16),
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final twoCols = constraints.maxWidth >= 860;
                                  final categoryCard = _BreakdownCard(
                                    title: 'Demandas por categoria',
                                    subtitle:
                                        'Distribuição ativa em ${muni?.displayCity ?? 'Itaperuna-RJ'}',
                                    data: m.byCategory,
                                    total: m.total == 0 ? 1 : m.total,
                                    accent: primary,
                                  );
                                  final neighborhoodCard = _BreakdownCard(
                                    title: 'Demandas por bairro',
                                    subtitle:
                                        'Concentração geográfica auditável',
                                    data: m.byNeighborhood,
                                    total: m.total == 0 ? 1 : m.total,
                                    accent: tokens.success,
                                  );
                                  if (!twoCols) {
                                    return Column(
                                      children: [
                                        categoryCard,
                                        const SizedBox(height: 12),
                                        neighborhoodCard,
                                      ],
                                    );
                                  }
                                  return Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(child: categoryCard),
                                      const SizedBox(width: 12),
                                      Expanded(child: neighborhoodCard),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 16),
                              AppCard(
                                backgroundColor: tokens.civicTint,
                                borderColor: tokens.civicBorder,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      LucideIcons.barChart3,
                                      size: 20,
                                      color: primary,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Metodologia transparente dos indicadores',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Tempo médio de triagem (${AppFormatters.decimal(m.avgTriageHours)}h) e de solução (${AppFormatters.decimal(m.avgResolutionHours)}h) consideram registros validados no ciclo atual sem excluir demandas reabertas ou encerradas sem execução.',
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
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Atenção prioritária na fila de triagem',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          TextButton.icon(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              context.go('/triage');
                            },
                            icon: const Icon(LucideIcons.arrowRight, size: 15),
                            label: const Text('Ver fila completa'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      occurrencesAsync.when(
                        loading: () => const AppSkeletonList(itemCount: 3),
                        error: (_, _) => AppErrorView(
                          message: 'Erro ao carregar ocorrências recentes.',
                          onRetry: () =>
                              ref.read(dataRevisionProvider.notifier).bump(),
                        ),
                        data: (list) {
                          final pending = list
                              .where((o) => !o.status.isTerminal)
                              .toList(growable: false);
                          if (pending.isEmpty) {
                            return const AppEmptyState(
                              title: 'Fila zerada no momento',
                              subtitle:
                                  'Todas as solicitações urbanas registradas foram concluídas.',
                              icon: LucideIcons.circleCheck,
                            );
                          }
                          return Column(
                            children: [
                              for (final occ in pending.take(5)) ...[
                                Builder(
                                  builder: (context) {
                                    final cat = categories.firstWhere(
                                      (c) => c.id == occ.categoryId,
                                      orElse: () => categories.first,
                                    );
                                    return AppPressable(
                                      semanticLabel:
                                          'Abrir triagem ${occ.protocol}: ${occ.title}',
                                      onTap: () =>
                                          context.push('/occurrences/${occ.id}'),
                                      child: AppCard(
                                        child: Row(
                                          children: [
                                            if (occ.attachments.isNotEmpty)
                                              SizedBox(
                                                width: 60,
                                                child: AppAttachmentPreview(
                                                  attachment:
                                                      occ.attachments.first,
                                                  aspectRatio: 1.0,
                                                  borderRadius: 12,
                                                ),
                                              )
                                            else
                                              Container(
                                                width: 60,
                                                height: 60,
                                                decoration: BoxDecoration(
                                                  color: cat.color
                                                      .withValues(alpha: 0.12),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Icon(
                                                  cat.iconData,
                                                  color: cat.color,
                                                  size: 24,
                                                ),
                                              ),
                                            const SizedBox(width: 14),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Wrap(
                                                    spacing: 8,
                                                    runSpacing: 6,
                                                    crossAxisAlignment:
                                                        WrapCrossAlignment
                                                            .center,
                                                    children: [
                                                      Text(
                                                        occ.protocol,
                                                        style: Theme.of(context)
                                                            .textTheme
                                                            .labelMedium
                                                            ?.tabular,
                                                      ),
                                                      PriorityBadge(
                                                        priority: occ.priority,
                                                      ),
                                                      OccurrenceStatusBadge(
                                                        status: occ.status,
                                                        compact: true,
                                                      ),
                                                      if (occ.isSlaOverdue)
                                                        Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                            horizontal: 8,
                                                            vertical: 3,
                                                          ),
                                                          decoration:
                                                              BoxDecoration(
                                                            color:
                                                                tokens.dangerBg,
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                              99,
                                                            ),
                                                          ),
                                                          child: Text(
                                                            'SLA vencido',
                                                            style:
                                                                Theme.of(context)
                                                                    .textTheme
                                                                    .labelSmall
                                                                    ?.copyWith(
                                                                      color: tokens
                                                                          .danger,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w700,
                                                                    ),
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Text(
                                                    occ.title,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .titleMedium,
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    '${occ.normalizedAddress} • ${AppFormatters.integer(occ.supportCount)} apoio(s)',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodySmall
                                                        ?.tabular,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Icon(
                                              LucideIcons.chevronRight,
                                              size: 20,
                                              color: tokens.textMuted,
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: 10),
                              ],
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

class _OperationalPipelineCard extends StatelessWidget {
  const _OperationalPipelineCard({
    required this.metrics,
    required this.awaitingValidationWo,
    required this.onOpenTriage,
    required this.onOpenWorkOrders,
  });

  final DashboardMetrics metrics;
  final int awaitingValidationWo;
  final VoidCallback onOpenTriage;
  final VoidCallback onOpenWorkOrders;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    final triageCount = metrics.newCount + metrics.inTriage;
    final fieldCount = metrics.inExecution + metrics.awaitingSector;
    final doneCount = metrics.resolved;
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
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fluxo operacional em tempo real',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Distribuição das demandas da entrada à validação final',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  AppFormatters.integer(count),
                  style: Theme.of(context).textTheme.titleLarge?.tabular,
                ),
                const SizedBox(width: 6),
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
                    color: isDark ? tokens.surfaceMuted : accent.withValues(alpha: 0.11),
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

class _BreakdownCard extends StatelessWidget {
  const _BreakdownCard({
    required this.title,
    required this.subtitle,
    required this.data,
    required this.total,
    required this.accent,
  });

  final String title;
  final String subtitle;
  final Map<String, int> data;
  final int total;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final entries = data.entries.toList(growable: false)
      ..sort((a, b) => b.value.compareTo(a.value));

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 2),
          Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 14),
          if (entries.isEmpty)
            const Text('Sem registros suficientes neste recorte.')
          else
            for (final entry in entries.take(6)) ...[
              Builder(
                builder: (context) {
                  final pct = ((entry.value / total) * 100).round();
                  return Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.key,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${AppFormatters.integer(entry.value)} · $pct%',
                        style: Theme.of(context).textTheme.labelMedium?.tabular,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: (entry.value / total).clamp(0.06, 1.0),
                  minHeight: 8,
                  backgroundColor: tokens.surfaceMuted,
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}
