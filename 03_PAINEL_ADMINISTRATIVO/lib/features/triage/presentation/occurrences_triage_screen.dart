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
  bool _kanbanMode = false;
  bool _selectionMode = false;
  final Set<String> _selectedIds = <String>{};

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openBulkTriageDialog(
    List<Department> departments,
  ) async {
    var status = OccurrenceStatus.forwarded;
    var priority = OccurrencePriority.high;
    var deptId = departments.isNotEmpty ? departments.first.id : null;
    final reasonCtrl = TextEditingController(
      text: 'Encaminhamento em lote para atendimento setorial.',
    );
    String? errorText;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dCtx, setDialogState) => AlertDialog(
          scrollable: true,
          title: Text('Triagem em lote (${_selectedIds.length} itens)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<OccurrenceStatus>(
                initialValue: status,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Novo status'),
                items: [
                  for (final s in const [
                    OccurrenceStatus.inTriage,
                    OccurrenceStatus.forwarded,
                    OccurrenceStatus.scheduled,
                    OccurrenceStatus.inExecution,
                    OccurrenceStatus.resolved,
                  ])
                    DropdownMenuItem(value: s, child: Text(s.label)),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => status = v);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<OccurrencePriority>(
                initialValue: priority,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Prioridade'),
                items: [
                  for (final p in OccurrencePriority.values)
                    DropdownMenuItem(value: p, child: Text(p.label)),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => priority = v);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                initialValue: deptId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Secretaria'),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Manter secretaria atual'),
                  ),
                  for (final d in departments)
                    DropdownMenuItem<String?>(
                      value: d.id,
                      child: Text('${d.acronym} • ${d.name}'),
                    ),
                ],
                onChanged: (v) => setDialogState(() => deptId = v),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reasonCtrl,
                maxLines: 2,
                onChanged: (_) {
                  if (errorText != null) setDialogState(() => errorText = null);
                },
                decoration: InputDecoration(
                  labelText: 'Justificativa operacional (obrigatória)',
                  errorText: errorText,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dCtx).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (reasonCtrl.text.trim().length < 5) {
                  setDialogState(
                    () => errorText = 'Informe uma justificativa (mín. 5 caracteres).',
                  );
                  return;
                }
                Navigator.of(dCtx).pop(true);
              },
              child: const Text('Aplicar em lote'),
            ),
          ],
        ),
      ),
    );
    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();
    if (confirmed != true || !mounted) return;

    final res = await ref.read(zelaRepositoryProvider).bulkTriageOccurrences(
          occurrenceIds: _selectedIds.toList(growable: false),
          newStatus: status,
          priority: priority,
          departmentId: deptId,
          reason: reason,
        );
    if (!mounted) return;
    if (res is AppSuccess<int>) {
      setState(() {
        _selectedIds.clear();
        _selectionMode = false;
      });
      ref.read(dataRevisionProvider.notifier).bump();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${res.value} ocorrência(s) atualizada(s) em lote para ${status.label}.',
          ),
        ),
      );
    } else if (res is AppError<int>) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.failure.message)),
      );
    }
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
                        FilterChip(
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          avatar: Icon(
                            _kanbanMode ? LucideIcons.list : LucideIcons.layoutGrid,
                            size: 15,
                          ),
                          label: Text(_kanbanMode ? 'Modo Lista' : 'Modo Kanban'),
                          selected: _kanbanMode,
                          onSelected: (v) {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _kanbanMode = v;
                              if (v) {
                                _selectionMode = false;
                                _selectedIds.clear();
                              }
                            });
                          },
                        ),
                        if (!_kanbanMode)
                          FilterChip(
                            materialTapTargetSize: MaterialTapTargetSize.padded,
                            avatar: const Icon(LucideIcons.checkSquare, size: 15),
                            label: Text(
                              _selectionMode ? 'Sair da seleção' : 'Ação em lote',
                            ),
                            selected: _selectionMode,
                            onSelected: (v) {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _selectionMode = v;
                                if (!v) _selectedIds.clear();
                              });
                            },
                          ),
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
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Semantics(
                        container: true,
                        liveRegion: true,
                        child: Text(
                          '${AppFormatters.integer(filtered.length)} ocorrência(s) encontrada(s)',
                          style: Theme.of(context).textTheme.titleSmall?.tabular,
                        ),
                      ),
                      if (_selectionMode && _selectedIds.isNotEmpty)
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            FilledButton.icon(
                              onPressed: () =>
                                  _openBulkTriageDialog(departments),
                              icon: const Icon(LucideIcons.send, size: 15),
                              label: Text(
                                'Triagem em lote (${_selectedIds.length})',
                              ),
                            ),
                            OutlinedButton(
                              onPressed: () =>
                                  setState(() => _selectedIds.clear()),
                              child: const Text('Desmarcar'),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_kanbanMode)
                    _TriageKanbanBoard(
                      occurrences: filtered,
                      categories: categories,
                      neighborhoods: neighborhoods,
                      onOpen: (occ) => context.push('/occurrences/${occ.id}'),
                    )
                  else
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
                        final isSelected = _selectedIds.contains(occ.id);

                        return AppPressable(
                          key: ValueKey(occ.id),
                          selected: _selectionMode ? isSelected : null,
                          semanticLabel: _selectionMode
                              ? '${isSelected ? 'Selecionada' : 'Não selecionada'}: ${occ.protocol} ${occ.title}'
                              : 'Inspecionar ${occ.protocol}: ${occ.title}. Status: ${occ.status.label}. Prioridade: ${occ.priority.label}. Categoria: ${cat.name}. Bairro ${nb.name}. Setor: ${dept?.acronym ?? 'Triagem inicial'}. Apoios: ${occ.supportCount}.${occ.isSlaOverdue ? ' SLA vencido.' : ''}',
                          onTap: () {
                            HapticFeedback.lightImpact();
                            if (_selectionMode) {
                              setState(() {
                                if (isSelected) {
                                  _selectedIds.remove(occ.id);
                                } else {
                                  _selectedIds.add(occ.id);
                                }
                              });
                            } else {
                              context.push('/occurrences/${occ.id}');
                            }
                          },
                          child: AppCard(
                            borderColor: isSelected
                                ? Theme.of(context).colorScheme.primary
                                : null,
                            backgroundColor:
                                isSelected ? tokens.civicTint : null,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (_selectionMode) ...[
                                  Checkbox(
                                    value: isSelected,
                                    onChanged: (_) {
                                      setState(() {
                                        if (isSelected) {
                                          _selectedIds.remove(occ.id);
                                        } else {
                                          _selectedIds.add(occ.id);
                                        }
                                      });
                                    },
                                  ),
                                  const SizedBox(width: 4),
                                ],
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

    return AppPressable(
      minSize: 48,
      borderRadius: 13,
      haptic: false,
      selected: selected,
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
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: selected
                      ? (isDark ? tokens.textPrimary : primary)
                      : tokens.textPrimary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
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
    );
  }
}

class _TriageKanbanBoard extends StatelessWidget {
  const _TriageKanbanBoard({
    required this.occurrences,
    required this.categories,
    required this.neighborhoods,
    required this.onOpen,
  });

  final List<Occurrence> occurrences;
  final List<OccurrenceCategory> categories;
  final List<Neighborhood> neighborhoods;
  final ValueChanged<Occurrence> onOpen;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;

    final columns = [
      (
        title: 'Entrada & Triagem',
        color: primary,
        items: occurrences
            .where(
              (o) =>
                  o.status == OccurrenceStatus.received ||
                  o.status == OccurrenceStatus.inTriage ||
                  o.status == OccurrenceStatus.awaitingInfo,
            )
            .toList(),
      ),
      (
        title: 'Encaminhadas / Agend.',
        color: tokens.info,
        items: occurrences
            .where(
              (o) =>
                  o.status == OccurrenceStatus.forwarded ||
                  o.status == OccurrenceStatus.inAnalysis ||
                  o.status == OccurrenceStatus.scheduled,
            )
            .toList(),
      ),
      (
        title: 'Em Campo / Suspensas',
        color: tokens.warning,
        items: occurrences
            .where(
              (o) =>
                  o.status == OccurrenceStatus.inExecution ||
                  o.status == OccurrenceStatus.suspended ||
                  o.status == OccurrenceStatus.reopened,
            )
            .toList(),
      ),
      (
        title: 'Finalizadas',
        color: tokens.success,
        items: occurrences.where((o) => o.status.isTerminal).toList(),
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var c = 0; c < columns.length; c++) ...[
            if (c > 0) const SizedBox(width: 12),
            SizedBox(
              width: 310,
              child: AppCard(
                backgroundColor: tokens.surfaceMuted,
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: columns[c].color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              columns[c].title,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.surfaceElevated,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '${columns[c].items.length}',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.tabular,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (columns[c].items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'Nenhum item nesta etapa',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      )
                    else
                      for (final occ in columns[c].items) ...[
                        Builder(
                          builder: (context) {
                            final nb = neighborhoods.firstWhere(
                              (n) => n.id == occ.neighborhoodId,
                              orElse: () => neighborhoods.first,
                            );
                            final cat = categories.firstWhere(
                              (ct) => ct.id == occ.categoryId,
                              orElse: () => categories.first,
                            );
                            return AppPressable(
                              borderRadius: 14,
                              semanticLabel:
                                  '${occ.protocol}: ${occ.title}, ${occ.priority.label}, ${nb.name}',
                              onTap: () => onOpen(occ),
                              child: AppCard(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      children: [
                                        Text(
                                          occ.protocol,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall
                                              ?.tabular,
                                        ),
                                        PriorityBadge(priority: occ.priority),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      occ.title,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${cat.name} • ${nb.name}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                      ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
