import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

import '../../../core/widgets/admin_page_header.dart';

/// P22: Mapa Operacional Completo (com coordenadas exatas para uso interno autorizado).
class AdminOperationalMapScreen extends ConsumerStatefulWidget {
  const AdminOperationalMapScreen({super.key});

  @override
  ConsumerState<AdminOperationalMapScreen> createState() =>
      _AdminOperationalMapScreenState();
}

class _AdminOperationalMapScreenState
    extends ConsumerState<AdminOperationalMapScreen> {
  String? _categoryId;
  bool _onlyOpen = true;
  bool _showDensityHeatmap = false;
  Occurrence? _selected;

  Future<void> _openQuickWorkOrderDialog(
    BuildContext context,
    Occurrence occ,
  ) async {
    final departments =
        ref.read(departmentsProvider).asData?.value ?? ItaperunaSeed.departments;
    final teams = ref.read(teamsProvider).asData?.value ?? ItaperunaSeed.teams;
    var deptId = occ.departmentId ?? departments.first.id;
    final deptTeams = teams.where((t) => t.departmentId == deptId).toList();
    var teamId =
        deptTeams.isNotEmpty ? deptTeams.first.id : teams.first.id;
    var priority = occ.priority;
    final titleCtrl = TextEditingController(text: occ.title);
    final instructionsCtrl = TextEditingController(
      text: 'Atendimento despachado diretamente pelo Mapa Operacional.',
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dCtx, setDialogState) => AlertDialog(
          scrollable: true,
          title: Text('Emitir OS • ${occ.protocol}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Título da OS'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: deptId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Secretaria'),
                items: [
                  for (final d in departments)
                    DropdownMenuItem(
                      value: d.id,
                      child: Text('${d.acronym} • ${d.name}'),
                    ),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  final matching =
                      teams.where((t) => t.departmentId == v).toList();
                  setDialogState(() {
                    deptId = v;
                    if (matching.isNotEmpty) teamId = matching.first.id;
                  });
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: teamId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Equipe'),
                items: [
                  for (final t in teams)
                    DropdownMenuItem(value: t.id, child: Text(t.name)),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => teamId = v);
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
              TextField(
                controller: instructionsCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Instruções'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dCtx).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dCtx).pop(true),
              child: const Text('Despachar OS'),
            ),
          ],
        ),
      ),
    );
    final woTitle = titleCtrl.text.trim();
    final woInstr = instructionsCtrl.text.trim();
    titleCtrl.dispose();
    instructionsCtrl.dispose();
    if (ok != true || !mounted) return;

    final res = await ref.read(zelaRepositoryProvider).createWorkOrder(
          occurrenceId: occ.id,
          departmentId: deptId,
          teamId: teamId,
          title: woTitle.isEmpty ? occ.title : woTitle,
          instructions: woInstr,
          priority: priority,
          scheduledFor: DateTime.now().add(const Duration(hours: 2)),
        );
    if (!mounted) return;
    if (res is AppSuccess<WorkOrder>) {
      ref.read(dataRevisionProvider.notifier).bump();
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(
          content: Text(
            'Ordem de serviço ${res.value.osNumber} despachada para ${occ.protocol}.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    final muni = ref.watch(activeMunicipalityProvider).asData?.value ??
        ItaperunaSeed.itaperuna;
    final occurrencesAsync = ref.watch(allOccurrencesProvider);
    final categories =
        ref.watch(categoriesProvider).asData?.value ?? ItaperunaSeed.categories;

    return Title(
      title: 'Mapa Operacional • ZelaCidade Admin',
      color: primary,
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
                      title: 'Mapa Operacional da Cidade',
                      subtitle:
                          'Geolocalização exata para despacho técnico e acompanhamento de campo.',
                      actions: [
                        SizedBox(
                          width: 240,
                          child: DropdownButtonFormField<String?>(
                            initialValue: _categoryId,
                            isExpanded: true,
                            isDense: true,
                            decoration: const InputDecoration(
                              labelText: 'Categoria',
                            ),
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
                            onChanged: (v) => setState(() => _categoryId = v),
                          ),
                        ),
                        FilterChip(
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          label: const Text('Somente em aberto'),
                          selected: _onlyOpen,
                          onSelected: (v) {
                            HapticFeedback.selectionClick();
                            setState(() => _onlyOpen = v);
                          },
                        ),
                        FilterChip(
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          avatar: const Icon(LucideIcons.flame, size: 15),
                          label: const Text('Densidade por bairro'),
                          selected: _showDensityHeatmap,
                          onSelected: (v) {
                            HapticFeedback.selectionClick();
                            setState(() => _showDensityHeatmap = v);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    occurrencesAsync.when(
                      loading: () => const AppSkeletonList(itemCount: 3),
                      error: (_, _) => AppErrorView(
                        message: 'Erro ao carregar o mapa operacional.',
                        onRetry: () =>
                            ref.read(dataRevisionProvider.notifier).bump(),
                      ),
                      data: (all) {
                        final visible = all.where((o) {
                          if (_onlyOpen && o.status.isTerminal) return false;
                          if (_categoryId != null &&
                              o.categoryId != _categoryId) {
                            return false;
                          }
                          return true;
                        }).toList(growable: false);

                        final selectedOcc = _selected != null &&
                                visible.any((o) => o.id == _selected!.id)
                            ? visible.firstWhere((o) => o.id == _selected!.id)
                            : null;

                        return LayoutBuilder(
                          builder: (context, constraints) {
                            final wide = constraints.maxWidth >= 960;
                            final mapPane = Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ZelaMapCanvas(
                                  centerLat: muni.centerLat,
                                  centerLng: muni.centerLng,
                                  zoom: 12.8,
                                  occurrences: visible,
                                  categories: categories,
                                  usePublicCoordinates: false,
                                  height: wide ? 500 : 380,
                                  onRecenter: () =>
                                      HapticFeedback.lightImpact(),
                                  onSelectOccurrence: (occ) {
                                    HapticFeedback.lightImpact();
                                    setState(() => _selected = occ);
                                  },
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    _MapLegendDot(
                                      color: primary,
                                      label: 'Recebida / Triagem',
                                    ),
                                    _MapLegendDot(
                                      color: tokens.warning,
                                      label: 'Em execução / Agendada',
                                    ),
                                    _MapLegendDot(
                                      color: tokens.success,
                                      label: 'Resolvida',
                                    ),
                                    Text(
                                      '${AppFormatters.integer(visible.length)} ponto(s) exibido(s)',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.tabular
                                          .copyWith(color: tokens.textSecondary),
                                    ),
                                  ],
                                ),
                              ],
                            );

                            final inspectorPane = _buildInspectorPane(
                              context,
                              tokens: tokens,
                              primary: primary,
                              selectedOcc: selectedOcc,
                              visible: visible,
                            );

                            if (!wide) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  mapPane,
                                  const SizedBox(height: 14),
                                  inspectorPane,
                                ],
                              );
                            }

                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 7, child: mapPane),
                                const SizedBox(width: 16),
                                Expanded(flex: 5, child: inspectorPane),
                              ],
                            );
                          },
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

  Widget _buildInspectorPane(
    BuildContext context, {
    required AppBrandTokens tokens,
    required Color primary,
    required Occurrence? selectedOcc,
    required List<Occurrence> visible,
  }) {
    if (selectedOcc != null) {
      return AppCard(
        backgroundColor: tokens.civicTint,
        borderColor: tokens.civicBorder,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  selectedOcc.protocol,
                  style: Theme.of(context).textTheme.titleSmall?.tabular,
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Fechar seleção',
                  onPressed: () => setState(() => _selected = null),
                  icon: const Icon(LucideIcons.x, size: 17),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OccurrenceStatusBadge(
                  status: selectedOcc.status,
                  compact: true,
                ),
                PriorityBadge(priority: selectedOcc.priority),
              ],
            ),
            if (selectedOcc.attachments.isNotEmpty) ...[
              const SizedBox(height: 12),
              AppAttachmentPreview(
                attachment: selectedOcc.attachments.first,
                aspectRatio: 16 / 9,
                borderRadius: 12,
                expandable: true,
              ),
            ],
            const SizedBox(height: 12),
            Text(
              selectedOcc.title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              selectedOcc.normalizedAddress,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            Text(
              'Solicitante: ${selectedOcc.citizenName} • ${AppFormatters.integer(selectedOcc.supportCount)} apoio(s)',
              style: Theme.of(context).textTheme.labelSmall?.tabular,
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () =>
                      context.push('/occurrences/${selectedOcc.id}'),
                  icon: const Icon(LucideIcons.search, size: 16),
                  label: const Text('Abrir triagem'),
                ),
                if (!selectedOcc.status.isTerminal)
                  OutlinedButton.icon(
                    onPressed: () =>
                        _openQuickWorkOrderDialog(context, selectedOcc),
                    icon: const Icon(LucideIcons.wrench, size: 16),
                    label: const Text('Emitir OS aqui'),
                  ),
              ],
            ),
          ],
        ),
      );
    }

    if (_showDensityHeatmap) {
      final neighborhoods =
          ref.read(neighborhoodsProvider).asData?.value ??
              ItaperunaSeed.neighborhoods;
      final counts = <String, int>{};
      for (final occ in visible) {
        counts[occ.neighborhoodId] = (counts[occ.neighborhoodId] ?? 0) + 1;
      }
      final ranked = counts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final maxVal = ranked.isEmpty ? 1.0 : ranked.first.value.toDouble();

      return ZelaHorizontalComparisonChart(
        title: 'Densidade operacional por bairro',
        subtitle:
            'Concentração de demandas no recorte atual para priorização de equipes',
        items: [
          for (final entry in ranked.take(6))
            ComparisonBarItem(
              id: entry.key,
              label: neighborhoods
                  .firstWhere(
                    (n) => n.id == entry.key,
                    orElse: () => neighborhoods.first,
                  )
                  .name,
              sublabel: 'Recorte filtrado no mapa',
              primaryValue: entry.value.toDouble(),
              maxValue: maxVal,
              trailingLabel: '${entry.value} ponto(s)',
              color: entry.value >= (maxVal * 0.75)
                  ? tokens.danger
                  : primary,
            ),
        ],
      );
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.mapPin, size: 17, color: primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Destaques neste recorte',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Selecione um pino no mapa ou um item abaixo para inspecionar e despachar.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          if (visible.isEmpty)
            const AppEmptyState(
              title: 'Nenhum pino neste filtro',
              subtitle: 'Ajuste a categoria ou exiba ocorrências concluídas.',
              icon: LucideIcons.mapPin,
            )
          else
            for (final occ in visible.take(4)) ...[
              AppPressable(
                borderRadius: 12,
                semanticLabel: 'Selecionar ${occ.protocol}: ${occ.title}',
                onTap: () => setState(() => _selected = occ),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: tokens.surfaceMuted,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${occ.protocol} • ${occ.priority.label}',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.tabular,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              occ.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              occ.normalizedAddress,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        LucideIcons.chevronRight,
                        size: 16,
                        color: tokens.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _MapLegendDot extends StatelessWidget {
  const _MapLegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
