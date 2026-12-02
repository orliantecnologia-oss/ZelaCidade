import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/domain_models.dart';
import '../models/enums.dart';
import '../theme/app_brand_tokens.dart';

/// Badge acessível multi-sinal (Ícone + Rótulo + Cor Tonal) para Status da Ocorrência.
class OccurrenceStatusBadge extends StatelessWidget {
  const OccurrenceStatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  final OccurrenceStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final (Color fg, Color bg) = switch (status) {
      OccurrenceStatus.resolved => (tokens.success, tokens.successBg),
      OccurrenceStatus.closedWithoutExecution ||
      OccurrenceStatus.suspended =>
        (tokens.danger, tokens.dangerBg),
      OccurrenceStatus.awaitingInfo ||
      OccurrenceStatus.possibleDuplicate ||
      OccurrenceStatus.reopened =>
        (tokens.warning, tokens.warningBg),
      _ => (tokens.info, tokens.infoBg),
    };

    return Semantics(
      label: 'Status: ${status.label}',
      child: ExcludeSemantics(
        child: _TonalBadge(
          icon: status.icon,
          label: status.label,
          foreground: fg,
          background: bg,
          compact: compact,
        ),
      ),
    );
  }
}

/// Badge multi-sinal para Prioridade (Crítica, Alta, Média, Baixa).
class PriorityBadge extends StatelessWidget {
  const PriorityBadge({
    super.key,
    required this.priority,
    this.compact = true,
  });

  final OccurrencePriority priority;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final (Color fg, Color bg) = switch (priority) {
      OccurrencePriority.critical => (tokens.danger, tokens.dangerBg),
      OccurrencePriority.high => (tokens.warning, tokens.warningBg),
      OccurrencePriority.medium => (tokens.info, tokens.infoBg),
      OccurrencePriority.low => (tokens.success, tokens.successBg),
    };

    return Semantics(
      label: 'Prioridade: ${priority.label}',
      child: ExcludeSemantics(
        child: _TonalBadge(
          icon: priority.icon,
          label: priority.label,
          foreground: fg,
          background: bg,
          compact: compact,
        ),
      ),
    );
  }
}

/// Badge multi-sinal para Ordens de Serviço (Seção 10).
class WorkOrderStatusBadge extends StatelessWidget {
  const WorkOrderStatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  final WorkOrderStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final (Color fg, Color bg) = switch (status) {
      WorkOrderStatus.validated ||
      WorkOrderStatus.completedByTeam =>
        (tokens.success, tokens.successBg),
      WorkOrderStatus.impeded ||
      WorkOrderStatus.cancelled =>
        (tokens.danger, tokens.dangerBg),
      WorkOrderStatus.paused ||
      WorkOrderStatus.awaitingValidation ||
      WorkOrderStatus.awaitingAssignment =>
        (tokens.warning, tokens.warningBg),
      _ => (tokens.info, tokens.infoBg),
    };

    return Semantics(
      label: 'Status da ordem de serviço: ${status.label}',
      child: ExcludeSemantics(
        child: _TonalBadge(
          icon: status.icon,
          label: status.label,
          foreground: fg,
          background: bg,
          compact: compact,
        ),
      ),
    );
  }
}

class _TonalBadge extends StatelessWidget {
  const _TonalBadge({
    required this.icon,
    required this.label,
    required this.foreground,
    required this.background,
    required this.compact,
  });

  final IconData icon;
  final String label;
  final Color foreground;
  final Color background;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: foreground.withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 13 : 15, color: foreground),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Banner institucional que aplica estritamente as Regras RN020–RN023 (Seção 1.5).
class InstitutionalBanner extends StatelessWidget {
  const InstitutionalBanner({
    super.key,
    required this.municipality,
    this.showEmergencyNotice = false,
  });

  final Municipality municipality;
  final bool showEmergencyNotice;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isOfficial =
        municipality.institutionalMode == TenantInstitutionalMode.officialPartner;
    final accent = isOfficial ? tokens.success : tokens.info;
    final bg = isOfficial ? tokens.successBg : tokens.civicTint;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isOfficial ? LucideIcons.shieldCheck : LucideIcons.building2,
                size: 16,
                color: accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  municipality.institutionalMode.shortBadge,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            municipality.institutionalDisclaimer,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: tokens.textPrimary,
                ),
          ),
          if (showEmergencyNotice) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: tokens.warningBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: tokens.warning.withValues(alpha: 0.28),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    LucideIcons.triangleAlert,
                    size: 16,
                    color: tokens.warning,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      municipality.emergencyNotice,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
