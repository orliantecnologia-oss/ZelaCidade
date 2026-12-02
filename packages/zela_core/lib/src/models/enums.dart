import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Modo institucional do município (Seção 1.5, 24 e RN020-RN022).
enum TenantInstitutionalMode {
  independent(
    wireName: 'independent',
    shortBadge: 'Plataforma Cidadã Independente',
    description:
        'Operação independente sem convênio municipal ativo. Os registros geram protocolo da plataforma e não constituem protocolo oficial da prefeitura.',
  ),
  communityPartner(
    wireName: 'community_partner',
    shortBadge: 'Parceria Comunitária Local',
    description:
        'Operação apoiada por associação ou rede comunitária local com encaminhamento organizado aos órgãos competentes.',
  ),
  officialPartner(
    wireName: 'official_partner',
    shortBadge: 'Canal Oficial Integrado',
    description:
        'Canal integrado formalmente à Prefeitura Municipal com encaminhamento direto às secretarias participantes.',
  );

  const TenantInstitutionalMode({
    required this.wireName,
    required this.shortBadge,
    required this.description,
  });

  final String wireName;
  final String shortBadge;
  final String description;

  static TenantInstitutionalMode fromWire(String? raw) {
    for (final item in values) {
      if (item.wireName == raw) return item;
    }
    return TenantInstitutionalMode.independent;
  }
}

/// Papéis RBAC do ecossistema (Seção 3).
enum UserRole {
  citizen('citizen', 'Cidadão'),
  visitor('visitor', 'Visitante'),
  triageAgent('triage_agent', 'Atendente / Triagem'),
  sectorManager('sector_manager', 'Gestor de Setor'),
  fieldTeam('field_team', 'Equipe Operacional'),
  institutionalAdmin('institutional_admin', 'Administrador Institucional'),
  platformAdmin('platform_admin', 'Administrador da Plataforma');

  const UserRole(this.wireName, this.label);

  final String wireName;
  final String label;

  bool get isStaff =>
      this == triageAgent ||
      this == sectorManager ||
      this == fieldTeam ||
      this == institutionalAdmin ||
      this == platformAdmin;

  static UserRole fromWire(String? raw) {
    for (final role in values) {
      if (role.wireName == raw) return role;
    }
    return UserRole.citizen;
  }
}

/// Marcos simplificados de linha do tempo exibidos ao cidadão (Seção 4.8 + UX).
enum CitizenMilestone {
  received(0, 'Recebida'),
  triage(1, 'Em análise'),
  forwarded(2, 'Encaminhada'),
  inExecution(3, 'Em campo'),
  concluded(4, 'Finalizada');

  const CitizenMilestone(this.stepIndex, this.label);

  final int stepIndex;
  final String label;
}

/// Todos os 13 status internos de ocorrência previstos na Seção 4.8.
enum OccurrenceStatus {
  received(
    wireName: 'received',
    label: 'Recebida pela plataforma',
    citizenExplanation:
        'Seu relato foi gravado com protocolo único e aguarda conferência inicial.',
    milestone: CitizenMilestone.received,
    icon: LucideIcons.fileText,
  ),
  inTriage(
    wireName: 'in_triage',
    label: 'Em triagem',
    citizenExplanation:
        'A equipe de atendimento está conferindo fotos, categoria e localização.',
    milestone: CitizenMilestone.triage,
    icon: LucideIcons.search,
  ),
  awaitingInfo(
    wireName: 'awaiting_info',
    label: 'Aguardando informações',
    citizenExplanation:
        'Precisamos de um detalhe adicional ou foto complementar sua para avançar.',
    milestone: CitizenMilestone.triage,
    icon: LucideIcons.circleHelp,
  ),
  validated(
    wireName: 'validated',
    label: 'Validada',
    citizenExplanation:
        'As informações foram conferidas e estão prontas para encaminhamento.',
    milestone: CitizenMilestone.triage,
    icon: LucideIcons.shieldCheck,
  ),
  possibleDuplicate(
    wireName: 'possible_duplicate',
    label: 'Possível duplicidade',
    citizenExplanation:
        'Identificamos um protocolo anterior próximo para o mesmo problema; o histórico está preservado.',
    milestone: CitizenMilestone.triage,
    icon: LucideIcons.layers,
  ),
  forwarded(
    wireName: 'forwarded',
    label: 'Encaminhada ao responsável',
    citizenExplanation:
        'A demanda foi direcionada para o setor técnico competente.',
    milestone: CitizenMilestone.forwarded,
    icon: LucideIcons.send,
  ),
  inAnalysis(
    wireName: 'in_analysis',
    label: 'Em análise',
    citizenExplanation:
        'O setor responsável está avaliando viabilidade e ordem de serviço.',
    milestone: CitizenMilestone.forwarded,
    icon: LucideIcons.compass,
  ),
  scheduled(
    wireName: 'scheduled',
    label: 'Programada',
    citizenExplanation:
        'Serviço incluído na agenda operacional de atendimento.',
    milestone: CitizenMilestone.forwarded,
    icon: LucideIcons.clock,
  ),
  inExecution(
    wireName: 'in_execution',
    label: 'Em execução',
    citizenExplanation:
        'Uma equipe operacional está atuando ou em deslocamento para esta demanda.',
    milestone: CitizenMilestone.inExecution,
    icon: LucideIcons.wrench,
  ),
  suspended(
    wireName: 'suspended',
    label: 'Suspensa ou impedida',
    citizenExplanation:
        'O atendimento encontrou um impedimento operacional temporário informado pela equipe.',
    milestone: CitizenMilestone.inExecution,
    icon: LucideIcons.triangleAlert,
  ),
  resolved(
    wireName: 'resolved',
    label: 'Resolvida',
    citizenExplanation:
        'Serviço concluído e validado com registro de evidência. Você pode avaliar ou informar se persistir.',
    milestone: CitizenMilestone.concluded,
    icon: LucideIcons.circleCheck,
  ),
  closedWithoutExecution(
    wireName: 'closed_without_execution',
    label: 'Encerrada sem execução',
    citizenExplanation:
        'Solicitação encerrada com justificativa formal registrada no histórico.',
    milestone: CitizenMilestone.concluded,
    icon: LucideIcons.flag,
  ),
  reopened(
    wireName: 'reopened',
    label: 'Reaberta',
    citizenExplanation:
        'Ocorrência reaberta para nova verificação preservando todo o histórico anterior.',
    milestone: CitizenMilestone.triage,
    icon: LucideIcons.refreshCw,
  );

  const OccurrenceStatus({
    required this.wireName,
    required this.label,
    required this.citizenExplanation,
    required this.milestone,
    required this.icon,
  });

  final String wireName;
  final String label;
  final String citizenExplanation;
  final CitizenMilestone milestone;
  final IconData icon;

  bool get isTerminal =>
      this == resolved || this == closedWithoutExecution;

  static OccurrenceStatus fromWire(String? raw) {
    for (final status in values) {
      if (status.wireName == raw) return status;
    }
    return OccurrenceStatus.received;
  }
}

/// Níveis de prioridade (Seção 7.9).
enum OccurrencePriority {
  critical('critical', 'Crítica', LucideIcons.shieldAlert),
  high('high', 'Alta', LucideIcons.triangleAlert),
  medium('medium', 'Média', LucideIcons.clock),
  low('low', 'Baixa', LucideIcons.check);

  const OccurrencePriority(this.wireName, this.label, this.icon);

  final String wireName;
  final String label;
  final IconData icon;

  static OccurrencePriority fromWire(String? raw) {
    for (final p in values) {
      if (p.wireName == raw) return p;
    }
    return OccurrencePriority.medium;
  }
}

/// Todos os 12 status da Ordem de Serviço previstos na Seção 10.
enum WorkOrderStatus {
  open('open', 'Aberta', LucideIcons.clipboardList),
  awaitingAssignment('awaiting_assignment', 'Aguardando atribuição', LucideIcons.clock),
  assigned('assigned', 'Atribuída', LucideIcons.user),
  scheduled('scheduled', 'Programada', LucideIcons.clock),
  inTransit('in_transit', 'Em deslocamento', LucideIcons.navigation),
  inExecution('in_execution', 'Em execução', LucideIcons.wrench),
  paused('paused', 'Pausada', LucideIcons.clock),
  impeded('impeded', 'Impedida', LucideIcons.triangleAlert),
  completedByTeam('completed_by_team', 'Concluída pela equipe', LucideIcons.check),
  awaitingValidation('awaiting_validation', 'Aguardando validação', LucideIcons.shieldCheck),
  validated('validated', 'Validada', LucideIcons.circleCheck),
  cancelled('cancelled', 'Cancelada', LucideIcons.x);

  const WorkOrderStatus(this.wireName, this.label, this.icon);

  final String wireName;
  final String label;
  final IconData icon;

  bool get isDone => this == validated || this == cancelled;

  static WorkOrderStatus fromWire(String? raw) {
    for (final s in values) {
      if (s.wireName == raw) return s;
    }
    return WorkOrderStatus.open;
  }
}

/// Modos de filtro rápido para a tela Minhas Solicitações (Seção 4.6).
enum CitizenRequestFilter {
  all('Todas'),
  inProgress('Em andamento'),
  awaitingInfo('Aguardando informações'),
  resolved('Resolvidas'),
  closed('Encerradas'),
  reopened('Reabertas');

  const CitizenRequestFilter(this.label);
  final String label;

  bool matches(OccurrenceStatus status) {
    switch (this) {
      case CitizenRequestFilter.all:
        return true;
      case CitizenRequestFilter.inProgress:
        return !status.isTerminal &&
            status != OccurrenceStatus.awaitingInfo &&
            status != OccurrenceStatus.reopened;
      case CitizenRequestFilter.awaitingInfo:
        return status == OccurrenceStatus.awaitingInfo;
      case CitizenRequestFilter.resolved:
        return status == OccurrenceStatus.resolved;
      case CitizenRequestFilter.closed:
        return status == OccurrenceStatus.closedWithoutExecution;
      case CitizenRequestFilter.reopened:
        return status == OccurrenceStatus.reopened;
    }
  }
}
