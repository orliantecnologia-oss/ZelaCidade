import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

import '../../../core/widgets/admin_page_header.dart';

/// Central de Triagem e Listagem de Ocorrências.
class OccurrencesTriageScreen extends ConsumerStatefulWidget {
  const OccurrencesTriageScreen({super.key});

  @override
  ConsumerState<OccurrencesTriageScreen> createState() =>
      _OccurrencesTriageScreenState();
}

class _OccurrencesTriageScreenState
    extends ConsumerState<OccurrencesTriageScreen> {
  final _searchCtrl = TextEditingController();
  OccurrenceStatus? _statusFilter;
  OccurrencePriority? _priorityFilter;
  String? _categoryFilter;
  String? _neighborhoodFilter;
  bool _onlyOverdue = false;
  bool _onlyAiPending = false;
  bool _onlyAwaitingTriage = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final occurrencesAsync = ref.watch(allOccurrencesProvider);
    final categories =
        ref.watch(categoriesProvider).asData?.value ?? ItaperunaSeed.categories;
    final neighborhoods = ref.watch(neighborhoodsProvider).asData?.value ??
        ItaperunaSeed.neighborhoods;
    final departments = ref.watch(departmentsProvider).asData?.value ??
        ItaperunaSeed.departments;

    return Title(
      title: 'Triagem de Ocorrências • ZelaCidade Admin',
      color: Theme.of(context).colorScheme.primary,
      child: Scrollbar(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1380),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AdminPageHeader(
                      title: 'Central de Triagem e Ocorrências',
                      subtitle:
                          'Classifique, avalie duplicidades, revise sugestões e encaminhe aos setores responsáveis.',
                      actions: [
                        OutlinedButton.icon(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _searchCtrl.clear();
                              _statusFilter = null;
                              _priorityFilter = null;
                              _categoryFilter = null;
                              _neighborhoodFilter = null;
                              _onlyOverdue = false;
                              _onlyAiPending = false;
                              _onlyAwaitingTriage = false;
                            });
                          },
                          icon: const Icon(LucideIcons.refreshCw, size: 16),
                          label: const Text('Limpar filtros'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Builder(
                      builder: (context) {
                        final allList = occurrencesAsync.asData?.value ??
                            const <Occurrence>[];
                        final newCount = allList
                            .where(
                              (o) =>
                                  o.status == OccurrenceStatus.received ||
                                  o.status == OccurrenceStatus.inTriage,
                            )
                            .length;
                        final aiCount = allList
                            .where(
                              (o) => o.aiSuggestion?.humanDecision == 'pending',
                            )
                            .length;
                        final overdueCount =
                            allList.where((o) => o.isSlaOverdue).length;
                        final allActive = !_onlyAwaitingTriage &&
                            !_onlyAiPending &&
                            !_onlyOverdue &&
                            _statusFilter == null;

                        return DecoratedBox(
                          decoration: BoxDecoration(
                            color: tokens.surfaceMuted,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: tokens.borderSubtle),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _TriageQueuePill(
                                  label: 'Todas',
                                  count: allList.length,
                                  dotColor: Theme.of(context).colorScheme.primary,
                                  selected: allActive,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() {
                                      _onlyAwaitingTriage = false;
                                      _onlyAiPending = false;
                                      _onlyOverdue = false;
                                      _statusFilter = null;
                                    });
                                  },
                                ),
                                _TriageQueuePill(
                                  label: 'Para triagem',
                                  count: newCount,
                                  dotColor: tokens.info,
                                  selected: _onlyAwaitingTriage,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() {
                                      _onlyAwaitingTriage =
                                          !_onlyAwaitingTriage;
                                      if (_onlyAwaitingTriage) {
                                        _onlyAiPending = false;
                                        _statusFilter = null;
                                      }
                                    });
                                  },
                                ),
                                _TriageQueuePill(
                                  label: 'IA pendente',
                                  count: aiCount,
                                  dotColor: tokens.warning,
                                  selected: _onlyAiPending,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() {
                                      _onlyAiPending = !_onlyAiPending;
                                      if (_onlyAiPending) {
                                        _onlyAwaitingTriage = false;
                                        _statusFilter = null;
                                      }
                                    });
                                  },
                                ),
                                _TriageQueuePill(
                                  label: 'SLA vencido',
                                  count: overdueCount,
                                  dotColor: tokens.danger,
                                  selected: _onlyOverdue,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _onlyOverdue = !_onlyOverdue);
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Buscar por protocolo, título ou endereço',
                    prefixIcon: const Icon(LucideIcons.search),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            tooltip: 'Limpar busca',
                            icon: const Icon(LucideIcons.x, size: 16),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {});
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = constraints.maxWidth >= 900 ? 4 : 2;
                    final filters = [
                      DropdownButtonFormField<OccurrenceStatus?>(
                        initialValue: _statusFilter,
                        isExpanded: true,
                        isDense: true,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: [
                          const DropdownMenuItem<OccurrenceStatus?>(
                            value: null,
                            child: Text('Todos os status'),
                          ),
                          for (final s in OccurrenceStatus.values)
                            DropdownMenuItem<OccurrenceStatus?>(
                              value: s,
                              child: Text(
                                s.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) => setState(() => _statusFilter = v),
                      ),
                      DropdownButtonFormField<OccurrencePriority?>(
                        initialValue: _priorityFilter,
                        isExpanded: true,
                        isDense: true,
                        decoration:
                            const InputDecoration(labelText: 'Prioridade'),
                        items: [
                          const DropdownMenuItem<OccurrencePriority?>(
                            value: null,
                            child: Text('Todas as prioridades'),
                          ),
                          for (final p in OccurrencePriority.values)
                            DropdownMenuItem<OccurrencePriority?>(
                              value: p,
                              child: Text(
                                p.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) => setState(() => _priorityFilter = v),
                      ),
                      DropdownButtonFormField<String?>(
                        initialValue: _categoryFilter,
                        isExpanded: true,
                        isDense: true,
                        decoration:
                            const InputDecoration(labelText: 'Categoria'),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Todas as categorias'),
                          ),
                          for (final c in categories)
                            DropdownMenuItem<String?>(
                              value: c.id,
                              child: Text(
                                c.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) => setState(() => _categoryFilter = v),
                      ),
                      DropdownButtonFormField<String?>(
                        initialValue: _neighborhoodFilter,
                        isExpanded: true,
                        isDense: true,
                        decoration: const InputDecoration(labelText: 'Bairro'),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Todos os bairros'),
                          ),
                          for (final n in neighborhoods)
                            DropdownMenuItem<String?>(
                              value: n.id,
                              child: Text(
                                n.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) =>
                            setState(() => _neighborhoodFilter = v),
                      ),
                    ];
                    if (cols == 4) {
                      return Row(
                        children: [
                          for (var i = 0; i < filters.length; i++) ...[
                            Expanded(child: filters[i]),
                            if (i < filters.length - 1) const SizedBox(width: 10),
                          ],
                        ],
                      );
                    }
                    return Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: filters[0]),
                            const SizedBox(width: 10),
                            Expanded(child: filters[1]),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(child: filters[2]),
                            const SizedBox(width: 10),
                            Expanded(child: filters[3]),
                          ],
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 10),
                CheckboxListTile(
                  value: _onlyOverdue,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('Mostrar somente ocorrências com SLA vencido'),
                  onChanged: (v) => setState(() => _onlyOverdue = v ?? false),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          occurrencesAsync.when(
            loading: () => const AppSkeletonList(itemCount: 4),
            error: (_, _) => AppErrorView(
              message: 'Não foi possível carregar as ocorrências.',
              onRetry: () => ref.read(dataRevisionProvider.notifier).bump(),
            ),
            data: (all) {
              final query = _searchCtrl.text.trim().toLowerCase();
              final filtered = all.where((o) {
                if (_statusFilter != null && o.status != _statusFilter) {
                  return false;
                }
                if (_priorityFilter != null && o.priority != _priorityFilter) {
                  return false;
                }
                if (_categoryFilter != null && o.categoryId != _categoryFilter) {
                  return false;
                }
                if (_neighborhoodFilter != null &&
                    o.neighborhoodId != _neighborhoodFilter) {
                  return false;
                }
                if (_onlyOverdue && !o.isSlaOverdue) return false;
                if (_onlyAwaitingTriage &&
                    o.status != OccurrenceStatus.received &&
                    o.status != OccurrenceStatus.inTriage) {
                  return false;
                }
                if (_onlyAiPending &&
                    o.aiSuggestion?.humanDecision != 'pending') {
                  return false;
                }
                if (query.isNotEmpty) {
                  final match = o.protocol.toLowerCase().contains(query) ||
                      o.title.toLowerCase().contains(query) ||
                      o.normalizedAddress.toLowerCase().contains(query) ||
                      o.citizenName.toLowerCase().contains(query);
                  if (!match) return false;
                }
                return true;
              }).toList(growable: false);

              if (filtered.isEmpty) {
                return AppEmptyState(
                  title: 'Nenhuma ocorrência corresponde aos filtros',
                  subtitle:
                      'Ajuste a busca ou limpe os filtros selecionados para visualizar a fila completa.',
                  actionLabel: 'Limpar filtros',
                  onAction: () {
                    setState(() {
                      _searchCtrl.clear();
                      _statusFilter = null;
                      _priorityFilter = null;
                      _categoryFilter = null;
                      _neighborhoodFilter = null;
                      _onlyOverdue = false;
                    });
                  },
                  icon: LucideIcons.inbox,
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${AppFormatters.integer(filtered.length)} ocorrência(s) encontrada(s)',
                    style: Theme.of(context).textTheme.titleSmall?.tabular,
                  ),
                  const SizedBox(height: 10),
                  for (final occ in filtered) ...[
                    Builder(
                      builder: (context) {
                        final cat = categories.firstWhere(
                          (c) => c.id == occ.categoryId,
                          orElse: () => categories.first,
                        );
                        final nb = neighborhoods.firstWhere(
                          (n) => n.id == occ.neighborhoodId,
                          orElse: () => neighborhoods.first,
                        );
                        final dept = departments.cast<Department?>().firstWhere(
                              (d) => d?.id == occ.departmentId,
                              orElse: () => null,
                            );

                        final thumbSize =
                            MediaQuery.sizeOf(context).width < 520 ? 52.0 : 68.0;

                        return AppPressable(
                          key: ValueKey(occ.id),
                          semanticLabel:
                              'Inspecionar ${occ.protocol}: ${occ.title}. Status: ${occ.status.label}. Prioridade: ${occ.priority.label}. Categoria: ${cat.name}. Bairro ${nb.name}. Setor: ${dept?.acronym ?? 'Triagem inicial'}. Apoios: ${occ.supportCount}.${occ.isSlaOverdue ? ' SLA vencido.' : ''}',
                          onTap: () {
                            HapticFeedback.lightImpact();
                            context.push('/occurrences/${occ.id}');
                          },
                          child: AppCard(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (occ.attachments.isNotEmpty)
                                  SizedBox(
                                    width: thumbSize,
                                    child: AppAttachmentPreview(
                                      attachment: occ.attachments.first,
                                      aspectRatio: 1.0,
                                      borderRadius: 12,
                                    ),
                                  )
                                else
                                  Container(
                                    width: thumbSize,
                                    height: thumbSize,
                                    decoration: BoxDecoration(
                                      color: cat.color.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      cat.iconData,
                                      color: cat.color,
                                      size: 24,
                                    ),
                                  ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            occ.protocol,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.tabular,
                                          ),
                                          OccurrenceStatusBadge(
                                            status: occ.status,
                                            compact: true,
                                          ),
                                          PriorityBadge(priority: occ.priority),
                                          if (occ.aiSuggestion?.humanDecision ==
                                              'pending')
                                            Chip(
                                              avatar: Icon(
                                                LucideIcons.sparkles,
                                                size: 14,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .primary,
                                              ),
                                              label: const Text(
                                                'Sugestão IA pendente',
                                              ),
                                            ),
                                          if (occ.isSlaOverdue)
                                            Chip(
                                              backgroundColor: tokens.dangerBg,
                                              label: Text(
                                                'SLA vencido',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .labelSmall
                                                    ?.copyWith(
                                                      color: tokens.danger,
                                                    ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        occ.title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${cat.name} • ${nb.name} • ${occ.normalizedAddress}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 12,
                                        runSpacing: 4,
                                        alignment:
                                            WrapAlignment.spaceBetween,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            'Solicitante: ${occ.citizenName} • Setor: ${dept?.acronym ?? 'Triagem inicial'} • Apoios: ${occ.supportCount}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall
                                                ?.tabular,
                                          ),
                                          Text(
                                            AppFormatters.dateTime(
                                              occ.createdAt,
                                            ),
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall
                                                ?.tabular,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Padding(
                                  padding: const EdgeInsets.only(top: 20),
                                  child: Icon(
                                    LucideIcons.chevronRight,
                                    size: 18,
                                    color: tokens.textMuted,
                                  ),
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
    );
  }
}

class _TriageQueuePill extends StatelessWidget {
  const _TriageQueuePill({
    required this.label,
    required this.count,
    required this.dotColor,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final Color dotColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final onPrimary = theme.colorScheme.onPrimary;

    return Semantics(
      selected: selected,
      child: AppPressable(
        minSize: 48,
        borderRadius: 13,
        haptic: false,
        semanticLabel: '$label ($count)',
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? (isDark ? tokens.primarySoft : tokens.surfaceElevated)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected
                  ? primary.withValues(alpha: isDark ? 0.65 : 0.35)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: selected
                      ? (isDark ? tokens.textPrimary : primary)
                      : tokens.textPrimary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
              const SizedBox(width: 7),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: selected
                      ? primary
                      : (isDark ? tokens.surfaceElevated : tokens.borderSubtle),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  AppFormatters.integer(count),
                  style: theme.textTheme.labelSmall?.tabular.copyWith(
                    color: selected ? onPrimary : tokens.textPrimary,
                    fontWeight: FontWeight.w700,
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
