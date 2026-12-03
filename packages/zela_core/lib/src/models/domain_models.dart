import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'enums.dart';

/// Falha tipada de domínio — mensagens sempre humanizadas para o usuário.
@immutable
class AppFailure {
  const AppFailure(this.message, {this.code});

  final String message;
  final String? code;
}

/// Padrão Result explícito (sem exceções não tratadas na UI).
sealed class AppResult<T> {
  const AppResult();
}

final class AppSuccess<T> extends AppResult<T> {
  const AppSuccess(this.value);
  final T value;
}

final class AppError<T> extends AppResult<T> {
  const AppError(this.failure);
  final AppFailure failure;
}

/// Município multi-tenant (Itaperuna-RJ inicialmente, pronto para expansão).
@immutable
class Municipality {
  const Municipality({
    required this.id,
    required this.slug,
    required this.name,
    required this.stateCode,
    required this.institutionalMode,
    required this.institutionalDisclaimer,
    required this.emergencyNotice,
    required this.centerLat,
    required this.centerLng,
    this.publicMapEnabled = true,
    this.communitySupportEnabled = true,
  });

  final String id;
  final String slug;
  final String name;
  final String stateCode;
  final TenantInstitutionalMode institutionalMode;
  final String institutionalDisclaimer;
  final String emergencyNotice;
  final double centerLat;
  final double centerLng;
  final bool publicMapEnabled;
  final bool communitySupportEnabled;

  String get displayCity => '$name • $stateCode';

  Municipality copyWith({
    TenantInstitutionalMode? institutionalMode,
    String? institutionalDisclaimer,
    bool? publicMapEnabled,
    bool? communitySupportEnabled,
  }) {
    return Municipality(
      id: id,
      slug: slug,
      name: name,
      stateCode: stateCode,
      institutionalMode: institutionalMode ?? this.institutionalMode,
      institutionalDisclaimer:
          institutionalDisclaimer ?? this.institutionalDisclaimer,
      emergencyNotice: emergencyNotice,
      centerLat: centerLat,
      centerLng: centerLng,
      publicMapEnabled: publicMapEnabled ?? this.publicMapEnabled,
      communitySupportEnabled:
          communitySupportEnabled ?? this.communitySupportEnabled,
    );
  }
}

/// Bairro do município.
@immutable
class Neighborhood {
  const Neighborhood({
    required this.id,
    required this.municipalityId,
    required this.name,
    required this.zone,
    required this.lat,
    required this.lng,
    this.isPilot = true,
  });

  final String id;
  final String municipalityId;
  final String name;
  final String zone;
  final double lat;
  final double lng;
  final bool isPilot;
}

/// Secretaria / Setor municipal ou operacional configurável.
@immutable
class Department {
  const Department({
    required this.id,
    required this.municipalityId,
    required this.name,
    required this.acronym,
    required this.description,
    required this.workingHours,
    required this.triageSlaHours,
    required this.updateSlaHours,
    this.isActive = true,
  });

  final String id;
  final String municipalityId;
  final String name;
  final String acronym;
  final String description;
  final String workingHours;
  final int triageSlaHours;
  final int updateSlaHours;
  final bool isActive;
}

/// Equipe operacional vinculada a um setor.
@immutable
class OperationalTeam {
  const OperationalTeam({
    required this.id,
    required this.municipalityId,
    required this.departmentId,
    required this.name,
    required this.leaderName,
    required this.serviceArea,
    required this.memberCount,
    this.isActive = true,
  });

  final String id;
  final String municipalityId;
  final String departmentId;
  final String name;
  final String leaderName;
  final String serviceArea;
  final int memberCount;
  final bool isActive;
}

/// Categoria configurável de ocorrência (Seção 5).
@immutable
class OccurrenceCategory {
  const OccurrenceCategory({
    required this.id,
    required this.municipalityId,
    required this.slug,
    required this.name,
    required this.description,
    required this.iconKey,
    required this.colorValue,
    required this.defaultDepartmentId,
    required this.defaultPriority,
    required this.triageSlaHours,
    required this.citizenGuidance,
    required this.subcategories,
    this.isPublicDefault = true,
    this.isActive = true,
  });

  final String id;
  final String municipalityId;
  final String slug;
  final String name;
  final String description;
  final String iconKey;
  final int colorValue;
  final String defaultDepartmentId;
  final OccurrencePriority defaultPriority;
  final int triageSlaHours;
  final String citizenGuidance;
  final List<OccurrenceSubcategory> subcategories;
  final bool isPublicDefault;
  final bool isActive;

  Color get color => Color(colorValue);

  IconData get iconData {
    switch (iconKey) {
      case 'construction':
        return LucideIcons.construction;
      case 'lightbulb':
        return LucideIcons.lightbulb;
      case 'trash_2':
        return LucideIcons.trash2;
      case 'droplets':
        return LucideIcons.droplets;
      case 'trees':
        return LucideIcons.trees;
      case 'traffic_cone':
        return LucideIcons.trafficCone;
      case 'landmark':
        return LucideIcons.landmark;
      case 'shield_alert':
        return LucideIcons.shieldAlert;
      default:
        return LucideIcons.layers;
    }
  }
}

@immutable
class OccurrenceSubcategory {
  const OccurrenceSubcategory({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.suggestedPriority,
    this.isActive = true,
  });

  final String id;
  final String categoryId;
  final String name;
  final OccurrencePriority suggestedPriority;
  final bool isActive;
}

/// Usuário autenticado na sessão atual.
@immutable
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.email,
    required this.role,
    required this.municipalityId,
    this.departmentId,
    this.teamId,
    this.phoneVerified = true,
    this.acceptedTermsAt,
  });

  final String id;
  final String fullName;
  final String phone;
  final String email;
  final UserRole role;
  final String municipalityId;
  final String? departmentId;
  final String? teamId;
  final bool phoneVerified;
  final DateTime? acceptedTermsAt;

  UserProfile copyWith({
    String? fullName,
    String? phone,
    String? email,
    bool? phoneVerified,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      role: role,
      municipalityId: municipalityId,
      departmentId: departmentId,
      teamId: teamId,
      phoneVerified: phoneVerified ?? this.phoneVerified,
      acceptedTermsAt: acceptedTermsAt,
    );
  }
}

/// Tipo de mídia anexada à ocorrência ou evidência de OS.
enum MediaAttachmentType { photo, video }

/// Fotografia/vídeo anexado à ocorrência ou evidência de OS.
@immutable
class MediaAttachment {
  const MediaAttachment({
    required this.id,
    required this.label,
    this.mediaType = MediaAttachmentType.photo,
    this.mimeType,
    this.sizeBytes,
    this.assetPath,
    this.networkUrl,
    this.bytes,
    this.stage = 'citizen',
    this.isPublic = true,
    required this.createdAt,
  });

  final String id;
  final String label;
  final MediaAttachmentType mediaType;
  final String? mimeType;
  final int? sizeBytes;
  final String? assetPath;
  final String? networkUrl;
  final Uint8List? bytes;
  final String stage; // citizen, before, during, after, impediment
  final bool isPublic;
  final DateTime createdAt;

  bool get isVideo =>
      mediaType == MediaAttachmentType.video ||
      (mimeType?.toLowerCase().startsWith('video/') ?? false);

  bool get isPhoto => !isVideo;

  int? get effectiveSizeBytes => sizeBytes ?? bytes?.length;

  String? get formattedSize {
    final total = effectiveSizeBytes;
    if (total == null || total <= 0) return null;
    if (total < 1024 * 1024) {
      final kb = (total / 1024).round();
      return '$kb KB';
    }
    final mb = (total / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',');
    return '$mb MB';
  }
}

/// Evento da linha do tempo cronológica da ocorrência (RN006).
@immutable
class OccurrenceStatusEvent {
  const OccurrenceStatusEvent({
    required this.id,
    required this.occurrenceId,
    required this.fromStatus,
    required this.toStatus,
    required this.actorName,
    required this.publicNote,
    this.internalReason,
    required this.createdAt,
  });

  final String id;
  final String occurrenceId;
  final OccurrenceStatus? fromStatus;
  final OccurrenceStatus toStatus;
  final String actorName;
  final String publicNote;
  final String? internalReason;
  final DateTime createdAt;
}

/// Comentário / nota — `isInternal == true` NUNCA é exibido ao cidadão (RN008).
@immutable
class OccurrenceComment {
  const OccurrenceComment({
    required this.id,
    required this.occurrenceId,
    required this.authorName,
    required this.authorRole,
    required this.body,
    required this.isInternal,
    required this.createdAt,
  });

  final String id;
  final String occurrenceId;
  final String authorName;
  final String authorRole;
  final String body;
  final bool isInternal;
  final DateTime createdAt;
}

/// Sugestão assistida por IA (Seção 12 / RN024 — sempre requer revisão humana).
@immutable
class AiTriageSuggestion {
  const AiTriageSuggestion({
    required this.suggestedCategoryId,
    required this.suggestedDepartmentId,
    required this.suggestedPriority,
    required this.confidenceScore,
    required this.rationale,
    this.humanDecision = 'pending',
  });

  final String suggestedCategoryId;
  final String suggestedDepartmentId;
  final OccurrencePriority suggestedPriority;
  final double confidenceScore;
  final String rationale;
  final String humanDecision;

  AiTriageSuggestion copyWith({String? humanDecision}) {
    return AiTriageSuggestion(
      suggestedCategoryId: suggestedCategoryId,
      suggestedDepartmentId: suggestedDepartmentId,
      suggestedPriority: suggestedPriority,
      confidenceScore: confidenceScore,
      rationale: rationale,
      humanDecision: humanDecision ?? this.humanDecision,
    );
  }
}

/// Entidade completa de Ocorrência (Admin e Dono enxergam tudo; Mapa Público só vê PublicOccurrenceView).
@immutable
class Occurrence {
  const Occurrence({
    required this.id,
    required this.municipalityId,
    required this.protocol,
    required this.clientRequestId,
    required this.citizenId,
    required this.citizenName,
    required this.citizenPhone,
    required this.categoryId,
    this.subcategoryId,
    this.departmentId,
    required this.neighborhoodId,
    required this.title,
    required this.description,
    required this.normalizedAddress,
    this.referencePoint,
    required this.exactLatitude,
    required this.exactLongitude,
    required this.publicLatitude,
    required this.publicLongitude,
    required this.status,
    required this.priority,
    this.priorityReason,
    required this.supportCount,
    this.supportedByCurrentUser = false,
    this.isPublic = true,
    this.moderationHidden = false,
    this.duplicateOfProtocol,
    this.rejectionReason,
    required this.attachments,
    required this.history,
    required this.comments,
    this.aiSuggestion,
    this.feedback,
    this.pendingSync = false,
    required this.slaDueAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String municipalityId;
  final String protocol;
  final String clientRequestId;
  final String citizenId;
  final String citizenName;
  final String citizenPhone;
  final String categoryId;
  final String? subcategoryId;
  final String? departmentId;
  final String neighborhoodId;
  final String title;
  final String description;
  final String normalizedAddress;
  final String? referencePoint;
  final double exactLatitude;
  final double exactLongitude;
  final double publicLatitude;
  final double publicLongitude;
  final OccurrenceStatus status;
  final OccurrencePriority priority;
  final String? priorityReason;
  final int supportCount;
  final bool supportedByCurrentUser;
  final bool isPublic;
  final bool moderationHidden;
  final String? duplicateOfProtocol;
  final String? rejectionReason;
  final List<MediaAttachment> attachments;
  final List<OccurrenceStatusEvent> history;
  final List<OccurrenceComment> comments;
  final AiTriageSuggestion? aiSuggestion;
  final CitizenFeedback? feedback;
  final bool pendingSync;
  final DateTime slaDueAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Comentários visíveis ao cidadão (RN008: bloqueia estritamente notas internas).
  List<OccurrenceComment> get citizenVisibleComments =>
      comments.where((c) => !c.isInternal).toList(growable: false);

  bool get isSlaOverdue => !status.isTerminal && DateTime.now().isAfter(slaDueAt);

  Occurrence copyWith({
    String? categoryId,
    String? subcategoryId,
    String? departmentId,
    OccurrenceStatus? status,
    OccurrencePriority? priority,
    String? priorityReason,
    int? supportCount,
    bool? supportedByCurrentUser,
    bool? moderationHidden,
    String? duplicateOfProtocol,
    String? rejectionReason,
    List<MediaAttachment>? attachments,
    List<OccurrenceStatusEvent>? history,
    List<OccurrenceComment>? comments,
    AiTriageSuggestion? aiSuggestion,
    CitizenFeedback? feedback,
    bool? pendingSync,
    DateTime? updatedAt,
  }) {
    return Occurrence(
      id: id,
      municipalityId: municipalityId,
      protocol: protocol,
      clientRequestId: clientRequestId,
      citizenId: citizenId,
      citizenName: citizenName,
      citizenPhone: citizenPhone,
      categoryId: categoryId ?? this.categoryId,
      subcategoryId: subcategoryId ?? this.subcategoryId,
      departmentId: departmentId ?? this.departmentId,
      neighborhoodId: neighborhoodId,
      title: title,
      description: description,
      normalizedAddress: normalizedAddress,
      referencePoint: referencePoint,
      exactLatitude: exactLatitude,
      exactLongitude: exactLongitude,
      publicLatitude: publicLatitude,
      publicLongitude: publicLongitude,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      priorityReason: priorityReason ?? this.priorityReason,
      supportCount: supportCount ?? this.supportCount,
      supportedByCurrentUser:
          supportedByCurrentUser ?? this.supportedByCurrentUser,
      isPublic: isPublic,
      moderationHidden: moderationHidden ?? this.moderationHidden,
      duplicateOfProtocol: duplicateOfProtocol ?? this.duplicateOfProtocol,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      attachments: attachments ?? this.attachments,
      history: history ?? this.history,
      comments: comments ?? this.comments,
      aiSuggestion: aiSuggestion ?? this.aiSuggestion,
      feedback: feedback ?? this.feedback,
      pendingSync: pendingSync ?? this.pendingSync,
      slaDueAt: slaDueAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Ordem de Serviço operacional vinculada a uma ocorrência (Seção 10).
@immutable
class WorkOrder {
  const WorkOrder({
    required this.id,
    required this.municipalityId,
    required this.osNumber,
    required this.occurrenceId,
    required this.occurrenceProtocol,
    required this.departmentId,
    required this.teamId,
    required this.title,
    required this.instructions,
    required this.normalizedAddress,
    required this.neighborhoodName,
    required this.exactLatitude,
    required this.exactLongitude,
    required this.priority,
    required this.status,
    required this.checklist,
    required this.evidences,
    this.impedimentReason,
    this.materialsUsed,
    this.completionNotes,
    this.validationRejectionReason,
    this.pendingSync = false,
    this.scheduledFor,
    required this.slaDueAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String municipalityId;
  final String osNumber;
  final String occurrenceId;
  final String occurrenceProtocol;
  final String departmentId;
  final String teamId;
  final String title;
  final String instructions;
  final String normalizedAddress;
  final String neighborhoodName;
  final double exactLatitude;
  final double exactLongitude;
  final OccurrencePriority priority;
  final WorkOrderStatus status;
  final List<ChecklistItem> checklist;
  final List<MediaAttachment> evidences;
  final String? impedimentReason;
  final String? materialsUsed;
  final String? completionNotes;
  final String? validationRejectionReason;
  final bool pendingSync;
  final DateTime? scheduledFor;
  final DateTime slaDueAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isOverdue => !status.isDone && DateTime.now().isAfter(slaDueAt);

  WorkOrder copyWith({
    WorkOrderStatus? status,
    List<ChecklistItem>? checklist,
    List<MediaAttachment>? evidences,
    String? impedimentReason,
    String? materialsUsed,
    String? completionNotes,
    String? validationRejectionReason,
    bool? pendingSync,
    DateTime? updatedAt,
  }) {
    return WorkOrder(
      id: id,
      municipalityId: municipalityId,
      osNumber: osNumber,
      occurrenceId: occurrenceId,
      occurrenceProtocol: occurrenceProtocol,
      departmentId: departmentId,
      teamId: teamId,
      title: title,
      instructions: instructions,
      normalizedAddress: normalizedAddress,
      neighborhoodName: neighborhoodName,
      exactLatitude: exactLatitude,
      exactLongitude: exactLongitude,
      priority: priority,
      status: status ?? this.status,
      checklist: checklist ?? this.checklist,
      evidences: evidences ?? this.evidences,
      impedimentReason: impedimentReason ?? this.impedimentReason,
      materialsUsed: materialsUsed ?? this.materialsUsed,
      completionNotes: completionNotes ?? this.completionNotes,
      validationRejectionReason:
          validationRejectionReason ?? this.validationRejectionReason,
      pendingSync: pendingSync ?? this.pendingSync,
      scheduledFor: scheduledFor,
      slaDueAt: slaDueAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

@immutable
class ChecklistItem {
  const ChecklistItem({
    required this.id,
    required this.label,
    this.completed = false,
  });

  final String id;
  final String label;
  final bool completed;

  ChecklistItem copyWith({bool? completed}) =>
      ChecklistItem(id: id, label: label, completed: completed ?? this.completed);
}

/// Avaliação do atendimento pelo cidadão (Seção 4.13).
@immutable
class CitizenFeedback {
  const CitizenFeedback({
    required this.id,
    required this.occurrenceId,
    required this.problemResolved,
    required this.rating,
    this.comment,
    required this.requestsReopen,
    required this.createdAt,
  });

  final String id;
  final String occurrenceId;
  final bool problemResolved;
  final int rating;
  final String? comment;
  final bool requestsReopen;
  final DateTime createdAt;
}

/// Notificação do cidadão (Seção 4.11).
@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.route,
    this.isRead = false,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String route;
  final bool isRead;
  final DateTime createdAt;

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        title: title,
        body: body,
        route: route,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt,
      );
}

/// Preferências de canais de notificação (Seção 4.11).
@immutable
class NotificationPreferences {
  const NotificationPreferences({
    this.pushEnabled = true,
    this.emailEnabled = true,
    this.smsEnabled = false,
    this.whatsappEnabled = false,
  });

  final bool pushEnabled;
  final bool emailEnabled;
  final bool smsEnabled;
  final bool whatsappEnabled;

  NotificationPreferences copyWith({
    bool? pushEnabled,
    bool? emailEnabled,
    bool? smsEnabled,
    bool? whatsappEnabled,
  }) {
    return NotificationPreferences(
      pushEnabled: pushEnabled ?? this.pushEnabled,
      emailEnabled: emailEnabled ?? this.emailEnabled,
      smsEnabled: smsEnabled ?? this.smsEnabled,
      whatsappEnabled: whatsappEnabled ?? this.whatsappEnabled,
    );
  }
}

/// Comunicado institucional ou da plataforma (Seção 4.12 / 14.1).
@immutable
class Announcement {
  const Announcement({
    required this.id,
    required this.municipalityId,
    required this.title,
    required this.body,
    required this.originLabel,
    required this.category,
    this.isPinned = false,
    required this.publishedAt,
  });

  final String id;
  final String municipalityId;
  final String title;
  final String body;
  final String originLabel;
  final String category;
  final bool isPinned;
  final DateTime publishedAt;
}

/// Registro de auditoria imutável (Seção 7.13).
@immutable
class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.actorName,
    required this.action,
    required this.entityName,
    required this.entityId,
    required this.summary,
    required this.createdAt,
  });

  final String id;
  final String actorName;
  final String action;
  final String entityName;
  final String entityId;
  final String summary;
  final DateTime createdAt;
}

/// Denúncia / Moderação de conteúdo (Seção 13).
@immutable
class AbuseReport {
  const AbuseReport({
    required this.id,
    required this.occurrenceId,
    required this.occurrenceProtocol,
    required this.reason,
    required this.details,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String occurrenceId;
  final String occurrenceProtocol;
  final String reason;
  final String details;
  final String status; // pending, hidden, dismissed
  final DateTime createdAt;

  AbuseReport copyWith({String? status}) => AbuseReport(
        id: id,
        occurrenceId: occurrenceId,
        occurrenceProtocol: occurrenceProtocol,
        reason: reason,
        details: details,
        status: status ?? this.status,
        createdAt: createdAt,
      );
}

/// Métricas agregadas de transparência e gestão (Seção 7.2 / 14.2 / RN030).
@immutable
class DashboardMetrics {
  const DashboardMetrics({
    required this.total,
    required this.newCount,
    required this.inTriage,
    required this.awaitingSector,
    required this.inExecution,
    required this.resolved,
    required this.reopened,
    required this.overdueSla,
    required this.avgTriageHours,
    required this.avgResolutionHours,
    required this.duplicateRatePercent,
    required this.satisfactionAverage,
    required this.byCategory,
    required this.byNeighborhood,
  });

  final int total;
  final int newCount;
  final int inTriage;
  final int awaitingSector;
  final int inExecution;
  final int resolved;
  final int reopened;
  final int overdueSla;
  final double avgTriageHours;
  final double avgResolutionHours;
  final double duplicateRatePercent;
  final double satisfactionAverage;
  final Map<String, int> byCategory;
  final Map<String, int> byNeighborhood;
}

/// Input de abertura de ocorrência em 3 etapas.
@immutable
class CreateOccurrenceDraft {
  const CreateOccurrenceDraft({
    required this.clientRequestId,
    required this.categoryId,
    this.subcategoryId,
    required this.neighborhoodId,
    required this.title,
    required this.description,
    required this.normalizedAddress,
    this.referencePoint,
    required this.latitude,
    required this.longitude,
    this.attachments = const [],
  });

  final String clientRequestId;
  final String categoryId;
  final String? subcategoryId;
  final String neighborhoodId;
  final String title;
  final String description;
  final String normalizedAddress;
  final String? referencePoint;
  final double latitude;
  final double longitude;
  final List<MediaAttachment> attachments;
}
