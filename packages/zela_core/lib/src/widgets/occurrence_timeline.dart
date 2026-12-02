import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/domain_models.dart';
import '../models/enums.dart';
import '../theme/app_brand_tokens.dart';
import '../theme/app_typography.dart';
import '../utils/formatters.dart';

/// Barra de progresso em 5 marcos amigáveis + histórico cronológico completo (Seção 4.8).
class OccurrenceTimelineView extends StatelessWidget {
  const OccurrenceTimelineView({
    super.key,
    required this.currentStatus,
    required this.history,
    this.showInternalNotes = false,
  });

  final OccurrenceStatus currentStatus;
  final List<OccurrenceStatusEvent> history;
  final bool showInternalNotes;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    final activeStep = currentStatus.milestone.stepIndex;
    final reachedColor = currentStatus == OccurrenceStatus.closedWithoutExecution
        ? tokens.warning
        : primary;
    final inactiveTrack = tokens.borderSubtle;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 5 Marcos conectados (horizontal até 1.5x; vertical adaptado em escalas >= 1.55x para evitar clipping/overflow)
        if (textScale >= 1.55)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final milestone in CitizenMilestone.values) ...[
                Semantics(
                  label:
                      'Etapa ${milestone.stepIndex + 1} de 5: ${milestone.label}, ${milestone.stepIndex < activeStep ? 'concluída' : milestone.stepIndex == activeStep ? 'atual' : 'pendente'}',
                  child: ExcludeSemantics(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: milestone.stepIndex <= activeStep
                                  ? reachedColor
                                  : tokens.surfaceMuted,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: milestone.stepIndex <= activeStep
                                    ? reachedColor
                                    : inactiveTrack,
                                width: 1.5,
                              ),
                            ),
                            child: milestone.stepIndex <= activeStep
                                ? Icon(
                                    LucideIcons.check,
                                    size: 13,
                                    color: onPrimary,
                                  )
                                : null,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              milestone.label,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    color: milestone.stepIndex <= activeStep
                                        ? tokens.textPrimary
                                        : tokens.textSecondary,
                                    fontWeight: milestone.stepIndex == activeStep
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final milestone in CitizenMilestone.values) ...[
                Expanded(
                  child: Semantics(
                    label:
                        'Etapa ${milestone.stepIndex + 1} de 5: ${milestone.label}, ${milestone.stepIndex < activeStep ? 'concluída' : milestone.stepIndex == activeStep ? 'atual' : 'pendente'}',
                    child: ExcludeSemantics(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            height: 28,
                            child: Row(
                              children: [
                                Expanded(
                                  child: milestone.stepIndex == 0
                                      ? const SizedBox.shrink()
                                      : Container(
                                          height: 3,
                                          color: milestone.stepIndex <= activeStep
                                              ? reachedColor
                                              : inactiveTrack,
                                        ),
                                ),
                                Container(
                                  width: milestone.stepIndex == activeStep
                                      ? 28
                                      : 24,
                                  height: milestone.stepIndex == activeStep
                                      ? 28
                                      : 24,
                                  decoration: BoxDecoration(
                                    color: milestone.stepIndex <= activeStep
                                        ? reachedColor
                                        : tokens.surfaceMuted,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: milestone.stepIndex <= activeStep
                                          ? reachedColor
                                          : inactiveTrack,
                                      width: 1.5,
                                    ),
                                    boxShadow:
                                        milestone.stepIndex == activeStep
                                            ? [
                                                BoxShadow(
                                                  color: reachedColor
                                                      .withValues(alpha: 0.25),
                                                  blurRadius: 0,
                                                  spreadRadius: 4,
                                                ),
                                              ]
                                            : null,
                                  ),
                                  child: milestone.stepIndex <= activeStep
                                      ? Icon(
                                          LucideIcons.check,
                                          size: 13,
                                          color: onPrimary,
                                        )
                                      : null,
                                ),
                                Expanded(
                                  child: milestone == CitizenMilestone.concluded
                                      ? const SizedBox.shrink()
                                      : Container(
                                          height: 3,
                                          color: milestone.stepIndex < activeStep
                                              ? reachedColor
                                              : inactiveTrack,
                                        ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            milestone.label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  fontSize: 10.5,
                                  color: milestone.stepIndex <= activeStep
                                      ? tokens.textPrimary
                                      : tokens.textSecondary,
                                  fontWeight: milestone.stepIndex == activeStep
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        const SizedBox(height: 16),
        for (var i = history.length - 1; i >= 0; i--)
          _TimelineItem(
            event: history[i],
            isLatest: i == history.length - 1,
            isLast: i == 0,
            showInternalNotes: showInternalNotes,
          ),
      ],
    );
  }
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({
    required this.event,
    required this.isLatest,
    required this.isLast,
    required this.showInternalNotes,
  });

  final OccurrenceStatusEvent event;
  final bool isLatest;
  final bool isLast;
  final bool showInternalNotes;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    final dotColor = isLatest ? primary : tokens.textMuted;

    return MergeSemantics(
      child: IntrinsicHeight(
        child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: isLatest ? tokens.primarySoft : tokens.surfaceMuted,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: dotColor,
                      width: isLatest ? 1.8 : 1,
                    ),
                  ),
                  child: Icon(
                    isLatest ? event.toStatus.icon : LucideIcons.check,
                    size: 12,
                    color: dotColor,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      color: tokens.borderSubtle,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        event.toStatus.label,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        AppFormatters.dateTime(event.createdAt),
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.tabular
                            .copyWith(color: tokens.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    event.publicNote,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: tokens.textPrimary,
                        ),
                  ),
                  if (showInternalNotes &&
                      (event.internalReason ?? '').isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: tokens.warningBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Justificativa interna: ${event.internalReason}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: tokens.warning,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ],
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
