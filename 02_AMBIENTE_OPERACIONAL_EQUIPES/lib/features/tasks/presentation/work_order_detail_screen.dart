import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import 'package:zela_core/zela_core.dart';

/// E05–E14: Detalhe completo da Ordem de Serviço, checklist, fotos antes/depois,
/// registro de impedimento, materiais usados e envio para validação.
class WorkOrderDetailScreen extends ConsumerStatefulWidget {
  const WorkOrderDetailScreen({
    super.key,
    required this.workOrderId,
  });

  final String workOrderId;

  @override
  ConsumerState<WorkOrderDetailScreen> createState() =>
      _WorkOrderDetailScreenState();
}

class _WorkOrderDetailScreenState
    extends ConsumerState<WorkOrderDetailScreen> {
  final ImagePicker _picker = ImagePicker();
  final _materialsCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _hydratedInputs = false;

  @override
  void dispose() {
    _materialsCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _openExternalMap(double lat, double lng) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _captureEvidence(WorkOrder wo, String stage) async {
    MediaAttachment attachment;
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        imageQuality: 82,
      );
      if (file != null) {
        final bytes = await file.readAsBytes();
        attachment = MediaAttachment(
          id: const Uuid().v4(),
          label: 'Evidência ($stage): ${file.name}',
          bytes: bytes,
          stage: stage,
          createdAt: DateTime.now(),
        );
      } else {
        return;
      }
    } catch (_) {
      attachment = MediaAttachment(
        id: const Uuid().v4(),
        label: stage == 'after'
            ? 'Evidência pós-serviço (${wo.osNumber})'
            : 'Evidência de execução (${wo.osNumber})',
        stage: stage,
        createdAt: DateTime.now(),
      );
    }

    await ref.read(zelaRepositoryProvider).updateWorkOrderStatus(
          workOrderId: wo.id,
          newStatus: wo.status,
          evidence: attachment,
        );
    if (!mounted) return;
    await HapticFeedback.lightImpact();
    ref.read(dataRevisionProvider.notifier).bump();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Evidência anexada à Ordem de Serviço.')),
    );
  }

  Future<void> _reportImpediment(WorkOrder wo) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final reasonCtrl = TextEditingController();
    String? dialogError;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dCtx, setDialogState) => AlertDialog(
          scrollable: true,
          title: const Text('Informar impedimento operacional'),
          content: TextField(
            controller: reasonCtrl,
            autofocus: true,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Motivo do impedimento',
              hintText: 'Ex.: Chuva intensa / Veículo estacionado sobre o bueiro',
              errorText: dialogError,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dCtx).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (reasonCtrl.text.trim().length < 4) {
                  setDialogState(
                    () => dialogError = 'Descreva o impedimento (mínimo 4 caracteres).',
                  );
                  return;
                }
                Navigator.of(dCtx).pop(true);
              },
              child: const Text('Registrar impedimento'),
            ),
          ],
        ),
      ),
    );
    final reason = reasonCtrl.text.trim();
    reasonCtrl.dispose();
    if (confirmed == true && mounted) {
      final res = await ref.read(zelaRepositoryProvider).updateWorkOrderStatus(
            workOrderId: wo.id,
            newStatus: WorkOrderStatus.impeded,
            impedimentReason: reason,
          );
      if (!mounted) return;
      if (res is AppError<void>) {
        await HapticFeedback.heavyImpact();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res.failure.message)),
        );
        return;
      }
      await HapticFeedback.mediumImpact();
      ref.read(dataRevisionProvider.notifier).bump();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impedimento registrado na Ordem de Serviço.')),
      );
    }
  }

  Future<void> _submitForValidation(WorkOrder wo) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final hasAfterPhoto = wo.evidences.any((e) => e.stage == 'after');
    final incompleteChecks = wo.checklist.where((c) => !c.completed).length;

    if (!hasAfterPhoto || incompleteChecks > 0) {
      final warnings = <String>[
        if (!hasAfterPhoto) '• Nenhuma "Foto Depois" anexada ainda.',
        if (incompleteChecks > 0)
          '• $incompleteChecks item(ns) do checklist ainda não marcado(s).',
      ];
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Enviar para validação assim mesmo?'),
          content: Text(
            'Antes de concluir, recomendamos completar:\n\n${warnings.join('\n')}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Revisar antes'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Enviar mesmo assim'),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
    }

    await _advanceStatus(wo, WorkOrderStatus.awaitingValidation);
  }

  Future<void> _advanceStatus(
    WorkOrder wo,
    WorkOrderStatus targetStatus,
  ) async {
    final res = await ref.read(zelaRepositoryProvider).updateWorkOrderStatus(
          workOrderId: wo.id,
          newStatus: targetStatus,
          materialsUsed: _materialsCtrl.text,
          notes: _notesCtrl.text,
        );
    if (!mounted) return;
    if (res is AppSuccess<void>) {
      await HapticFeedback.mediumImpact();
      ref.read(dataRevisionProvider.notifier).bump();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('OS atualizada para: ${targetStatus.label}.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final ordersAsync = ref.watch(workOrdersProvider);
    final occurrences =
        ref.watch(allOccurrencesProvider).asData?.value ?? const <Occurrence>[];

    return Title(
      title: 'Detalhe da OS • ZelaCidade Equipes',
      color: Theme.of(context).colorScheme.primary,
      child: Scaffold(
        appBar: AppBar(title: const Text('Detalhe da ordem de serviço')),
        body: ordersAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: AppSkeletonList(),
          ),
          error: (_, _) => AppErrorView(
            message: 'Não foi possível carregar esta ordem de serviço.',
            onRetry: () => ref.read(dataRevisionProvider.notifier).bump(),
          ),
          data: (list) {
            final wo = list.cast<WorkOrder?>().firstWhere(
                  (w) => w?.id == widget.workOrderId,
                  orElse: () => null,
                );
            if (wo == null) {
              return const AppEmptyState(
                title: 'Ordem de serviço não encontrada',
                subtitle: 'Ela pode ter sido cancelada ou reatribuída.',
                icon: LucideIcons.clipboardList,
              );
            }

            final originOcc = occurrences.cast<Occurrence?>().firstWhere(
                  (o) => o?.id == wo.occurrenceId,
                  orElse: () => null,
                );
            if (!_hydratedInputs) {
              _hydratedInputs = true;
              if ((wo.materialsUsed ?? '').isNotEmpty) {
                _materialsCtrl.text = wo.materialsUsed!;
              }
              if ((wo.completionNotes ?? '').isNotEmpty) {
                _notesCtrl.text = wo.completionNotes!;
              }
            }
            final completedCount =
                wo.checklist.where((item) => item.completed).length;

            return Scrollbar(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: edgeToEdgeScrollPadding(
                  context,
                  horizontal: 16,
                  extraBottom: 32,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${wo.osNumber} • ${wo.occurrenceProtocol}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelMedium
                                          ?.tabular,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  WorkOrderStatusBadge(status: wo.status),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                wo.title,
                                style: Theme.of(context).textTheme.headlineSmall,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                wo.instructions,
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  PriorityBadge(priority: wo.priority),
                                  Chip(
                                    avatar: const Icon(
                                      LucideIcons.mapPin,
                                      size: 14,
                                    ),
                                    label: Text(wo.neighborhoodName),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Endereço: ${wo.normalizedAddress}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: () => _openExternalMap(
                                  wo.exactLatitude,
                                  wo.exactLongitude,
                                ),
                                icon: const Icon(
                                  LucideIcons.navigation,
                                  size: 16,
                                ),
                                label: const Text('Abrir rota no GPS'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        ZelaMapCanvas(
                          centerLat: wo.exactLatitude,
                          centerLng: wo.exactLongitude,
                          selectedPin: LatLng(
                            wo.exactLatitude,
                            wo.exactLongitude,
                          ),
                          usePublicCoordinates: false,
                          height: 190,
                          interactive: false,
                        ),
                        if (originOcc != null &&
                            originOcc.attachments.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Text(
                            'Fotografias do cidadão',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          AppAttachmentPreview(
                            attachment: originOcc.attachments.first,
                          ),
                        ],
                        const SizedBox(height: 16),
                        Semantics(
                          header: true,
                          child: Text(
                            'Checklist de execução ($completedCount/${wo.checklist.length})',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.tabular,
                          ),
                        ),
                        const SizedBox(height: 8),
                        AppCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (var i = 0; i < wo.checklist.length; i++) ...[
                                CheckboxListTile(
                                  value: wo.checklist[i].completed,
                                  title: Text(wo.checklist[i].label),
                                  onChanged: (_) async {
                                    await HapticFeedback.selectionClick();
                                    await ref
                                        .read(zelaRepositoryProvider)
                                        .toggleChecklistItem(
                                          workOrderId: wo.id,
                                          itemId: wo.checklist[i].id,
                                        );
                                    ref
                                        .read(dataRevisionProvider.notifier)
                                        .bump();
                                  },
                                ),
                                if (i < wo.checklist.length - 1) const Divider(),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Semantics(
                          header: true,
                          child: Text(
                            'Evidências operacionais (${wo.evidences.length})',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        const SizedBox(height: 8),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final narrow = constraints.maxWidth < 360 ||
                                MediaQuery.textScalerOf(context).scale(14) > 18;
                            final beforeBtn = OutlinedButton.icon(
                              onPressed: () => _captureEvidence(wo, 'before'),
                              icon: const Icon(LucideIcons.camera, size: 16),
                              label: const Text('Foto Antes'),
                            );
                            final afterBtn = OutlinedButton.icon(
                              onPressed: () => _captureEvidence(wo, 'after'),
                              icon: const Icon(
                                LucideIcons.circleCheck,
                                size: 16,
                              ),
                              label: const Text('Foto Depois'),
                            );
                            if (narrow) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  beforeBtn,
                                  const SizedBox(height: 8),
                                  afterBtn,
                                ],
                              );
                            }
                            return Row(
                              children: [
                                Expanded(child: beforeBtn),
                                const SizedBox(width: 10),
                                Expanded(child: afterBtn),
                              ],
                            );
                          },
                        ),
                        if (wo.evidences.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          for (final ev in wo.evidences) ...[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                children: [
                                  Icon(
                                    ev.stage == 'after'
                                        ? LucideIcons.circleCheck
                                        : LucideIcons.camera,
                                    size: 14,
                                    color: ev.stage == 'after'
                                        ? tokens.success
                                        : Theme.of(context).colorScheme.primary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    ev.stage == 'after'
                                        ? 'Foto Depois'
                                        : (ev.stage == 'before'
                                            ? 'Foto Antes'
                                            : 'Evidência geral'),
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          color: ev.stage == 'after'
                                              ? tokens.success
                                              : Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            AppAttachmentPreview(
                              attachment: ev,
                              expandable: true,
                            ),
                            const SizedBox(height: 10),
                          ],
                        ],
                        const SizedBox(height: 16),
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Registro de execução e materiais',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _materialsCtrl,
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  labelText: 'Materiais utilizados',
                                  hintText: wo.materialsUsed ??
                                      'Ex.: CBUQ 80kg, 2 relés fotoelétricos',
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _notesCtrl,
                                maxLines: 2,
                                decoration: InputDecoration(
                                  labelText: 'Observações técnicas da equipe',
                                  hintText: wo.completionNotes ??
                                      'Resumo do serviço executado',
                                ),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  FocusManager.instance.primaryFocus?.unfocus();
                                  await ref
                                      .read(zelaRepositoryProvider)
                                      .updateWorkOrderStatus(
                                        workOrderId: wo.id,
                                        newStatus: wo.status,
                                        materialsUsed: _materialsCtrl.text,
                                        notes: _notesCtrl.text,
                                      );
                                  if (!context.mounted) return;
                                  await HapticFeedback.lightImpact();
                                  ref
                                      .read(dataRevisionProvider.notifier)
                                      .bump();
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Materiais e observações salvos na OS.',
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(LucideIcons.save, size: 16),
                                label: const Text(
                                  'Salvar materiais e observações',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Ações da equipe',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        if (wo.status.isDone)
                          AppCard(
                            backgroundColor: tokens.civicTint,
                            borderColor: tokens.civicBorder,
                            child: Row(
                              children: [
                                Icon(
                                  LucideIcons.circleCheck,
                                  size: 18,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    wo.status == WorkOrderStatus.validated
                                        ? 'Ordem de serviço validada e encerrada pela gestão.'
                                        : 'Evidências enviadas e aguardando validação do gestor.',
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              OutlinedButton.icon(
                                onPressed: wo.status == WorkOrderStatus.inTransit
                                    ? null
                                    : () => _advanceStatus(
                                          wo,
                                          WorkOrderStatus.inTransit,
                                        ),
                                icon: const Icon(
                                  LucideIcons.navigation,
                                  size: 16,
                                ),
                                label: const Text('Em deslocamento'),
                              ),
                              FilledButton.icon(
                                onPressed:
                                    wo.status == WorkOrderStatus.inExecution
                                        ? null
                                        : () => _advanceStatus(
                                              wo,
                                              WorkOrderStatus.inExecution,
                                            ),
                                icon: const Icon(LucideIcons.wrench, size: 16),
                                label: const Text('Iniciar serviço'),
                              ),
                              OutlinedButton.icon(
                                onPressed: wo.status == WorkOrderStatus.paused
                                    ? null
                                    : () => _advanceStatus(
                                          wo,
                                          WorkOrderStatus.paused,
                                        ),
                                icon: const Icon(LucideIcons.clock, size: 16),
                                label: const Text('Pausar'),
                              ),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: tokens.danger,
                                ),
                                onPressed: () => _reportImpediment(wo),
                                icon: const Icon(
                                  LucideIcons.triangleAlert,
                                  size: 16,
                                ),
                                label: const Text('Informar impedimento'),
                              ),
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: tokens.success,
                                  foregroundColor: Theme.of(context)
                                      .colorScheme
                                      .onSecondary,
                                ),
                                onPressed: () => _submitForValidation(wo),
                                icon: const Icon(
                                  LucideIcons.shieldCheck,
                                  size: 16,
                                ),
                                label: const Text('Enviar para validação'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
