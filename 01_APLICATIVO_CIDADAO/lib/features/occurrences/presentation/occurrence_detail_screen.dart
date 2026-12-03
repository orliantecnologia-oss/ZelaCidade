import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:uuid/uuid.dart';
import 'package:zela_core/zela_core.dart';

/// Detalhe completo da ocorrência, linha do tempo (A26-A27), complemento (A28),
/// reabertura (A29), avaliação (A30) e denúncia de abuso (Seção 13).
class OccurrenceDetailScreen extends ConsumerStatefulWidget {
  const OccurrenceDetailScreen({
    super.key,
    required this.occurrenceId,
  });

  final String occurrenceId;

  @override
  ConsumerState<OccurrenceDetailScreen> createState() =>
      _OccurrenceDetailScreenState();
}

class _OccurrenceDetailScreenState
    extends ConsumerState<OccurrenceDetailScreen> {
  final ImagePicker _picker = ImagePicker();

  Future<void> _openComplementSheet(Occurrence occ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final msgCtrl = TextEditingController();
    Uint8List? pickedBytes;
    String? pickedName;
    String? modalError;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.viewInsetsOf(modalCtx).bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Complementar informações',
                  style: Theme.of(modalCtx).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Envie detalhes extras ou uma nova fotografia para ajudar na triagem.',
                style: Theme.of(modalCtx).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: msgCtrl,
                autofocus: true,
                maxLines: 3,
                onChanged: (_) {
                  if (modalError != null) setModalState(() => modalError = null);
                },
                decoration: InputDecoration(
                  labelText: 'Informação complementar',
                  hintText: 'Ex.: A tampa está trincada no canto direito...',
                  errorText: modalError,
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  try {
                    final file = await _picker.pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 1400,
                    );
                    if (file != null) {
                      final bytes = await file.readAsBytes();
                      setModalState(() {
                        pickedBytes = bytes;
                        pickedName = file.name;
                        modalError = null;
                      });
                    }
                  } catch (_) {
                    setModalState(() {
                      pickedName = 'Foto complementar anexada';
                      modalError = null;
                    });
                  }
                },
                icon: const Icon(LucideIcons.imagePlus, size: 17),
                label: Text(pickedName ?? 'Anexar nova fotografia (opcional)'),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () {
                  if (msgCtrl.text.trim().isEmpty && pickedName == null) {
                    setModalState(
                      () => modalError =
                          'Escreva uma observação ou anexe uma foto antes de enviar.',
                    );
                    return;
                  }
                  Navigator.of(modalCtx).pop(true);
                },
                child: const Text('Enviar complemento'),
              ),
            ],
          ),
        ),
      ),
    );

    final text = msgCtrl.text.trim();
    msgCtrl.dispose();
    if (confirmed != true || !mounted) return;

    final res = await ref.read(zelaRepositoryProvider).addCitizenComplement(
          occurrenceId: occ.id,
          message: text.isNotEmpty ? text : 'Nova fotografia complementar anexada.',
          attachment: pickedName != null
              ? MediaAttachment(
                  id: const Uuid().v4(),
                  label: pickedName!,
                  bytes: pickedBytes,
                  createdAt: DateTime.now(),
                )
              : null,
        );
    if (!mounted) return;
    if (res is AppSuccess<void>) {
      await HapticFeedback.mediumImpact();
      if (!mounted) return;
      ref.read(dataRevisionProvider.notifier).bump();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Complemento registrado no protocolo.')),
      );
    }
  }

  Future<void> _openEvaluationSheet(Occurrence occ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final commentCtrl = TextEditingController();
    var resolved = true;
    var rating = 5;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.viewInsetsOf(modalCtx).bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Avaliar atendimento',
                  style: Theme.of(modalCtx).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'O problema foi resolvido?',
                style: Theme.of(modalCtx).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    label: const Text('Sim, resolvido'),
                    selected: resolved,
                    onSelected: (_) => setModalState(() => resolved = true),
                  ),
                  ChoiceChip(
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    label: const Text('Não, continua'),
                    selected: !resolved,
                    onSelected: (_) => setModalState(() => resolved = false),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Nota do atendimento ($rating/5)',
                style: Theme.of(modalCtx).textTheme.titleSmall,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var star = 1; star <= 5; star++)
                    Semantics(
                      label: 'Nota $star de 5',
                      selected: rating == star,
                      excludeSemantics: true,
                      child: ChoiceChip(
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        label: Text('$star'),
                        selected: rating == star,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setModalState(() => rating = star);
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: commentCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: resolved
                      ? 'Comentário (opcional)'
                      : 'Descreva o que ainda falta resolver',
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () => Navigator.of(modalCtx).pop(true),
                child: Text(
                  resolved
                      ? 'Enviar avaliação'
                      : 'Solicitar nova verificação',
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final comment = commentCtrl.text.trim();
    commentCtrl.dispose();
    if (confirmed != true || !mounted) return;

    await ref.read(zelaRepositoryProvider).submitFeedback(
          occurrenceId: occ.id,
          problemResolved: resolved,
          rating: rating,
          comment: comment,
        );
    if (!mounted) return;
    await HapticFeedback.mediumImpact();
    if (!mounted) return;
    ref.read(dataRevisionProvider.notifier).bump();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          resolved
              ? 'Obrigado pela sua avaliação!'
              : 'Solicitação reaberta para nova verificação.',
        ),
      ),
    );
  }

  Future<void> _openReopenDialog(Occurrence occ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final ctrl = TextEditingController();
    String? errorText;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dCtx, setDialogState) => AlertDialog(
          title: const Text('Informar que o problema continua'),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            maxLines: 3,
            onChanged: (_) {
              if (errorText != null) setDialogState(() => errorText = null);
            },
            decoration: InputDecoration(
              labelText: 'Motivo da contestação',
              hintText: 'Explique o que voltou a acontecer no local',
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
                        'Descreva brevemente o motivo (mínimo 5 caracteres).',
                  );
                  return;
                }
                Navigator.of(dCtx).pop(true);
              },
              child: const Text('Reabrir ocorrência'),
            ),
          ],
        ),
      ),
    );
    final reason = ctrl.text.trim();
    ctrl.dispose();
    if (ok == true && reason.isNotEmpty && mounted) {
      await ref.read(zelaRepositoryProvider).reopenOccurrence(
            occurrenceId: occ.id,
            reason: reason,
          );
      if (!mounted) return;
      await HapticFeedback.mediumImpact();
      ref.read(dataRevisionProvider.notifier).bump();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ocorrência reaberta para nova verificação.'),
        ),
      );
    }
  }

  Future<void> _openReportAbuseDialog(Occurrence occ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    var reason = 'Dados pessoais ou placa visível';
    final detailsCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dCtx, setDialogState) => AlertDialog(
          title: const Text('Sinalizar conteúdo inadequado'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: reason,
                items: const [
                  DropdownMenuItem(
                    value: 'Dados pessoais ou placa visível',
                    child: Text('Dados pessoais ou placa visível'),
                  ),
                  DropdownMenuItem(
                    value: 'Imagem ilegível ou fora de contexto',
                    child: Text('Imagem ilegível ou fora de contexto'),
                  ),
                  DropdownMenuItem(
                    value: 'Spam ou uso indevido',
                    child: Text('Spam ou uso indevido'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => reason = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: detailsCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Observação (opcional)',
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
              onPressed: () => Navigator.of(dCtx).pop(true),
              child: const Text('Enviar sinalização'),
            ),
          ],
        ),
      ),
    );
    final details = detailsCtrl.text.trim();
    detailsCtrl.dispose();
    if (ok == true && mounted) {
      await ref.read(zelaRepositoryProvider).reportAbuse(
            occurrenceId: occ.id,
            reason: reason,
            details: details,
          );
      if (!mounted) return;
      await HapticFeedback.lightImpact();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sinalização enviada para moderação.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    final allAsync = ref.watch(allOccurrencesProvider);
    final session = ref.watch(sessionProvider).asData?.value;
    final muni = ref.watch(activeMunicipalityProvider).asData?.value;
    final categories =
        ref.watch(categoriesProvider).asData?.value ?? ItaperunaSeed.categories;
    final departments =
        ref.watch(departmentsProvider).asData?.value ?? ItaperunaSeed.departments;
    final neighborhoods = ref.watch(neighborhoodsProvider).asData?.value ??
        ItaperunaSeed.neighborhoods;

    return Title(
      title: 'Detalhes do protocolo • ZelaCidade',
      color: primary,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Detalhes do protocolo'),
          actions: [
            if (allAsync.asData?.value != null)
              Builder(
                builder: (ctx) {
                  final match = allAsync.asData!.value.cast<Occurrence?>().firstWhere(
                        (o) => o?.id == widget.occurrenceId,
                        orElse: () => null,
                      );
                  if (match == null) return const SizedBox.shrink();
                  return IconButton(
                    tooltip: 'Compartilhar protocolo',
                    icon: const Icon(LucideIcons.share2, size: 20),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: match.protocol));
                      if (!ctx.mounted) return;
                      await HapticFeedback.lightImpact();
                      if (!ctx.mounted) return;
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Protocolo ${match.protocol} copiado para compartilhar.',
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
          ],
        ),
        body: allAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: AppSkeletonList(itemCount: 3),
          ),
          error: (_, _) => AppErrorView(
            message: 'Não foi possível carregar este protocolo.',
            onRetry: () => ref.read(dataRevisionProvider.notifier).bump(),
          ),
          data: (list) {
            final occ = list.cast<Occurrence?>().firstWhere(
                  (o) => o?.id == widget.occurrenceId,
                  orElse: () => null,
                );
            if (occ == null) {
              return AppEmptyState(
                title: 'Protocolo não encontrado',
                subtitle:
                    'Ele pode estar restrito ao solicitante ou ter sido removido pela moderação.',
                actionLabel: 'Voltar ao início',
                onAction: () => context.go('/home'),
              );
            }

            final isOwner = session != null && session.id == occ.citizenId;
            final cat = categories.firstWhere(
              (c) => c.id == occ.categoryId,
              orElse: () => categories.first,
            );
            final dept = departments.cast<Department?>().firstWhere(
                  (d) => d?.id == occ.departmentId,
                  orElse: () => null,
                );
            final nb = neighborhoods.firstWhere(
              (n) => n.id == occ.neighborhoodId,
              orElse: () => neighborhoods.first,
            );

            return Scrollbar(
              child: SingleChildScrollView(
                padding: edgeToEdgeScrollPadding(
                  context,
                  horizontal: 16,
                  top: 8,
                  extraBottom: 32,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 700),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Pílula de Protocolo (#E3F2FD) + Status badge
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            AppPressable(
                              minSize: 48,
                              borderRadius: 99,
                              semanticLabel:
                                  'Copiar protocolo ${occ.protocol}',
                              onTap: () async {
                                await Clipboard.setData(
                                  ClipboardData(text: occ.protocol),
                                );
                                if (!context.mounted) return;
                                await HapticFeedback.selectionClick();
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Protocolo ${occ.protocol} copiado.',
                                      ),
                                    ),
                                  );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.primarySoft,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        color: primary,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        occ.protocol,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelLarge
                                            ?.tabular
                                            .copyWith(color: primary),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      LucideIcons.copy,
                                      size: 13,
                                      color: primary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            OccurrenceStatusBadge(status: occ.status),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Título em destaque + Localização
                        Semantics(
                          header: true,
                          child: Text(
                            occ.title,
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(LucideIcons.mapPin, size: 15, color: primary),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                isOwner ? occ.normalizedAddress : nb.name,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(color: tokens.textSecondary),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Fotografia principal grande 16:9 arredondada (ampliável ao toque)
                        if (occ.attachments.isNotEmpty) ...[
                          AppAttachmentPreview(
                            attachment: occ.attachments.first,
                            aspectRatio: 16 / 9,
                            borderRadius: 20,
                            expandable: true,
                          ),
                          const SizedBox(height: 18),
                        ],
                        // Comparativo visual Antes e Depois quando houver evidência de campo
                        Builder(
                          builder: (context) {
                            final workOrders = ref
                                    .watch(workOrdersProvider)
                                    .asData
                                    ?.value ??
                                const <WorkOrder>[];
                            final matchedWo =
                                workOrders.cast<WorkOrder?>().firstWhere(
                                      (w) => w?.occurrenceId == occ.id,
                                      orElse: () => null,
                                    );
                            if (matchedWo == null ||
                                (matchedWo.evidences.isEmpty &&
                                    (matchedWo.completionNotes ?? '')
                                        .isEmpty &&
                                    (matchedWo.materialsUsed ?? '').isEmpty)) {
                              return const SizedBox.shrink();
                            }
                            final afterPhoto = matchedWo.evidences.isNotEmpty
                                ? matchedWo.evidences.last
                                : null;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 18),
                              child: AppCard(
                                backgroundColor: tokens.successBg,
                                borderColor: tokens.success.withValues(alpha: 0.35),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Icon(
                                          LucideIcons.circleCheck,
                                          size: 18,
                                          color: tokens.success,
                                        ),
                                        Semantics(
                                          header: true,
                                          child: Text(
                                            'Evidência de campo (${matchedWo.osNumber})',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.copyWith(
                                                  color: tokens.success,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (afterPhoto != null) ...[
                                      const SizedBox(height: 12),
                                      if (occ.attachments.isNotEmpty)
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Antes',
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .labelSmall,
                                                  ),
                                                  const SizedBox(height: 4),
                                                  AppAttachmentPreview(
                                                    attachment:
                                                        occ.attachments.first,
                                                    aspectRatio: 4 / 3,
                                                    borderRadius: 12,
                                                    expandable: true,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Depois',
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .labelSmall
                                                        ?.copyWith(
                                                          color: tokens.success,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  AppAttachmentPreview(
                                                    attachment: afterPhoto,
                                                    aspectRatio: 4 / 3,
                                                    borderRadius: 12,
                                                    expandable: true,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        )
                                      else
                                        AppAttachmentPreview(
                                          attachment: afterPhoto,
                                          aspectRatio: 16 / 9,
                                          borderRadius: 14,
                                          expandable: true,
                                        ),
                                    ],
                                    if ((matchedWo.completionNotes ?? '')
                                        .isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      Text(
                                        matchedWo.completionNotes!,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                    if ((matchedWo.materialsUsed ?? '')
                                        .isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'Materiais aplicados: ${matchedWo.materialsUsed}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),

                        // Barra de progresso 5 marcos com checkmarks + Histórico
                        OccurrenceTimelineView(
                          currentStatus: occ.status,
                          history: occ.history,
                          showInternalNotes: false, // RN008 estrito
                        ),
                        const SizedBox(height: 18),

                        // Detalhes da solicitação (Data da solicitação, Última atualização e Relato)
                        AppCard(
                          elevated: true,
                          radius: 18,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Detalhes da solicitação',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 14),
                              _DetailMetaRow(
                                icon: LucideIcons.calendar,
                                label: 'Data da solicitação',
                                value: AppFormatters.dotDateTime(occ.createdAt),
                              ),
                              const SizedBox(height: 12),
                              _DetailMetaRow(
                                icon: LucideIcons.fileClock,
                                label: 'Última atualização',
                                value: AppFormatters.smartUpdatedAt(
                                  occ.updatedAt,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _DetailMetaRow(
                                icon: cat.iconData,
                                label: 'Categoria e setor',
                                value: dept != null
                                    ? '${cat.name} · ${dept.acronym}'
                                    : cat.name,
                              ),
                              const Divider(height: 22),
                              Text(
                                occ.description,
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: tokens.textPrimary,
                                    ),
                              ),
                              if (isOwner &&
                                  (occ.referencePoint ?? '').isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Referência: ${occ.referencePoint}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                              const SizedBox(height: 10),
                              PriorityBadge(priority: occ.priority),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // CTAs principais em Pílula larga (Apoiar, Avaliar ou Reabrir/Complementar de forma clara)
                        if (isOwner &&
                            occ.status == OccurrenceStatus.resolved &&
                            occ.feedback == null) ...[
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(double.infinity, 52),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () => _openEvaluationSheet(occ),
                            icon: const Icon(LucideIcons.sparkles, size: 18),
                            label: const Text('Avaliar atendimento'),
                          ),
                          const SizedBox(height: 10),
                        ],
                        if (!occ.status.isTerminal)
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(double.infinity, 52),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () async {
                              if (session == null) {
                                await context.push(
                                  '/auth?mode=login&from=/occurrences/${occ.id}',
                                );
                                return;
                              }
                              await ref
                                  .read(zelaRepositoryProvider)
                                  .toggleSupport(occ.id);
                              if (!mounted) return;
                              await HapticFeedback.lightImpact();
                              ref.read(dataRevisionProvider.notifier).bump();
                            },
                            icon: const Icon(LucideIcons.thumbsUp, size: 18),
                            label: Text(
                              occ.supportedByCurrentUser
                                  ? 'Apoiado (${AppFormatters.integer(occ.supportCount)})'
                                  : 'Apoiar (${AppFormatters.integer(occ.supportCount)})',
                            ),
                          ),
                        const SizedBox(height: 10),
                        Builder(
                          builder: (context) {
                            final isFollowing = ref
                                .watch(followedOccurrencesProvider)
                                .contains(occ.id);
                            return Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(48, 48),
                                      shape: const StadiumBorder(),
                                    ),
                                    onPressed: () async {
                                      final res = await ref
                                          .read(zelaRepositoryProvider)
                                          .toggleFollowOccurrence(occ.id);
                                      if (!context.mounted) return;
                                      ref
                                          .read(dataRevisionProvider.notifier)
                                          .bump();
                                      final followingNow =
                                          res is AppSuccess<bool> && res.value;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            followingNow
                                                ? 'Você está seguindo atualizações de ${occ.protocol}.'
                                                : 'Notificações de ${occ.protocol} desativadas.',
                                          ),
                                        ),
                                      );
                                    },
                                    icon: Icon(
                                      isFollowing
                                          ? LucideIcons.bellRing
                                          : LucideIcons.bell,
                                      size: 16,
                                    ),
                                    label: Text(
                                      isFollowing ? 'Seguindo' : 'Seguir',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(48, 48),
                                      shape: const StadiumBorder(),
                                    ),
                                    onPressed: () async {
                                      final text =
                                          '${occ.protocol} • ${occ.title}\nBairro: ${nb.name} • Status: ${occ.status.label}\nAcompanhe no ZelaCidade: https://zelacidade-three.vercel.app';
                                      await Clipboard.setData(
                                        ClipboardData(text: text),
                                      );
                                      if (!context.mounted) return;
                                      await HapticFeedback.selectionClick();
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Resumo copiado para compartilhar no WhatsApp.',
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      LucideIcons.share2,
                                      size: 16,
                                    ),
                                    label: const Text('Compartilhar'),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        if (occ.status.isTerminal) ...[
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: tokens.surfaceElevated,
                              foregroundColor: tokens.textPrimary,
                              minimumSize: const Size(double.infinity, 50),
                              side: BorderSide(
                                color: tokens.borderSubtle,
                                width: 1.2,
                              ),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () => _openReopenDialog(occ),
                            icon: const Icon(LucideIcons.refreshCw, size: 17),
                            label: const Text('O problema continua · Reabrir'),
                          ),
                        ] else if (isOwner) ...[
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: tokens.surfaceElevated,
                              foregroundColor: tokens.textPrimary,
                              minimumSize: const Size(double.infinity, 50),
                              side: BorderSide(
                                color: tokens.borderSubtle,
                                width: 1.2,
                              ),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () => _openComplementSheet(occ),
                            icon: const Icon(LucideIcons.imagePlus, size: 17),
                            label: const Text('Complementar informações'),
                          ),
                        ],

                        if (occ.attachments.length > 1) ...[
                          const SizedBox(height: 18),
                          Text(
                            'Evidências adicionais',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 260,
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              childAspectRatio: 1.45,
                            ),
                            itemCount: occ.attachments.length - 1,
                            itemBuilder: (context, index) =>
                                AppAttachmentPreview(
                              attachment: occ.attachments[index + 1],
                              expandable: true,
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        Text(
                          'Localização no mapa',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        ZelaMapCanvas(
                          centerLat: isOwner
                              ? occ.exactLatitude
                              : occ.publicLatitude,
                          centerLng: isOwner
                              ? occ.exactLongitude
                              : occ.publicLongitude,
                          selectedPin: LatLng(
                            isOwner ? occ.exactLatitude : occ.publicLatitude,
                            isOwner ? occ.exactLongitude : occ.publicLongitude,
                          ),
                          usePublicCoordinates: !isOwner,
                          height: 190,
                          interactive: false,
                        ),
                        if (occ.citizenVisibleComments.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          Text(
                            'Comunicações e atualizações',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          for (final comment in occ.citizenVisibleComments) ...[
                            AppCard(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 2,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        '${comment.authorName} • ${comment.authorRole}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium,
                                      ),
                                      Text(
                                        AppFormatters.dateTime(
                                          comment.createdAt,
                                        ),
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.tabular,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(comment.body),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ],
                        if (isOwner) ...[
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => _openComplementSheet(occ),
                                icon: const Icon(
                                  LucideIcons.imagePlus,
                                  size: 17,
                                ),
                                label: const Text('Complementar informações'),
                              ),
                              if (occ.status == OccurrenceStatus.resolved)
                                FilledButton.icon(
                                  onPressed: () => _openEvaluationSheet(occ),
                                  icon: const Icon(
                                    LucideIcons.sparkles,
                                    size: 17,
                                  ),
                                  label: Text(
                                    occ.feedback != null
                                        ? 'Avaliação enviada (${occ.feedback!.rating}/5)'
                                        : 'Avaliar atendimento',
                                  ),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 16),
                        if (muni != null) InstitutionalBanner(municipality: muni),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => _openReportAbuseDialog(occ),
                            icon: const Icon(LucideIcons.flag, size: 16),
                            label: const Text('Sinalizar conteúdo inadequado'),
                          ),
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

class _DetailMetaRow extends StatelessWidget {
  const _DetailMetaRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 18, color: tokens.textSecondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: Theme.of(context).textTheme.titleSmall?.tabular.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
