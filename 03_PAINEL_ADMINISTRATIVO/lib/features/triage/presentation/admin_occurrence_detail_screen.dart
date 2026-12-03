import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

/// Inspeção completa da ocorrência no Painel Administrativo.
class AdminOccurrenceDetailScreen extends ConsumerStatefulWidget {
  const AdminOccurrenceDetailScreen({
    super.key,
    required this.occurrenceId,
  });

  final String occurrenceId;

  @override
  ConsumerState<AdminOccurrenceDetailScreen> createState() =>
      _AdminOccurrenceDetailScreenState();
}

class _AdminOccurrenceDetailScreenState
    extends ConsumerState<AdminOccurrenceDetailScreen> {
  OccurrenceStatus? _selectedStatus;
  OccurrencePriority? _selectedPriority;
  String? _selectedCategoryId;
  String? _selectedDepartmentId;
  bool _syncedFromOcc = false;

  final _reasonFocusNode = FocusNode();
  final _internalReasonCtrl = TextEditingController();
  final _publicNoteCtrl = TextEditingController();
  final _commentCtrl = TextEditingController();
  bool _commentIsInternal = true;
  bool _saving = false;
  String? _reasonError;
  String? _commentError;

  @override
  void dispose() {
    _reasonFocusNode.dispose();
    _internalReasonCtrl.dispose();
    _publicNoteCtrl.dispose();
    _commentCtrl.dispose();
    super.dispose();
  }

  void _initFields(Occurrence occ) {
    if (_syncedFromOcc) return;
    _syncedFromOcc = true;
    _selectedStatus = occ.status;
    _selectedPriority = occ.priority;
    _selectedCategoryId = occ.categoryId;
    _selectedDepartmentId = occ.departmentId;
  }

  bool _hasPendingTriageChanges(Occurrence occ) {
    if (!_syncedFromOcc) return false;
    return _selectedStatus != occ.status ||
        _selectedPriority != occ.priority ||
        _selectedCategoryId != occ.categoryId ||
        _selectedDepartmentId != occ.departmentId ||
        _internalReasonCtrl.text.trim().isNotEmpty ||
        _publicNoteCtrl.text.trim().isNotEmpty;
  }

  Future<void> _saveTriage(Occurrence occ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final targetStatus = _selectedStatus ?? occ.status;
    final targetPriority = _selectedPriority ?? occ.priority;
    final rawReason = _internalReasonCtrl.text.trim();
    final requiresExplicitReason =
        targetStatus == OccurrenceStatus.closedWithoutExecution ||
            targetStatus == OccurrenceStatus.suspended ||
            targetPriority != occ.priority;

    if (requiresExplicitReason && rawReason.length < 5) {
      await HapticFeedback.heavyImpact();
      setState(() {
        _reasonError = targetPriority != occ.priority
            ? 'Informe o motivo técnico ao alterar a prioridade (mín. 5 caracteres).'
            : 'Justificativa técnica obrigatória ao suspender ou encerrar sem execução.';
      });
      _reasonFocusNode.requestFocus();
      return;
    }

    setState(() {
      _saving = true;
      _reasonError = null;
    });

    final res = await ref.read(zelaRepositoryProvider).triageOccurrence(
          occurrenceId: occ.id,
          newStatus: targetStatus,
          priority: targetPriority,
          departmentId: _selectedDepartmentId,
          categoryId: _selectedCategoryId,
          reason: rawReason.isEmpty
              ? 'Atualização realizada na triagem administrativa.'
              : rawReason,
          publicNote: _publicNoteCtrl.text.trim().isEmpty
              ? 'Status atualizado para ${targetStatus.label}.'
              : _publicNoteCtrl.text.trim(),
        );
    if (!mounted) return;
    setState(() => _saving = false);

    switch (res) {
      case AppSuccess<void>():
        await HapticFeedback.mediumImpact();
        _internalReasonCtrl.clear();
        _publicNoteCtrl.clear();
        ref.read(dataRevisionProvider.notifier).bump();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Triagem e encaminhamento registrados com sucesso.'),
          ),
        );
      case AppError<void>(:final failure):
        await HapticFeedback.heavyImpact();
        setState(() => _reasonError = failure.message);
        _reasonFocusNode.requestFocus();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message)),
        );
    }
  }

  Future<void> _sendComment(Occurrence occ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final body = _commentCtrl.text.trim();
    if (body.length < 3) {
      await HapticFeedback.heavyImpact();
      setState(
        () => _commentError = 'Escreva a mensagem antes de gravar (mín. 3 caracteres).',
      );
      return;
    }

    setState(() => _commentError = null);
    final res = await ref.read(zelaRepositoryProvider).addStaffComment(
          occurrenceId: occ.id,
          body: body,
          isInternal: _commentIsInternal,
        );
    if (!mounted) return;
    if (res is AppSuccess<void>) {
      _commentCtrl.clear();
      await HapticFeedback.lightImpact();
      ref.read(dataRevisionProvider.notifier).bump();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _commentIsInternal
                ? 'Nota interna registrada (oculta ao cidadão).'
                : 'Comunicação pública publicada ao cidadão.',
          ),
        ),
      );
    }
  }

  Future<void> _openCreateWorkOrderDialog(
    Occurrence occ,
    List<Department> departments,
    List<OperationalTeam> teams,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    var deptId =
        _selectedDepartmentId ?? occ.departmentId ?? departments.first.id;
    final matchingTeams = teams.where((t) => t.departmentId == deptId).toList();
    var teamId = matchingTeams.isNotEmpty ? matchingTeams.first.id : teams.first.id;
    final titleCtrl = TextEditingController(text: occ.title);
    final instructionsCtrl = TextEditingController(
      text: 'Atender ocorrência ${occ.protocol} em ${occ.normalizedAddress}.',
    );
    var priority = occ.priority;

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dCtx, setDialogState) => AlertDialog(
          title: const Text('Emitir Ordem de Serviço'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Título da OS'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: deptId,
                  isExpanded: true,
                  decoration:
                      const InputDecoration(labelText: 'Setor responsável'),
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
                    if (v == null) return;
                    setDialogState(() {
                      deptId = v;
                      final nextTeams =
                          teams.where((t) => t.departmentId == v).toList();
                      teamId = nextTeams.isNotEmpty
                          ? nextTeams.first.id
                          : teams.first.id;
                    });
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: teamId,
                  isExpanded: true,
                  decoration:
                      const InputDecoration(labelText: 'Equipe de campo'),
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
                DropdownButtonFormField<OccurrencePriority>(
                  initialValue: priority,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Prioridade'),
                  items: OccurrencePriority.values
                      .map(
                        (p) => DropdownMenuItem(value: p, child: Text(p.label)),
                      )
                      .toList(growable: false),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => priority = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: instructionsCtrl,
                  maxLines: 3,
                  decoration:
                      const InputDecoration(labelText: 'Instruções técnicas'),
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
              child: const Text('Despachar OS'),
            ),
          ],
        ),
      ),
    );

    final title = titleCtrl.text.trim();
    final instructions = instructionsCtrl.text.trim();
    titleCtrl.dispose();
    instructionsCtrl.dispose();

    if (created == true && mounted) {
      final res = await ref.read(zelaRepositoryProvider).createWorkOrder(
            occurrenceId: occ.id,
            departmentId: deptId,
            teamId: teamId,
            title: title.isEmpty ? occ.title : title,
            instructions: instructions,
            priority: priority,
          );
      if (!mounted) return;
      if (res is AppSuccess<WorkOrder>) {
        await HapticFeedback.mediumImpact();
        ref.read(dataRevisionProvider.notifier).bump();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ordem de Serviço ${res.value.osNumber} emitida.'),
          ),
        );
      }
    }
  }

  Future<void> _openDuplicateDialog(
    Occurrence occ,
    List<Occurrence> allOccurrences,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final others = allOccurrences
        .where((o) => o.id != occ.id && o.status != OccurrenceStatus.possibleDuplicate)
        .toList(growable: false);
    if (others.isEmpty) return;

    var primaryId = others.first.id;
    final reasonCtrl = TextEditingController(
      text: 'Demanda no mesmo logradouro vinculada ao protocolo principal.',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dCtx, setDialogState) => AlertDialog(
          scrollable: true,
          title: const Text('Vincular ocorrência duplicada'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              DropdownButtonFormField<String>(
                initialValue: primaryId,
                isExpanded: true,
                decoration:
                    const InputDecoration(labelText: 'Ocorrência principal'),
                items: others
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
                  if (v != null) setDialogState(() => primaryId = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reasonCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Justificativa'),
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
              child: const Text('Confirmar vínculo'),
            ),
          ],
        ),
      ),
    );
    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();
    if (ok == true && mounted) {
      final res = await ref.read(zelaRepositoryProvider).linkDuplicate(
            primaryOccurrenceId: primaryId,
            duplicateOccurrenceId: occ.id,
            reason: reason,
          );
      if (!mounted) return;
      if (res is AppSuccess<void>) {
        ref.read(dataRevisionProvider.notifier).bump();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Duplicidade vinculada mantendo histórico.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final allAsync = ref.watch(allOccurrencesProvider);
    final categories =
        ref.watch(categoriesProvider).asData?.value ?? ItaperunaSeed.categories;
    final departments = ref.watch(departmentsProvider).asData?.value ??
        ItaperunaSeed.departments;
    final teams = ref.watch(teamsProvider).asData?.value ?? ItaperunaSeed.teams;
    final neighborhoods = ref.watch(neighborhoodsProvider).asData?.value ??
        ItaperunaSeed.neighborhoods;

    final loadedOcc = allAsync.asData?.value.cast<Occurrence?>().firstWhere(
          (o) => o?.id == widget.occurrenceId,
          orElse: () => null,
        );
    final pendingChanges =
        loadedOcc != null && _hasPendingTriageChanges(loadedOcc);

    return PopScope(
      canPop: !pendingChanges,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        FocusManager.instance.primaryFocus?.unfocus();
        final discard = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Descartar alterações não salvas?'),
            content: const Text(
              'Há mudanças na classificação desta ocorrência que ainda não foram registradas.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Voltar e salvar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Sair sem salvar'),
              ),
            ],
          ),
        );
        if (discard == true && context.mounted) {
          context.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Inspeção e Triagem Técnica')),
      body: allAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(20),
          child: AppSkeletonList(itemCount: 4),
        ),
        error: (_, _) => AppErrorView(
          message: 'Erro ao carregar ocorrência.',
          onRetry: () => ref.read(dataRevisionProvider.notifier).bump(),
        ),
        data: (all) {
          final occ = all.cast<Occurrence?>().firstWhere(
                (o) => o?.id == widget.occurrenceId,
                orElse: () => null,
              );
          if (occ == null) {
            return const AppEmptyState(
              title: 'Ocorrência não encontrada',
              subtitle: 'Verifique a fila de triagem para localizar este protocolo.',
              icon: LucideIcons.fileText,
            );
          }

          _initFields(occ);
          final nb = neighborhoods.firstWhere(
            (n) => n.id == occ.neighborhoodId,
            orElse: () => neighborhoods.first,
          );

          return Scrollbar(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 980;
                  final leftCol = _buildSummaryColumn(
                    context,
                    tokens: tokens,
                    occ: occ,
                    nb: nb,
                    allOccurrences: all,
                    departments: departments,
                    teams: teams,
                    categories: categories,
                  );
                  final rightCol = _buildActionColumn(
                    context,
                    tokens: tokens,
                    occ: occ,
                    categories: categories,
                    departments: departments,
                  );

                  if (!wide) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        leftCol,
                        const SizedBox(height: 16),
                        rightCol,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 6,
                        child: FocusTraversalGroup(child: leftCol),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        flex: 5,
                        child: FocusTraversalGroup(child: rightCol),
                      ),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
      ),
    );
  }

  Widget _buildSummaryColumn(
    BuildContext context, {
    required AppBrandTokens tokens,
    required Occurrence occ,
    required Neighborhood nb,
    required List<Occurrence> allOccurrences,
    required List<Department> departments,
    required List<OperationalTeam> teams,
    required List<OccurrenceCategory> categories,
  }) {
    final ai = occ.aiSuggestion;
    final aiCat = ai == null
        ? null
        : categories.cast<OccurrenceCategory?>().firstWhere(
              (c) => c?.id == ai.suggestedCategoryId,
              orElse: () => null,
            );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    occ.protocol,
                    style: Theme.of(context).textTheme.titleMedium?.tabular,
                  ),
                  OccurrenceStatusBadge(status: occ.status),
                  PriorityBadge(priority: occ.priority),
                ],
              ),
              const SizedBox(height: 10),
              Text(occ.title, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 6),
              Text(occ.description, style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 12),
              Text(
                'Endereço exato: ${occ.normalizedAddress} • Bairro: ${nb.name}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Solicitante: ${occ.citizenName} (${occ.citizenPhone}) • Apoios: ${occ.supportCount}',
                style: Theme.of(context).textTheme.bodySmall?.tabular,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () => _openCreateWorkOrderDialog(
                      occ,
                      departments,
                      teams,
                    ),
                    icon: const Icon(LucideIcons.wrench, size: 17),
                    label: const Text('Emitir Ordem de Serviço'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () =>
                        _openDuplicateDialog(occ, allOccurrences),
                    icon: const Icon(LucideIcons.layers, size: 17),
                    label: const Text('Vincular duplicidade'),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (occ.attachments.isNotEmpty) ...[
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Fotografias enviadas pelo cidadão (${occ.attachments.length})',
                  style: Theme.of(context).textTheme.titleSmall?.tabular,
                ),
                const SizedBox(height: 10),
                AppAttachmentPreview(
                  attachment: occ.attachments.first,
                  aspectRatio: 16 / 9,
                  borderRadius: 14,
                  expandable: true,
                ),
                if (occ.attachments.length > 1) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 82,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: occ.attachments.length - 1,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, idx) => SizedBox(
                        width: 116,
                        child: AppAttachmentPreview(
                          attachment: occ.attachments[idx + 1],
                          aspectRatio: 1.4,
                          borderRadius: 10,
                          expandable: true,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (ai != null) ...[
          const SizedBox(height: 12),
          AppCard(
            backgroundColor: tokens.civicTint,
            borderColor: tokens.civicBorder,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      LucideIcons.sparkles,
                      size: 18,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Sugestão assistida por IA (requer revisão humana)',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Categoria sugerida: ${aiCat?.name ?? ai.suggestedCategoryId} • Prioridade: ${ai.suggestedPriority.label} • Confiança: ${(ai.confidenceScore * 100).round()}%',
                  style: Theme.of(context).textTheme.bodySmall?.tabular,
                ),
                const SizedBox(height: 4),
                Text(ai.rationale, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 10),
                if (ai.humanDecision == 'pending')
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: () async {
                          setState(() {
                            _selectedCategoryId = ai.suggestedCategoryId;
                            _selectedDepartmentId = ai.suggestedDepartmentId;
                            _selectedPriority = ai.suggestedPriority;
                          });
                          await ref
                              .read(zelaRepositoryProvider)
                              .reviewAiSuggestion(
                                occurrenceId: occ.id,
                                decision: 'accepted',
                              );
                          ref.read(dataRevisionProvider.notifier).bump();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Sugestão aplicada ao formulário. Clique em "Registrar triagem" para confirmar o encaminhamento.',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(LucideIcons.check, size: 16),
                        label: const Text('Aplicar sugestão'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          await ref
                              .read(zelaRepositoryProvider)
                              .reviewAiSuggestion(
                                occurrenceId: occ.id,
                                decision: 'rejected',
                              );
                          ref.read(dataRevisionProvider.notifier).bump();
                        },
                        icon: const Icon(LucideIcons.x, size: 16),
                        label: const Text('Descartar'),
                      ),
                    ],
                  )
                else
                  Text(
                    'Decisão humana registrada: ${ai.humanDecision == 'accepted' ? 'Aceita' : 'Descartada'}',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        ZelaMapCanvas(
          centerLat: occ.exactLatitude,
          centerLng: occ.exactLongitude,
          selectedPin: LatLng(occ.exactLatitude, occ.exactLongitude),
          usePublicCoordinates: false,
          height: 220,
        ),
        const SizedBox(height: 14),
        Semantics(
          header: true,
          child: Text(
            'Histórico completo (visão interna)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: 8),
        AppCard(
          child: OccurrenceTimelineView(
            currentStatus: occ.status,
            history: occ.history,
            showInternalNotes: true,
          ),
        ),
      ],
    );
  }

  Widget _buildActionColumn(
    BuildContext context, {
    required AppBrandTokens tokens,
    required Occurrence occ,
    required List<OccurrenceCategory> categories,
    required List<Department> departments,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Classificação e Encaminhamento',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 10),
              if (!occ.status.isTerminal) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      avatar: Icon(
                        LucideIcons.send,
                        size: 14,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      label: const Text('Encaminhar ao setor'),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _selectedStatus = OccurrenceStatus.forwarded;
                          _selectedDepartmentId ??= categories
                              .firstWhere(
                                (c) => c.id == (_selectedCategoryId ?? occ.categoryId),
                                orElse: () => categories.first,
                              )
                              .defaultDepartmentId;
                        });
                      },
                    ),
                    ActionChip(
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      avatar: Icon(
                        LucideIcons.messageSquare,
                        size: 14,
                        color: tokens.warning,
                      ),
                      label: const Text('Pedir detalhe ao cidadão'),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _selectedStatus = OccurrenceStatus.awaitingInfo;
                          _commentIsInternal = false;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              DropdownButtonFormField<OccurrenceStatus>(
                initialValue: _selectedStatus,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Status atual da triagem'),
                items: OccurrenceStatus.values
                    .map(
                      (s) => DropdownMenuItem(
                        value: s,
                        child: Text(
                          s.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (v) => setState(() => _selectedStatus = v),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<OccurrencePriority>(
                initialValue: _selectedPriority,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Prioridade'),
                items: OccurrencePriority.values
                    .map(
                      (p) => DropdownMenuItem(value: p, child: Text(p.label)),
                    )
                    .toList(growable: false),
                onChanged: (v) => setState(() => _selectedPriority = v),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _selectedCategoryId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Categoria'),
                items: categories
                    .map(
                      (c) => DropdownMenuItem(
                        value: c.id,
                        child: Text(
                          c.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (v) => setState(() => _selectedCategoryId = v),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                initialValue: _selectedDepartmentId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Setor / Secretaria'),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Aguardando definição de setor'),
                  ),
                  for (final d in departments)
                    DropdownMenuItem<String?>(
                      value: d.id,
                      child: Text(
                        '${d.acronym} • ${d.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _selectedDepartmentId = v),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _internalReasonCtrl,
                focusNode: _reasonFocusNode,
                maxLines: 2,
                onChanged: (_) {
                  if (_reasonError != null) setState(() => _reasonError = null);
                },
                decoration: InputDecoration(
                  labelText: 'Justificativa técnica interna (auditoria)',
                  helperText: 'Obrigatória ao mudar prioridade, suspender ou encerrar',
                  errorText: _reasonError,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _publicNoteCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Resumo público para o cidadão',
                ),
              ),
              if (_hasPendingTriageChanges(occ)) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.warningBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(LucideIcons.clock, size: 15, color: tokens.warning),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Alterações pendentes — clique abaixo para salvar a triagem.',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: tokens.warning,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _saving ? null : () => _saveTriage(occ),
                icon: const Icon(LucideIcons.check, size: 17),
                label: Text(_saving ? 'Salvando...' : 'Registrar triagem'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Comunicação e Notas',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _commentIsInternal,
                title: const Text('Nota interna da equipe'),
                subtitle: const Text(
                  'Ativado: visível apenas no painel administrativo. Desativado: enviado ao aplicativo do cidadão.',
                ),
                onChanged: (v) => setState(() => _commentIsInternal = v),
              ),
              TextField(
                controller: _commentCtrl,
                maxLines: 3,
                onChanged: (_) {
                  if (_commentError != null) {
                    setState(() => _commentError = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Mensagem',
                  errorText: _commentError,
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => _sendComment(occ),
                icon: const Icon(LucideIcons.send, size: 16),
                label: Text(
                  _commentIsInternal
                      ? 'Gravar nota interna'
                      : 'Publicar mensagem ao cidadão',
                ),
              ),
              if (occ.comments.isNotEmpty) ...[
                const SizedBox(height: 14),
                for (final c in occ.comments) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: c.isInternal ? tokens.warningBg : tokens.infoBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '${c.authorName} • ${c.isInternal ? 'Interno' : 'Público'}',
                              style: Theme.of(context).textTheme.labelMedium,
                            ),
                            Text(
                              AppFormatters.dateTime(c.createdAt),
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.tabular,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(c.body, style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}
