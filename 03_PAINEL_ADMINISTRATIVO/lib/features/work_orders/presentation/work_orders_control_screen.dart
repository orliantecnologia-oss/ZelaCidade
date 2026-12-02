import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

import '../../../core/widgets/admin_page_header.dart';

enum _WoFilter { all, inProgress, awaitingValidation, impeded, completed }

/// Gestão e Validação de Ordens de Serviço.
class WorkOrdersControlScreen extends ConsumerStatefulWidget {
  const WorkOrdersControlScreen({super.key});

  @override
  ConsumerState<WorkOrdersControlScreen> createState() =>
      _WorkOrdersControlScreenState();
}

class _WorkOrdersControlScreenState
    extends ConsumerState<WorkOrdersControlScreen> {
  final _searchCtrl = TextEditingController();
  _WoFilter _filter = _WoFilter.all;
  bool _kanbanMode = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openReturnDialog(WorkOrder wo) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final ctrl = TextEditingController(
      text: 'Foto complementar pós-serviço necessária.',
    );
    String? errorText;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dCtx, setDialogState) => AlertDialog(
          scrollable: true,
          title: Text('Devolver ${wo.osNumber} para revisão?'),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            maxLines: 3,
            onChanged: (_) {
              if (errorText != null) setDialogState(() => errorText = null);
            },
            decoration: InputDecoration(
              labelText: 'Motivo ou instrução à equipe',
              errorText: errorText,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dCtx).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (ctrl.text.trim().length < 5) {
                  setDialogState(
                    () => errorText =
                        'Informe o motivo da devolução (mín. 5 caracteres).',
                  );
                  return;
                }
                Navigator.of(dCtx).pop(true);
              },
              child: const Text('Devolver OS'),
            ),
          ],
        ),
      ),
    );
    final reason = ctrl.text.trim();
    ctrl.dispose();
    if (ok == true && mounted) {
      await ref.read(zelaRepositoryProvider).updateWorkOrderStatus(
            workOrderId: wo.id,
            newStatus: WorkOrderStatus.inExecution,
            notes: reason,
          );
      if (!mounted) return;
      await HapticFeedback.mediumImpact();
      ref.read(dataRevisionProvider.notifier).bump();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('OS ${wo.osNumber} devolvida para a equipe revisar.'),
        ),
      );
    }
  }

  Future<void> _openCreateDialog(BuildContext context, WidgetRef ref) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final occurrences =
        ref.read(allOccurrencesProvider).asData?.value ?? const <Occurrence>[];
    final departments =
        ref.read(departmentsProvider).asData?.value ?? ItaperunaSeed.departments;
    final teams = ref.read(teamsProvider).asData?.value ?? ItaperunaSeed.teams;
    final openOccurrences =
        occurrences.where((o) => !o.status.isTerminal).toList(growable: false);
    if (openOccurrences.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não há ocorrências abertas disponíveis.')),
      );
      return;
    }

    var occId = openOccurrences.first.id;
    var deptId = openOccurrences.first.departmentId ?? departments.first.id;
    var teamId = teams.first.id;
    var priority = openOccurrences.first.priority;
    final instructionsCtrl = TextEditingController(
      text: 'Executar vistoria técnica e enviar fotos antes/depois.',
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dCtx, setDialogState) => AlertDialog(
          title: const Text('Nova Ordem de Serviço'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: occId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Ocorrência'),
                  items: openOccurrences
                      .map(
                        (o) => DropdownMenuItem(
                          value: o.id,
                          child: Text(
                            '${o.protocol} • ${o.title}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (v) {
                    if (v == null) return;
                    final chosen = openOccurrences.firstWhere((o) => o.id == v);
                    setDialogState(() {
                      occId = v;
                      priority = chosen.priority;
                      if (chosen.departmentId != null) {
                        deptId = chosen.departmentId!;
                      }
                    });
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: deptId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Setor'),
                  items: departments
                      .map(
                        (d) => DropdownMenuItem(
                          value: d.id,
                          child: Text(
                            '${d.acronym} • ${d.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => deptId = v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: teamId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Equipe de campo'),
                  items: teams
                      .map(
                        (t) => DropdownMenuItem(
                          value: t.id,
                          child: Text(
                            t.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => teamId = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: instructionsCtrl,
                  maxLines: 3,
                  decoration:
                      const InputDecoration(labelText: 'Instruções de campo'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dCtx).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dCtx).pop(true),
              child: const Text('Emitir OS'),
            ),
          ],
        ),
      ),
    );

    final instructions = instructionsCtrl.text.trim();
    instructionsCtrl.dispose();
    if (ok == true) {
      final occ = openOccurrences.firstWhere((o) => o.id == occId);
      final res = await ref.read(zelaRepositoryProvider).createWorkOrder(
            occurrenceId: occ.id,
            departmentId: deptId,
            teamId: teamId,
            title: occ.title,
            instructions: instructions,
            priority: priority,
          );
      if (context.mounted && res is AppSuccess<WorkOrder>) {
        await HapticFeedback.mediumImpact();
        ref.read(dataRevisionProvider.notifier).bump();
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('OS ${res.value.osNumber} emitida com sucesso.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final ordersAsync = ref.watch(workOrdersProvider);
    final teams = ref.watch(teamsProvider).asData?.value ?? ItaperunaSeed.teams;

    return Title(
      title: 'Ordens de Serviço • ZelaCidade Admin',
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
                      title: 'Gestão de Ordens de Serviço (OS)',
                      subtitle:
                          'Acompanhe deslocamento, impedimentos, materiais e valide evidências antes da conclusão ao cidadão.',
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
                            setState(() => _kanbanMode = v);
                          },
                        ),
                        FilledButton.icon(
                          onPressed: () => _openCreateDialog(context, ref),
                          icon: const Icon(LucideIcons.plus, size: 17),
                          label: const Text('Emitir nova OS'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Buscar por OS, protocolo, título ou bairro',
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
                  Builder(
                    builder: (context) {
                      final allWos =
                          ordersAsync.asData?.value ?? const <WorkOrder>[];
                      return AppStatusFilterBar<_WoFilter>(
                        padding: EdgeInsets.zero,
                        selectedValue: _filter,
                        itemUnitLabel: 'ordem(ns) de serviço',
                        onSelected: (val) => setState(() => _filter = val),
                        segments: [
                          AppFilterSegment(
                            value: _WoFilter.all,
                            label: 'Todas',
                            count: allWos.length,
                            dotColor: Theme.of(context).colorScheme.primary,
                          ),
                          AppFilterSegment(
                            value: _WoFilter.inProgress,
                            label: 'Em execução',
                            count: allWos
                                .where(
                                  (w) =>
                                      !w.status.isDone &&
                                      w.status != WorkOrderStatus.impeded,
                                )
                                .length,
                            dotColor: tokens.info,
                          ),
                          AppFilterSegment(
                            value: _WoFilter.awaitingValidation,
                            label: 'Aguardando validação',
                            count: allWos
                                .where(
                                  (w) =>
                                      w.status ==
                                          WorkOrderStatus.awaitingValidation ||
                                      w.status ==
                                          WorkOrderStatus.completedByTeam,
                                )
                                .length,
                            dotColor: tokens.warning,
                          ),
                          AppFilterSegment(
                            value: _WoFilter.impeded,
                            label: 'Impedidas',
                            count: allWos
                                .where(
                                  (w) => w.status == WorkOrderStatus.impeded,
                                )
                                .length,
                            dotColor: tokens.danger,
                          ),
                          AppFilterSegment(
                            value: _WoFilter.completed,
                            label: 'Concluídas',
                            count: allWos
                                .where(
                                  (w) =>
                                      w.status == WorkOrderStatus.validated ||
                                      w.status == WorkOrderStatus.cancelled,
                                )
                                .length,
                            dotColor: tokens.success,
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ordersAsync.when(
              loading: () => const AppSkeletonList(itemCount: 3),
              error: (_, _) => AppErrorView(
                message: 'Não foi possível carregar as ordens de serviço.',
                onRetry: () => ref.read(dataRevisionProvider.notifier).bump(),
              ),
              data: (orders) {
                final query = _searchCtrl.text.trim().toLowerCase();
                final filtered = orders.where((wo) {
                  final matchesStatus = switch (_filter) {
                    _WoFilter.all => true,
                    _WoFilter.awaitingValidation =>
                      wo.status == WorkOrderStatus.awaitingValidation ||
                          wo.status == WorkOrderStatus.completedByTeam,
                    _WoFilter.impeded => wo.status == WorkOrderStatus.impeded,
                    _WoFilter.completed => wo.status == WorkOrderStatus.validated ||
                        wo.status == WorkOrderStatus.cancelled,
                    _WoFilter.inProgress => !wo.status.isDone &&
                        wo.status != WorkOrderStatus.impeded,
                  };
                  if (!matchesStatus) return false;
                  if (query.isEmpty) return true;
                  return wo.osNumber.toLowerCase().contains(query) ||
                      wo.occurrenceProtocol.toLowerCase().contains(query) ||
                      wo.title.toLowerCase().contains(query) ||
                      wo.neighborhoodName.toLowerCase().contains(query) ||
                      wo.normalizedAddress.toLowerCase().contains(query);
                }).toList(growable: false);

                if (filtered.isEmpty) {
                  final hasFilter =
                      query.isNotEmpty || _filter != _WoFilter.all;
                  return AppEmptyState(
                    title: hasFilter
                        ? 'Nenhuma ordem de serviço com este filtro'
                        : 'Nenhuma ordem de serviço emitida',
                    subtitle: hasFilter
                        ? 'Ajuste a busca ou limpe o filtro de status.'
                        : 'Emita uma ordem de serviço a partir da triagem para despachar uma equipe.',
                    actionLabel: hasFilter ? 'Limpar filtros' : 'Emitir OS agora',
                    onAction: hasFilter
                        ? () {
                            _searchCtrl.clear();
                            setState(() => _filter = _WoFilter.all);
                          }
                        : () => _openCreateDialog(context, ref),
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      container: true,
                      liveRegion: true,
                      child: Text(
                        '${AppFormatters.integer(filtered.length)} ordem(ns) de serviço',
                        style: Theme.of(context).textTheme.titleSmall?.tabular,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_kanbanMode)
                      _WoKanbanBoard(
                        orders: filtered,
                        teams: teams,
                        onOpenOccurrence: (wo) =>
                            context.push('/occurrences/${wo.occurrenceId}'),
                        onValidate: (wo) async {
                          await ref
                              .read(zelaRepositoryProvider)
                              .updateWorkOrderStatus(
                                workOrderId: wo.id,
                                newStatus: WorkOrderStatus.validated,
                                notes: 'Evidências aprovadas pela gestão.',
                              );
                          if (!context.mounted) return;
                          await HapticFeedback.mediumImpact();
                          ref.read(dataRevisionProvider.notifier).bump();
                        },
                      )
                    else
                      for (final wo in filtered) ...[
                      Builder(
                        builder: (context) {
                          final team = teams.cast<OperationalTeam?>().firstWhere(
                                (t) => t?.id == wo.teamId,
                                orElse: () => null,
                              );
                          final awaitingValidation =
                              wo.status == WorkOrderStatus.awaitingValidation ||
                                  wo.status == WorkOrderStatus.completedByTeam;

                          return AppCard(
                            key: ValueKey(wo.id),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      '${wo.osNumber} • ${wo.occurrenceProtocol}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.tabular,
                                    ),
                                    WorkOrderStatusBadge(status: wo.status),
                                    PriorityBadge(priority: wo.priority),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  wo.title,
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Equipe: ${team?.name ?? wo.teamId} • Local: ${wo.normalizedAddress} (${wo.neighborhoodName})',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                if ((wo.materialsUsed ?? '').isNotEmpty ||
                                    (wo.completionNotes ?? '').isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Materiais: ${wo.materialsUsed.orPlaceholder()} • Notas: ${wo.completionNotes.orPlaceholder()}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                                if ((wo.impedimentReason ?? '').isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: tokens.dangerBg,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      'Impedimento: ${wo.impedimentReason}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(color: tokens.danger),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 8,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: () {
                                        HapticFeedback.lightImpact();
                                        context.push(
                                          '/occurrences/${wo.occurrenceId}',
                                        );
                                      },
                                      icon: const Icon(
                                        LucideIcons.externalLink,
                                        size: 16,
                                      ),
                                      label: const Text('Ver ocorrência'),
                                    ),
                                    if (awaitingValidation) ...[
                                      FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: tokens.success,
                                          foregroundColor: Theme.of(context)
                                              .colorScheme
                                              .onSecondary,
                                        ),
                                        onPressed: () async {
                                          await ref
                                              .read(zelaRepositoryProvider)
                                              .updateWorkOrderStatus(
                                                workOrderId: wo.id,
                                                newStatus:
                                                    WorkOrderStatus.validated,
                                                notes:
                                                    'Evidências aprovadas pela gestão.',
                                              );
                                          if (!context.mounted) return;
                                          await HapticFeedback.mediumImpact();
                                          ref
                                              .read(
                                                dataRevisionProvider.notifier,
                                              )
                                              .bump();
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'OS ${wo.osNumber} validada e ocorrência marcada como Resolvida.',
                                              ),
                                            ),
                                          );
                                        },
                                        icon: const Icon(
                                          LucideIcons.circleCheck,
                                          size: 16,
                                        ),
                                        label: const Text(
                                          'Validar e concluir ao cidadão',
                                        ),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: () => _openReturnDialog(wo),
                                        icon: const Icon(
                                          LucideIcons.refreshCw,
                                          size: 16,
                                        ),
                                        label:
                                            const Text('Devolver para revisão'),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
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

class _WoKanbanBoard extends StatelessWidget {
  const _WoKanbanBoard({
    required this.orders,
    required this.teams,
    required this.onOpenOccurrence,
    required this.onValidate,
  });

  final List<WorkOrder> orders;
  final List<OperationalTeam> teams;
  final ValueChanged<WorkOrder> onOpenOccurrence;
  final Future<void> Function(WorkOrder) onValidate;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    final columns = [
      (
        title: 'Atribuídas / Agendadas',
        color: primary,
        items: orders
            .where(
              (w) =>
                  w.status == WorkOrderStatus.open ||
                  w.status == WorkOrderStatus.awaitingAssignment ||
                  w.status == WorkOrderStatus.assigned ||
                  w.status == WorkOrderStatus.scheduled,
            )
            .toList(),
      ),
      (
        title: 'Em Campo / Pausadas',
        color: tokens.info,
        items: orders
            .where(
              (w) =>
                  w.status == WorkOrderStatus.inTransit ||
                  w.status == WorkOrderStatus.inExecution ||
                  w.status == WorkOrderStatus.paused,
            )
            .toList(),
      ),
      (
        title: 'Aguardando Validação',
        color: tokens.warning,
        items: orders
            .where(
              (w) =>
                  w.status == WorkOrderStatus.completedByTeam ||
                  w.status == WorkOrderStatus.awaitingValidation,
            )
            .toList(),
      ),
      (
        title: 'Concluídas / Impedidas',
        color: tokens.success,
        items: orders
            .where(
              (w) =>
                  w.status == WorkOrderStatus.validated ||
                  w.status == WorkOrderStatus.impeded ||
                  w.status == WorkOrderStatus.cancelled,
            )
            .toList(),
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < columns.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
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
                            color: columns[i].color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              columns[i].title,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                        ),
                        Text(
                          '${columns[i].items.length}',
                          style:
                              Theme.of(context).textTheme.labelSmall?.tabular,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (columns[i].items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'Nenhuma OS nesta coluna',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      )
                    else
                      for (final wo in columns[i].items) ...[
                        Builder(
                          builder: (context) {
                            final team = teams.cast<OperationalTeam?>().firstWhere(
                                  (t) => t?.id == wo.teamId,
                                  orElse: () => null,
                                );
                            final canValidate =
                                wo.status == WorkOrderStatus.awaitingValidation ||
                                    wo.status == WorkOrderStatus.completedByTeam;
                            return AppCard(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      Text(
                                        wo.osNumber,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.tabular,
                                      ),
                                      PriorityBadge(priority: wo.priority),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    wo.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${team?.name ?? wo.teamId} • ${wo.neighborhoodName}',
                                    style:
                                        Theme.of(context).textTheme.labelSmall,
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      OutlinedButton(
                                        onPressed: () => onOpenOccurrence(wo),
                                        child: const Text('Ocorrência'),
                                      ),
                                      if (canValidate)
                                        FilledButton(
                                          style: FilledButton.styleFrom(
                                            backgroundColor: tokens.success,
                                            foregroundColor: Theme.of(context)
                                                .colorScheme
                                                .onSecondary,
                                          ),
                                          onPressed: () => onValidate(wo),
                                          child: const Text('Validar'),
                                        ),
                                    ],
                                  ),
                                ],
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
