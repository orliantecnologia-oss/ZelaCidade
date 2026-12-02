import '../models/domain_models.dart';
import '../models/enums.dart';

/// Contrato único de dados do ecossistema ZelaCidade.
/// Implementado tanto por [SupabaseZelaRepository] quanto por [PilotZelaRepository].
abstract class ZelaRepository {
  bool get isRemoteSupabase;
  bool get isOfflineSimulated;
  void setOfflineSimulated(bool offline);

  // Município & Catálogos
  Future<List<Municipality>> getMunicipalities();
  Future<Municipality> getActiveMunicipality();
  Future<void> setActiveMunicipality(String municipalityId);
  Future<void> updateInstitutionalMode(TenantInstitutionalMode mode);

  Future<List<Neighborhood>> getNeighborhoods(String municipalityId);
  Future<List<Department>> getDepartments(String municipalityId);
  Future<List<OperationalTeam>> getTeams(String municipalityId);
  Future<List<OccurrenceCategory>> getCategories(String municipalityId);
  Future<List<Announcement>> getAnnouncements(String municipalityId);

  // Autenticação & Sessão
  Future<UserProfile?> getCurrentUser();
  Future<AppResult<UserProfile>> signIn({
    required String identifier,
    required String password,
    UserRole? preferredPilotRole,
  });
  Future<AppResult<UserProfile>> registerCitizen({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  });
  Future<void> signOut();
  Future<AppResult<void>> updateProfile({
    required String fullName,
    required String phone,
    required String email,
  });
  Future<AppResult<void>> requestDataAction({required String requestType});
  Future<NotificationPreferences> getNotificationPreferences();
  Future<void> saveNotificationPreferences(NotificationPreferences prefs);
  String? get preferredNeighborhoodId;
  Future<void> setPreferredNeighborhood(String? neighborhoodId);
  Set<String> get followedOccurrenceIds;
  Future<AppResult<bool>> toggleFollowOccurrence(String occurrenceId);

  // Ocorrências (Cidadão, Público & Triagem)
  Future<List<Occurrence>> getAllOccurrences(String municipalityId);
  Future<List<Occurrence>> getMyOccurrences(String citizenId);
  Future<Occurrence?> getOccurrenceById(String id);
  Future<Occurrence?> findByProtocol(String protocol);
  Future<List<Occurrence>> findNearbyDuplicates({
    required String municipalityId,
    required String categoryId,
    required double latitude,
    required double longitude,
    double radiusMeters = 85,
  });
  Future<AppResult<Occurrence>> createOccurrence(CreateOccurrenceDraft draft);
  Future<AppResult<int>> toggleSupport(String occurrenceId);
  Future<AppResult<void>> addCitizenComplement({
    required String occurrenceId,
    required String message,
    MediaAttachment? attachment,
  });
  Future<AppResult<void>> submitFeedback({
    required String occurrenceId,
    required bool problemResolved,
    required int rating,
    String? comment,
  });
  Future<AppResult<void>> reopenOccurrence({
    required String occurrenceId,
    required String reason,
  });
  Future<AppResult<void>> reportAbuse({
    required String occurrenceId,
    required String reason,
    String? details,
  });

  // Painel Administrativo & Triagem
  Future<AppResult<void>> triageOccurrence({
    required String occurrenceId,
    required OccurrenceStatus newStatus,
    required OccurrencePriority priority,
    required String? departmentId,
    required String? categoryId,
    required String reason,
    required String publicNote,
  });
  Future<AppResult<int>> bulkTriageOccurrences({
    required List<String> occurrenceIds,
    required OccurrenceStatus newStatus,
    required OccurrencePriority priority,
    required String? departmentId,
    required String reason,
  });
  Future<AppResult<OccurrenceCategory>> upsertCategory({
    String? id,
    required String name,
    required String description,
    required String defaultDepartmentId,
    required OccurrencePriority defaultPriority,
    required int triageSlaHours,
    required bool isActive,
  });
  Future<AppResult<OperationalTeam>> upsertTeam({
    String? id,
    required String name,
    required String departmentId,
    required String leaderName,
    required String serviceArea,
    required int memberCount,
    required bool isActive,
  });
  Future<AppResult<void>> toggleAnnouncementPin(String announcementId);
  Future<AppResult<void>> addStaffComment({
    required String occurrenceId,
    required String body,
    required bool isInternal,
  });
  Future<AppResult<void>> linkDuplicate({
    required String primaryOccurrenceId,
    required String duplicateOccurrenceId,
    required String reason,
  });
  Future<AppResult<void>> reviewAiSuggestion({
    required String occurrenceId,
    required String decision,
  });
  Future<AppResult<void>> createAnnouncement({
    required String title,
    required String body,
    required String originLabel,
    required String category,
  });
  Future<List<AbuseReport>> getAbuseReports();
  Future<AppResult<void>> resolveAbuseReport({
    required String reportId,
    required bool hideOccurrence,
  });

  // Ordens de Serviço & Equipes Operacionais
  Future<List<WorkOrder>> getWorkOrders(String municipalityId);
  Future<AppResult<WorkOrder>> createWorkOrder({
    required String occurrenceId,
    required String departmentId,
    required String teamId,
    required String title,
    required String instructions,
    required OccurrencePriority priority,
    DateTime? scheduledFor,
  });
  Future<AppResult<void>> updateWorkOrderStatus({
    required String workOrderId,
    required WorkOrderStatus newStatus,
    String? notes,
    String? impedimentReason,
    String? materialsUsed,
    MediaAttachment? evidence,
  });
  Future<AppResult<void>> toggleChecklistItem({
    required String workOrderId,
    required String itemId,
  });

  // Notificações, Auditoria, Offline Queue & Métricas
  Future<List<AppNotification>> getNotifications();
  Future<void> markNotificationRead(String notificationId);
  Future<List<AuditLogEntry>> getAuditLogs();
  Future<int> getPendingSyncCount();
  Future<AppResult<int>> syncPendingQueue();
  Future<DashboardMetrics> getDashboardMetrics(String municipalityId);
}
