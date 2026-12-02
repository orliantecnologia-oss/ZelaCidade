import 'package:uuid/uuid.dart';

import '../models/domain_models.dart';
import '../models/enums.dart';
import '../utils/formatters.dart';
import 'itaperuna_seed.dart';
import 'zela_repository.dart';

/// Engine local completa para operação piloto imediata (Itaperuna-RJ)
/// implementando as mesmas regras RN001–RN030 e fila offline do backend Supabase.
class PilotZelaRepository implements ZelaRepository {
  PilotZelaRepository() {
    _resetSeed();
  }

  final Uuid _uuid = const Uuid();
  bool _offline = false;
  late Municipality _activeMunicipality;
  UserProfile? _currentUser;
  NotificationPreferences _prefs = const NotificationPreferences();

  late List<Occurrence> _occurrences;
  late List<WorkOrder> _workOrders;
  late List<Announcement> _announcements;
  late List<AppNotification> _notifications;
  late List<AuditLogEntry> _auditLogs;
  late List<AbuseReport> _abuseReports;
  late List<OccurrenceCategory> _categories;
  late List<OperationalTeam> _teams;
  String? _preferredNeighborhoodId;
  final Set<String> _followedOccurrenceIds = <String>{'occ-1'};
  final Map<String, Occurrence> _idempotencyCache = {};

  void _resetSeed() {
    _activeMunicipality = ItaperunaSeed.itaperuna;
    _occurrences = List<Occurrence>.from(ItaperunaSeed.occurrences());
    _workOrders = List<WorkOrder>.from(ItaperunaSeed.workOrders());
    _announcements = List<Announcement>.from(ItaperunaSeed.announcements());
    _notifications = List<AppNotification>.from(ItaperunaSeed.notifications());
    _auditLogs = List<AuditLogEntry>.from(ItaperunaSeed.auditLogs());
    _abuseReports = List<AbuseReport>.from(ItaperunaSeed.abuseReports());
    _categories = List<OccurrenceCategory>.from(ItaperunaSeed.categories);
    _teams = List<OperationalTeam>.from(ItaperunaSeed.teams);
  }

  @override
  bool get isRemoteSupabase => false;

  @override
  bool get isOfflineSimulated => _offline;

  @override
  void setOfflineSimulated(bool offline) {
    _offline = offline;
  }

  @override
  Future<List<Municipality>> getMunicipalities() async =>
      ItaperunaSeed.availableMunicipalities
          .map(
            (m) => m.id == _activeMunicipality.id ? _activeMunicipality : m,
          )
          .toList(growable: false);

  @override
  Future<Municipality> getActiveMunicipality() async => _activeMunicipality;

  @override
  Future<void> setActiveMunicipality(String municipalityId) async {
    for (final m in ItaperunaSeed.availableMunicipalities) {
      if (m.id == municipalityId) {
        _activeMunicipality = m;
        break;
      }
    }
  }

  @override
  Future<void> updateInstitutionalMode(TenantInstitutionalMode mode) async {
    final disclaimer = switch (mode) {
      TenantInstitutionalMode.independent =>
        'Plataforma cidadã independente em Itaperuna-RJ. Sem convênio formal ativo, os registros não constituem protocolo oficial da prefeitura.',
      TenantInstitutionalMode.communityPartner =>
        'Operação em parceria comunitária local com encaminhamento organizado e acompanhamento transparente.',
      TenantInstitutionalMode.officialPartner =>
        'Canal integrado em convênio institucional com a Prefeitura Municipal para atendimento direto por secretarias.',
    };
    _activeMunicipality = _activeMunicipality.copyWith(
      institutionalMode: mode,
      institutionalDisclaimer: disclaimer,
    );
    _addAudit(
      action: 'update_institutional_mode',
      entityName: 'municipalities',
      entityId: _activeMunicipality.id,
      summary: 'Modo institucional alterado para ${mode.shortBadge}.',
    );
  }

  @override
  Future<List<Neighborhood>> getNeighborhoods(String municipalityId) async =>
      ItaperunaSeed.neighborhoods;

  @override
  Future<List<Department>> getDepartments(String municipalityId) async =>
      ItaperunaSeed.departments;

  @override
  Future<List<OperationalTeam>> getTeams(String municipalityId) async =>
      List<OperationalTeam>.unmodifiable(_teams);

  @override
  Future<List<OccurrenceCategory>> getCategories(String municipalityId) async =>
      List<OccurrenceCategory>.unmodifiable(_categories);

  @override
  String? get preferredNeighborhoodId => _preferredNeighborhoodId;

  @override
  Future<void> setPreferredNeighborhood(String? neighborhoodId) async {
    _preferredNeighborhoodId = neighborhoodId;
  }

  @override
  Set<String> get followedOccurrenceIds =>
      Set<String>.unmodifiable(_followedOccurrenceIds);

  @override
  Future<AppResult<bool>> toggleFollowOccurrence(String occurrenceId) async {
    final occ = await getOccurrenceById(occurrenceId);
    if (occ == null) {
      return const AppError(AppFailure('Ocorrência não encontrada.'));
    }
    if (_followedOccurrenceIds.contains(occurrenceId)) {
      _followedOccurrenceIds.remove(occurrenceId);
      return const AppSuccess(false);
    }
    _followedOccurrenceIds.add(occurrenceId);
    return const AppSuccess(true);
  }

  @override
  Future<List<Announcement>> getAnnouncements(String municipalityId) async =>
      List<Announcement>.unmodifiable(_announcements);

  @override
  Future<UserProfile?> getCurrentUser() async => _currentUser;

  @override
  Future<AppResult<UserProfile>> signIn({
    required String identifier,
    required String password,
    UserRole? preferredPilotRole,
  }) async {
    if (identifier.trim().isEmpty || password.trim().length < 4) {
      return const AppError(
        AppFailure('Informe telefone ou e-mail válido e senha com ao menos 4 caracteres.'),
      );
    }
    final role = preferredPilotRole ?? UserRole.citizen;
    final user = switch (role) {
      UserRole.institutionalAdmin ||
      UserRole.triageAgent ||
      UserRole.sectorManager ||
      UserRole.platformAdmin =>
        ItaperunaSeed.defaultStaffAdmin(),
      UserRole.fieldTeam => ItaperunaSeed.defaultFieldTeamUser(),
      UserRole.citizen || UserRole.visitor => ItaperunaSeed.defaultCitizenUser(),
    };
    _currentUser = user;
    return AppSuccess(user);
  }

  @override
  Future<AppResult<UserProfile>> registerCitizen({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) async {
    if (fullName.trim().length < 3) {
      return const AppError(AppFailure('Informe seu nome completo.'));
    }
    if (phone.replaceAll(RegExp(r'\D'), '').length < 10) {
      return const AppError(AppFailure('Informe um celular válido com DDD.'));
    }
    if (password.length < 6) {
      return const AppError(
        AppFailure('Escolha uma senha com pelo menos 6 caracteres.'),
      );
    }
    final user = UserProfile(
      id: 'user-${_uuid.v4().substring(0, 8)}',
      fullName: fullName.trim(),
      phone: AppFormatters.formatPhoneBr(phone),
      email: email.trim(),
      role: UserRole.citizen,
      municipalityId: _activeMunicipality.id,
      phoneVerified: true,
      acceptedTermsAt: DateTime.now(),
    );
    _currentUser = user;
    return AppSuccess(user);
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
  }

  @override
  Future<AppResult<void>> updateProfile({
    required String fullName,
    required String phone,
    required String email,
  }) async {
    final user = _currentUser;
    if (user == null) {
      return const AppError(AppFailure('Nenhuma sessão ativa encontrada.'));
    }
    _currentUser = user.copyWith(
      fullName: fullName.trim(),
      phone: AppFormatters.formatPhoneBr(phone),
      email: email.trim(),
    );
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> requestDataAction({required String requestType}) async {
    _addAudit(
      action: 'lgpd_data_request',
      entityName: 'data_requests',
      entityId: _currentUser?.id ?? 'anon',
      summary: 'Solicitação LGPD ($requestType) registrada pelo titular.',
    );
    return const AppSuccess(null);
  }

  @override
  Future<NotificationPreferences> getNotificationPreferences() async => _prefs;

  @override
  Future<void> saveNotificationPreferences(NotificationPreferences prefs) async {
    _prefs = prefs;
  }

  @override
  Future<List<Occurrence>> getAllOccurrences(String municipalityId) async {
    final copy = List<Occurrence>.from(_occurrences);
    copy.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return copy;
  }

  @override
  Future<List<Occurrence>> getMyOccurrences(String citizenId) async {
    final list = _occurrences
        .where(
          (o) =>
              o.citizenId == citizenId ||
              o.citizenId == ItaperunaSeed.defaultCitizenUser().id,
        )
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<Occurrence?> getOccurrenceById(String id) async {
    for (final item in _occurrences) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Future<Occurrence?> findByProtocol(String protocol) async {
    final clean = protocol.trim().toUpperCase();
    for (final item in _occurrences) {
      if (item.protocol.toUpperCase() == clean) return item;
    }
    return null;
  }

  @override
  Future<List<Occurrence>> findNearbyDuplicates({
    required String municipalityId,
    required String categoryId,
    required double latitude,
    required double longitude,
    double radiusMeters = 85,
  }) async {
    return _occurrences.where((o) {
      if (o.categoryId != categoryId || o.status.isTerminal || o.moderationHidden) {
        return false;
      }
      final dist = AppFormatters.distanceMeters(
        latitude,
        longitude,
        o.exactLatitude,
        o.exactLongitude,
      );
      return dist <= radiusMeters;
    }).toList(growable: false);
  }

  @override
  Future<AppResult<Occurrence>> createOccurrence(
    CreateOccurrenceDraft draft,
  ) async {
    // Idempotência RN019: se o mesmo clientRequestId já foi processado, retorna igual
    final cached = _idempotencyCache[draft.clientRequestId];
    if (cached != null) {
      return AppSuccess(cached);
    }

    final user = _currentUser ?? ItaperunaSeed.defaultCitizenUser();
    final cat = ItaperunaSeed.categories.firstWhere(
      (c) => c.id == draft.categoryId,
      orElse: () => ItaperunaSeed.categories.first,
    );
    final now = DateTime.now();
    final id = 'occ-${_uuid.v4().substring(0, 8)}';
    final protocolSuffix =
        _uuid.v4().replaceAll('-', '').substring(0, 6).toUpperCase();
    final protocol = 'ZC-${now.year}-$protocolSuffix';
    final pub = AppFormatters.anonymizeCoordinate(draft.latitude, draft.longitude);

    final created = Occurrence(
      id: id,
      municipalityId: _activeMunicipality.id,
      protocol: protocol,
      clientRequestId: draft.clientRequestId,
      citizenId: user.id,
      citizenName: user.fullName,
      citizenPhone: user.phone,
      categoryId: cat.id,
      subcategoryId: draft.subcategoryId,
      departmentId: cat.defaultDepartmentId,
      neighborhoodId: draft.neighborhoodId,
      title: draft.title.trim(),
      description: draft.description.trim(),
      normalizedAddress: draft.normalizedAddress.trim(),
      referencePoint: draft.referencePoint?.trim(),
      exactLatitude: draft.latitude,
      exactLongitude: draft.longitude,
      publicLatitude: pub.$1,
      publicLongitude: pub.$2,
      status: OccurrenceStatus.received,
      priority: cat.defaultPriority,
      supportCount: 1,
      supportedByCurrentUser: true,
      attachments: draft.attachments,
      history: [
        OccurrenceStatusEvent(
          id: 'hist-${_uuid.v4().substring(0, 6)}',
          occurrenceId: id,
          fromStatus: null,
          toStatus: OccurrenceStatus.received,
          actorName: _offline ? 'Dispositivo (Offline)' : 'Servidor ZelaCidade',
          publicNote: _offline
              ? 'Salvo localmente na fila de envio. O protocolo definitivo será sincronizado assim que a conexão retornar.'
              : 'Registro recebido pela plataforma ZelaCidade e aguardando análise inicial.',
          createdAt: now,
        ),
      ],
      comments: const [],
      aiSuggestion: AiTriageSuggestion(
        suggestedCategoryId: cat.id,
        suggestedDepartmentId: cat.defaultDepartmentId,
        suggestedPriority: cat.defaultPriority,
        confidenceScore: 0.89,
        rationale:
            'Sugestão automática com base na categoria e descrição informadas (requer validação humana).',
      ),
      pendingSync: _offline,
      slaDueAt: now.add(Duration(hours: cat.triageSlaHours)),
      createdAt: now,
      updatedAt: now,
    );

    _idempotencyCache[draft.clientRequestId] = created;
    _occurrences.insert(0, created);

    _notifications.insert(
      0,
      AppNotification(
        id: 'not-${_uuid.v4().substring(0, 6)}',
        title: _offline
            ? 'Rascunho $protocol aguardando conexão'
            : 'Protocolo $protocol gerado',
        body: _offline
            ? 'Seu relato ficou salvo no aparelho e será enviado ao retornar à internet.'
            : 'Sua ocorrência entrou na fila de triagem em ${_activeMunicipality.displayCity}.',
        route: '/occurrences/$id',
        createdAt: now,
      ),
    );

    return AppSuccess(created);
  }

  @override
  Future<AppResult<int>> toggleSupport(String occurrenceId) async {
    final idx = _occurrences.indexWhere((o) => o.id == occurrenceId);
    if (idx < 0) {
      return const AppError(AppFailure('Ocorrência não encontrada.'));
    }
    final current = _occurrences[idx];
    final nextSupported = !current.supportedByCurrentUser;
    final nextCount =
        nextSupported ? current.supportCount + 1 : (current.supportCount - 1).clamp(1, 99999);
    _occurrences[idx] = current.copyWith(
      supportedByCurrentUser: nextSupported,
      supportCount: nextCount,
      updatedAt: DateTime.now(),
    );
    return AppSuccess(nextCount);
  }

  @override
  Future<AppResult<void>> addCitizenComplement({
    required String occurrenceId,
    required String message,
    MediaAttachment? attachment,
  }) async {
    final idx = _occurrences.indexWhere((o) => o.id == occurrenceId);
    if (idx < 0) {
      return const AppError(AppFailure('Ocorrência não encontrada.'));
    }
    final occ = _occurrences[idx];
    final now = DateTime.now();
    final updatedComments = [
      ...occ.comments,
      OccurrenceComment(
        id: 'com-${_uuid.v4().substring(0, 6)}',
        occurrenceId: occurrenceId,
        authorName: _currentUser?.fullName ?? occ.citizenName,
        authorRole: 'Cidadão',
        body: message.trim(),
        isInternal: false,
        createdAt: now,
      ),
    ];
    final updatedAttachments = attachment != null
        ? [...occ.attachments, attachment]
        : occ.attachments;
    final nextStatus = occ.status == OccurrenceStatus.awaitingInfo
        ? OccurrenceStatus.inTriage
        : occ.status;

    _occurrences[idx] = occ.copyWith(
      comments: updatedComments,
      attachments: updatedAttachments,
      status: nextStatus,
      updatedAt: now,
    );
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> submitFeedback({
    required String occurrenceId,
    required bool problemResolved,
    required int rating,
    String? comment,
  }) async {
    final idx = _occurrences.indexWhere((o) => o.id == occurrenceId);
    if (idx < 0) {
      return const AppError(AppFailure('Ocorrência não encontrada.'));
    }
    final occ = _occurrences[idx];
    final fb = CitizenFeedback(
      id: 'fb-${_uuid.v4().substring(0, 6)}',
      occurrenceId: occurrenceId,
      problemResolved: problemResolved,
      rating: rating,
      comment: comment?.trim(),
      requestsReopen: !problemResolved,
      createdAt: DateTime.now(),
    );
    _occurrences[idx] = occ.copyWith(
      feedback: fb,
      updatedAt: DateTime.now(),
    );
    if (!problemResolved) {
      await reopenOccurrence(
        occurrenceId: occurrenceId,
        reason: comment?.trim().isNotEmpty == true
            ? comment!.trim()
            : 'Cidadão informou na avaliação que o problema persiste.',
      );
    }
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> reopenOccurrence({
    required String occurrenceId,
    required String reason,
  }) async {
    final idx = _occurrences.indexWhere((o) => o.id == occurrenceId);
    if (idx < 0) {
      return const AppError(AppFailure('Ocorrência não encontrada.'));
    }
    final occ = _occurrences[idx];
    final now = DateTime.now();
    _occurrences[idx] = occ.copyWith(
      status: OccurrenceStatus.reopened,
      history: [
        ...occ.history,
        OccurrenceStatusEvent(
          id: 'hist-${_uuid.v4().substring(0, 6)}',
          occurrenceId: occurrenceId,
          fromStatus: occ.status,
          toStatus: OccurrenceStatus.reopened,
          actorName: _currentUser?.fullName ?? occ.citizenName,
          publicNote: 'Solicitação reaberta para nova verificação: $reason',
          createdAt: now,
        ),
      ],
      updatedAt: now,
    );
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> reportAbuse({
    required String occurrenceId,
    required String reason,
    String? details,
  }) async {
    final occ = await getOccurrenceById(occurrenceId);
    _abuseReports.insert(
      0,
      AbuseReport(
        id: 'ab-${_uuid.v4().substring(0, 6)}',
        occurrenceId: occurrenceId,
        occurrenceProtocol: occ?.protocol ?? 'N/A',
        reason: reason,
        details: details?.trim() ?? '',
        status: 'pending',
        createdAt: DateTime.now(),
      ),
    );
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> triageOccurrence({
    required String occurrenceId,
    required OccurrenceStatus newStatus,
    required OccurrencePriority priority,
    required String? departmentId,
    required String? categoryId,
    required String reason,
    required String publicNote,
  }) async {
    final idx = _occurrences.indexWhere((o) => o.id == occurrenceId);
    if (idx < 0) {
      return const AppError(AppFailure('Ocorrência não encontrada.'));
    }
    final occ = _occurrences[idx];

    if (newStatus == OccurrenceStatus.closedWithoutExecution &&
        reason.trim().isEmpty) {
      return const AppError(
        AppFailure('Encerramento sem execução exige justificativa formal.'),
      );
    }
    if (priority != occ.priority && reason.trim().isEmpty) {
      return const AppError(
        AppFailure('Alteração de prioridade exige justificativa técnica.'),
      );
    }

    final now = DateTime.now();
    _occurrences[idx] = occ.copyWith(
      status: newStatus,
      priority: priority,
      priorityReason: priority != occ.priority ? reason : occ.priorityReason,
      departmentId: departmentId ?? occ.departmentId,
      categoryId: categoryId ?? occ.categoryId,
      rejectionReason: newStatus == OccurrenceStatus.closedWithoutExecution
          ? reason
          : occ.rejectionReason,
      history: [
        ...occ.history,
        OccurrenceStatusEvent(
          id: 'hist-${_uuid.v4().substring(0, 6)}',
          occurrenceId: occurrenceId,
          fromStatus: occ.status,
          toStatus: newStatus,
          actorName: _currentUser?.fullName ?? 'Triagem ZelaCidade',
          publicNote: publicNote.trim().isNotEmpty
              ? publicNote.trim()
              : newStatus.citizenExplanation,
          internalReason: reason.trim().isNotEmpty ? reason.trim() : null,
          createdAt: now,
        ),
      ],
      updatedAt: now,
    );

    _addAudit(
      action: 'triage_occurrence',
      entityName: 'occurrences',
      entityId: occ.protocol,
      summary:
          'Status ${occ.status.label} → ${newStatus.label} (${priority.label}).',
    );
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<int>> bulkTriageOccurrences({
    required List<String> occurrenceIds,
    required OccurrenceStatus newStatus,
    required OccurrencePriority priority,
    required String? departmentId,
    required String reason,
  }) async {
    if (occurrenceIds.isEmpty) {
      return const AppError(
        AppFailure('Selecione ao menos uma ocorrência para atualizar em lote.'),
      );
    }
    if (reason.trim().length < 5) {
      return const AppError(
        AppFailure('Informe uma justificativa operacional para a ação em lote.'),
      );
    }
    var updated = 0;
    for (final id in occurrenceIds) {
      final res = await triageOccurrence(
        occurrenceId: id,
        newStatus: newStatus,
        priority: priority,
        departmentId: departmentId,
        categoryId: null,
        reason: reason,
        publicNote: reason,
      );
      if (res is AppSuccess<void>) updated++;
    }
    _addAudit(
      action: 'bulk_triage',
      entityName: 'occurrences',
      entityId: '$updated itens',
      summary:
          'Triagem em lote: $updated ocorrência(s) movida(s) para ${newStatus.label}.',
    );
    return AppSuccess(updated);
  }

  @override
  Future<AppResult<OccurrenceCategory>> upsertCategory({
    String? id,
    required String name,
    required String description,
    required String defaultDepartmentId,
    required OccurrencePriority defaultPriority,
    required int triageSlaHours,
    required bool isActive,
  }) async {
    final cleanName = name.trim();
    if (cleanName.length < 3) {
      return const AppError(
        AppFailure('Informe um nome com ao menos 3 caracteres.'),
      );
    }
    final safeSla = triageSlaHours.clamp(2, 720);
    if (id != null) {
      final idx = _categories.indexWhere((c) => c.id == id);
      if (idx >= 0) {
        final existing = _categories[idx];
        final updated = OccurrenceCategory(
          id: existing.id,
          municipalityId: existing.municipalityId,
          slug: existing.slug,
          name: cleanName,
          description: description.trim().isEmpty
              ? existing.description
              : description.trim(),
          iconKey: existing.iconKey,
          colorValue: existing.colorValue,
          defaultDepartmentId: defaultDepartmentId,
          defaultPriority: defaultPriority,
          triageSlaHours: safeSla,
          citizenGuidance: existing.citizenGuidance,
          subcategories: existing.subcategories,
          isPublicDefault: existing.isPublicDefault,
          isActive: isActive,
        );
        _categories[idx] = updated;
        _addAudit(
          action: 'update_category',
          entityName: 'categories',
          entityId: updated.id,
          summary:
              'Categoria "$cleanName" atualizada (SLA ${safeSla}h, ${isActive ? 'ativa' : 'inativa'}).',
        );
        return AppSuccess(updated);
      }
    }

    final slug = cleanName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    final created = OccurrenceCategory(
      id: 'cat-${_uuid.v4().substring(0, 6)}',
      municipalityId: _activeMunicipality.id,
      slug: slug.isEmpty ? 'categoria' : slug,
      name: cleanName,
      description: description.trim().isEmpty
          ? 'Categoria operacional configurada no painel.'
          : description.trim(),
      iconKey: 'layers',
      colorValue: 0xFF1D4ED8,
      defaultDepartmentId: defaultDepartmentId,
      defaultPriority: defaultPriority,
      triageSlaHours: safeSla,
      citizenGuidance:
          'Descreva o ponto exato e anexe foto nítida para agilizar a triagem.',
      subcategories: const [],
      isActive: isActive,
    );
    _categories.add(created);
    _addAudit(
      action: 'create_category',
      entityName: 'categories',
      entityId: created.id,
      summary: 'Nova categoria "$cleanName" criada com SLA de ${safeSla}h.',
    );
    return AppSuccess(created);
  }

  @override
  Future<AppResult<OperationalTeam>> upsertTeam({
    String? id,
    required String name,
    required String departmentId,
    required String leaderName,
    required String serviceArea,
    required int memberCount,
    required bool isActive,
  }) async {
    final cleanName = name.trim();
    if (cleanName.length < 3) {
      return const AppError(
        AppFailure('Informe o nome da equipe operacional.'),
      );
    }
    if (id != null) {
      final idx = _teams.indexWhere((t) => t.id == id);
      if (idx >= 0) {
        final existing = _teams[idx];
        final updated = OperationalTeam(
          id: existing.id,
          municipalityId: existing.municipalityId,
          departmentId: departmentId,
          name: cleanName,
          leaderName: leaderName.trim().isEmpty
              ? existing.leaderName
              : leaderName.trim(),
          serviceArea: serviceArea.trim().isEmpty
              ? existing.serviceArea
              : serviceArea.trim(),
          memberCount: memberCount.clamp(1, 50),
          isActive: isActive,
        );
        _teams[idx] = updated;
        _addAudit(
          action: 'update_team',
          entityName: 'teams',
          entityId: updated.id,
          summary: 'Equipe "$cleanName" atualizada.',
        );
        return AppSuccess(updated);
      }
    }

    final created = OperationalTeam(
      id: 'team-${_uuid.v4().substring(0, 6)}',
      municipalityId: _activeMunicipality.id,
      departmentId: departmentId,
      name: cleanName,
      leaderName: leaderName.trim().isEmpty ? 'Líder de Campo' : leaderName.trim(),
      serviceArea:
          serviceArea.trim().isEmpty ? 'Perímetro urbano' : serviceArea.trim(),
      memberCount: memberCount.clamp(1, 50),
      isActive: isActive,
    );
    _teams.add(created);
    _addAudit(
      action: 'create_team',
      entityName: 'teams',
      entityId: created.id,
      summary: 'Nova equipe "$cleanName" cadastrada.',
    );
    return AppSuccess(created);
  }

  @override
  Future<AppResult<void>> toggleAnnouncementPin(String announcementId) async {
    final idx = _announcements.indexWhere((a) => a.id == announcementId);
    if (idx < 0) {
      return const AppError(AppFailure('Comunicado não encontrado.'));
    }
    final a = _announcements[idx];
    _announcements[idx] = Announcement(
      id: a.id,
      municipalityId: a.municipalityId,
      title: a.title,
      body: a.body,
      originLabel: a.originLabel,
      category: a.category,
      isPinned: !a.isPinned,
      publishedAt: a.publishedAt,
    );
    _addAudit(
      action: 'pin_announcement',
      entityName: 'announcements',
      entityId: a.id,
      summary: !a.isPinned
          ? 'Comunicado "${a.title}" fixado no topo.'
          : 'Comunicado "${a.title}" desfixado.',
    );
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> addStaffComment({
    required String occurrenceId,
    required String body,
    required bool isInternal,
  }) async {
    final idx = _occurrences.indexWhere((o) => o.id == occurrenceId);
    if (idx < 0) {
      return const AppError(AppFailure('Ocorrência não encontrada.'));
    }
    final occ = _occurrences[idx];
    final now = DateTime.now();
    _occurrences[idx] = occ.copyWith(
      comments: [
        ...occ.comments,
        OccurrenceComment(
          id: 'com-${_uuid.v4().substring(0, 6)}',
          occurrenceId: occurrenceId,
          authorName: _currentUser?.fullName ?? 'Atendimento',
          authorRole: isInternal ? 'Nota Interna' : 'Comunicado Oficial',
          body: body.trim(),
          isInternal: isInternal,
          createdAt: now,
        ),
      ],
      updatedAt: now,
    );
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> linkDuplicate({
    required String primaryOccurrenceId,
    required String duplicateOccurrenceId,
    required String reason,
  }) async {
    final primary = await getOccurrenceById(primaryOccurrenceId);
    final dupIdx = _occurrences.indexWhere((o) => o.id == duplicateOccurrenceId);
    if (primary == null || dupIdx < 0) {
      return const AppError(AppFailure('Protocolo inválido para vínculo.'));
    }
    final dup = _occurrences[dupIdx];
    final now = DateTime.now();
    _occurrences[dupIdx] = dup.copyWith(
      status: OccurrenceStatus.possibleDuplicate,
      duplicateOfProtocol: primary.protocol,
      history: [
        ...dup.history,
        OccurrenceStatusEvent(
          id: 'hist-${_uuid.v4().substring(0, 6)}',
          occurrenceId: dup.id,
          fromStatus: dup.status,
          toStatus: OccurrenceStatus.possibleDuplicate,
          actorName: _currentUser?.fullName ?? 'Triagem',
          publicNote:
              'Vinculada ao protocolo principal ${primary.protocol} preservando todo o histórico.',
          internalReason: reason,
          createdAt: now,
        ),
      ],
      updatedAt: now,
    );
    _addAudit(
      action: 'link_duplicate',
      entityName: 'duplicate_links',
      entityId: dup.protocol,
      summary: 'Vinculada ao protocolo principal ${primary.protocol}.',
    );
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> reviewAiSuggestion({
    required String occurrenceId,
    required String decision,
  }) async {
    final idx = _occurrences.indexWhere((o) => o.id == occurrenceId);
    if (idx < 0) return const AppError(AppFailure('Ocorrência não encontrada.'));
    final occ = _occurrences[idx];
    final sug = occ.aiSuggestion;
    if (sug == null) return const AppSuccess(null);
    _occurrences[idx] = occ.copyWith(
      aiSuggestion: sug.copyWith(humanDecision: decision),
      categoryId:
          decision == 'accepted' ? sug.suggestedCategoryId : occ.categoryId,
      departmentId:
          decision == 'accepted' ? sug.suggestedDepartmentId : occ.departmentId,
      priority: decision == 'accepted' ? sug.suggestedPriority : occ.priority,
      updatedAt: DateTime.now(),
    );
    _addAudit(
      action: 'ai_review',
      entityName: 'ai_analyses',
      entityId: occ.protocol,
      summary: 'Sugestão assistida por IA marcada como "$decision".',
    );
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> createAnnouncement({
    required String title,
    required String body,
    required String originLabel,
    required String category,
  }) async {
    _announcements.insert(
      0,
      Announcement(
        id: 'ann-${_uuid.v4().substring(0, 6)}',
        municipalityId: _activeMunicipality.id,
        title: title.trim(),
        body: body.trim(),
        originLabel: originLabel.trim(),
        category: category,
        publishedAt: DateTime.now(),
      ),
    );
    _addAudit(
      action: 'create_announcement',
      entityName: 'announcements',
      entityId: title.trim(),
      summary: 'Comunicado publicado por $originLabel.',
    );
    return const AppSuccess(null);
  }

  @override
  Future<List<AbuseReport>> getAbuseReports() async =>
      List<AbuseReport>.unmodifiable(_abuseReports);

  @override
  Future<AppResult<void>> resolveAbuseReport({
    required String reportId,
    required bool hideOccurrence,
  }) async {
    final idx = _abuseReports.indexWhere((r) => r.id == reportId);
    if (idx < 0) return const AppError(AppFailure('Denúncia não encontrada.'));
    final report = _abuseReports[idx];
    _abuseReports[idx] =
        report.copyWith(status: hideOccurrence ? 'hidden' : 'dismissed');
    if (hideOccurrence) {
      final occIdx = _occurrences.indexWhere((o) => o.id == report.occurrenceId);
      if (occIdx >= 0) {
        _occurrences[occIdx] =
            _occurrences[occIdx].copyWith(moderationHidden: true);
      }
    }
    _addAudit(
      action: 'moderation_review',
      entityName: 'abuse_reports',
      entityId: report.occurrenceProtocol,
      summary: hideOccurrence
          ? 'Ocorrência ocultada temporariamente do mapa público.'
          : 'Denúncia analisada e descartada.',
    );
    return const AppSuccess(null);
  }

  @override
  Future<List<WorkOrder>> getWorkOrders(String municipalityId) async {
    final list = List<WorkOrder>.from(_workOrders);
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  @override
  Future<AppResult<WorkOrder>> createWorkOrder({
    required String occurrenceId,
    required String departmentId,
    required String teamId,
    required String title,
    required String instructions,
    required OccurrencePriority priority,
    DateTime? scheduledFor,
  }) async {
    final occIdx = _occurrences.indexWhere((o) => o.id == occurrenceId);
    if (occIdx < 0) {
      return const AppError(AppFailure('Ocorrência relacionada não encontrada.'));
    }
    final occ = _occurrences[occIdx];
    final nb = ItaperunaSeed.neighborhoods.firstWhere(
      (n) => n.id == occ.neighborhoodId,
      orElse: () => ItaperunaSeed.neighborhoods.first,
    );
    final now = DateTime.now();
    final osNum =
        'OS-${now.year}-${_uuid.v4().replaceAll('-', '').substring(0, 5).toUpperCase()}';

    final wo = WorkOrder(
      id: 'wo-${_uuid.v4().substring(0, 6)}',
      municipalityId: _activeMunicipality.id,
      osNumber: osNum,
      occurrenceId: occ.id,
      occurrenceProtocol: occ.protocol,
      departmentId: departmentId,
      teamId: teamId,
      title: title.trim(),
      instructions: instructions.trim(),
      normalizedAddress: occ.normalizedAddress,
      neighborhoodName: nb.name,
      exactLatitude: occ.exactLatitude,
      exactLongitude: occ.exactLongitude,
      priority: priority,
      status: scheduledFor != null
          ? WorkOrderStatus.scheduled
          : WorkOrderStatus.assigned,
      checklist: const [
        ChecklistItem(id: 'ck-a', label: 'Sinalizar e isolar ponto de trabalho'),
        ChecklistItem(id: 'ck-b', label: 'Registrar fotografia antes do serviço'),
        ChecklistItem(id: 'ck-c', label: 'Executar reparo conforme instrução'),
        ChecklistItem(id: 'ck-d', label: 'Registrar fotografia pós-execução'),
      ],
      evidences: const [],
      scheduledFor: scheduledFor,
      slaDueAt: now.add(const Duration(hours: 72)),
      createdAt: now,
      updatedAt: now,
    );

    _workOrders.insert(0, wo);
    _occurrences[occIdx] = occ.copyWith(
      status: scheduledFor != null
          ? OccurrenceStatus.scheduled
          : OccurrenceStatus.forwarded,
      departmentId: departmentId,
      history: [
        ...occ.history,
        OccurrenceStatusEvent(
          id: 'hist-${_uuid.v4().substring(0, 6)}',
          occurrenceId: occ.id,
          fromStatus: occ.status,
          toStatus: scheduledFor != null
              ? OccurrenceStatus.scheduled
              : OccurrenceStatus.forwarded,
          actorName: _currentUser?.fullName ?? 'Gestor de Setor',
          publicNote: 'Ordem de Serviço $osNum gerada para atendimento.',
          createdAt: now,
        ),
      ],
      updatedAt: now,
    );

    _addAudit(
      action: 'create_work_order',
      entityName: 'work_orders',
      entityId: osNum,
      summary: 'OS criada para ocorrência ${occ.protocol}.',
    );
    return AppSuccess(wo);
  }

  @override
  Future<AppResult<void>> updateWorkOrderStatus({
    required String workOrderId,
    required WorkOrderStatus newStatus,
    String? notes,
    String? impedimentReason,
    String? materialsUsed,
    MediaAttachment? evidence,
  }) async {
    final idx = _workOrders.indexWhere((w) => w.id == workOrderId);
    if (idx < 0) {
      return const AppError(AppFailure('Ordem de serviço não encontrada.'));
    }
    final wo = _workOrders[idx];
    if (newStatus == WorkOrderStatus.impeded &&
        (impedimentReason == null || impedimentReason.trim().isEmpty)) {
      return const AppError(
        AppFailure('Informe o motivo do impedimento operacional.'),
      );
    }

    final now = DateTime.now();
    final updatedEvidences =
        evidence != null ? [...wo.evidences, evidence] : wo.evidences;

    _workOrders[idx] = wo.copyWith(
      status: newStatus,
      evidences: updatedEvidences,
      impedimentReason: impedimentReason ?? wo.impedimentReason,
      materialsUsed: materialsUsed ?? wo.materialsUsed,
      completionNotes: notes ?? wo.completionNotes,
      pendingSync: _offline,
      updatedAt: now,
    );

    // Atualiza ocorrência vinculada conforme RN009-RN012
    final occIdx = _occurrences.indexWhere((o) => o.id == wo.occurrenceId);
    if (occIdx >= 0) {
      final occ = _occurrences[occIdx];
      OccurrenceStatus? nextOccStatus;
      String? note;
      if (newStatus == WorkOrderStatus.inExecution &&
          occ.status != OccurrenceStatus.inExecution) {
        nextOccStatus = OccurrenceStatus.inExecution;
        note = 'Equipe iniciou o atendimento no local (${wo.osNumber}).';
      } else if (newStatus == WorkOrderStatus.impeded) {
        nextOccStatus = OccurrenceStatus.suspended;
        note = 'Atendimento suspenso por impedimento: ${impedimentReason ?? ''}';
      } else if (newStatus == WorkOrderStatus.validated) {
        final hasOtherOpen = _workOrders.any(
          (other) =>
              other.occurrenceId == occ.id &&
              other.id != wo.id &&
              !other.status.isDone,
        );
        if (!hasOtherOpen) {
          nextOccStatus = OccurrenceStatus.resolved;
          note = 'Serviço concluído e validado pela gestão (${wo.osNumber}).';
        }
      }

      if (nextOccStatus != null) {
        _occurrences[occIdx] = occ.copyWith(
          status: nextOccStatus,
          attachments: evidence != null && evidence.isPublic
              ? [...occ.attachments, evidence]
              : occ.attachments,
          history: [
            ...occ.history,
            OccurrenceStatusEvent(
              id: 'hist-${_uuid.v4().substring(0, 6)}',
              occurrenceId: occ.id,
              fromStatus: occ.status,
              toStatus: nextOccStatus,
              actorName: _currentUser?.fullName ?? 'Equipe Operacional',
              publicNote: note ?? nextOccStatus.citizenExplanation,
              createdAt: now,
            ),
          ],
          updatedAt: now,
        );
      }
    }

    _addAudit(
      action: 'update_work_order',
      entityName: 'work_orders',
      entityId: wo.osNumber,
      summary: 'OS atualizada para ${newStatus.label}.',
    );
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> toggleChecklistItem({
    required String workOrderId,
    required String itemId,
  }) async {
    final idx = _workOrders.indexWhere((w) => w.id == workOrderId);
    if (idx < 0) return const AppError(AppFailure('OS não encontrada.'));
    final wo = _workOrders[idx];
    final items = wo.checklist
        .map((c) => c.id == itemId ? c.copyWith(completed: !c.completed) : c)
        .toList(growable: false);
    _workOrders[idx] = wo.copyWith(checklist: items, updatedAt: DateTime.now());
    return const AppSuccess(null);
  }

  @override
  Future<List<AppNotification>> getNotifications() async =>
      List<AppNotification>.unmodifiable(_notifications);

  @override
  Future<void> markNotificationRead(String notificationId) async {
    _notifications = _notifications
        .map((n) => n.id == notificationId ? n.copyWith(isRead: true) : n)
        .toList(growable: false);
  }

  @override
  Future<List<AuditLogEntry>> getAuditLogs() async =>
      List<AuditLogEntry>.unmodifiable(_auditLogs);

  @override
  Future<int> getPendingSyncCount() async {
    final occPending = _occurrences.where((o) => o.pendingSync).length;
    final woPending = _workOrders.where((w) => w.pendingSync).length;
    return occPending + woPending;
  }

  @override
  Future<AppResult<int>> syncPendingQueue() async {
    if (_offline) {
      return const AppError(
        AppFailure('Sem conexão ativa. Desative o modo offline para sincronizar.'),
      );
    }
    var synced = 0;
    _occurrences = _occurrences.map((o) {
      if (o.pendingSync) {
        synced++;
        return o.copyWith(pendingSync: false, updatedAt: DateTime.now());
      }
      return o;
    }).toList();
    _workOrders = _workOrders.map((w) {
      if (w.pendingSync) {
        synced++;
        return w.copyWith(pendingSync: false, updatedAt: DateTime.now());
      }
      return w;
    }).toList();
    return AppSuccess(synced);
  }

  @override
  Future<DashboardMetrics> getDashboardMetrics(String municipalityId) async {
    final total = _occurrences.length;
    final newCount =
        _occurrences.where((o) => o.status == OccurrenceStatus.received).length;
    final inTriage = _occurrences
        .where(
          (o) =>
              o.status == OccurrenceStatus.inTriage ||
              o.status == OccurrenceStatus.awaitingInfo,
        )
        .length;
    final awaitingSector = _occurrences
        .where(
          (o) =>
              o.status == OccurrenceStatus.forwarded ||
              o.status == OccurrenceStatus.inAnalysis ||
              o.status == OccurrenceStatus.scheduled,
        )
        .length;
    final inExecution = _occurrences
        .where((o) => o.status == OccurrenceStatus.inExecution)
        .length;
    final resolved =
        _occurrences.where((o) => o.status == OccurrenceStatus.resolved).length;
    final reopened =
        _occurrences.where((o) => o.status == OccurrenceStatus.reopened).length;
    final overdueSla = _occurrences.where((o) => o.isSlaOverdue).length;

    final byCategory = <String, int>{};
    for (final cat in ItaperunaSeed.categories) {
      final count = _occurrences.where((o) => o.categoryId == cat.id).length;
      if (count > 0) byCategory[cat.name] = count;
    }

    final byNeighborhood = <String, int>{};
    for (final nb in ItaperunaSeed.neighborhoods) {
      final count = _occurrences.where((o) => o.neighborhoodId == nb.id).length;
      if (count > 0) byNeighborhood[nb.name] = count;
    }

    return DashboardMetrics(
      total: total,
      newCount: newCount,
      inTriage: inTriage,
      awaitingSector: awaitingSector,
      inExecution: inExecution,
      resolved: resolved,
      reopened: reopened,
      overdueSla: overdueSla,
      avgTriageHours: 6.4,
      avgResolutionHours: 41.5,
      duplicateRatePercent: 8.2,
      satisfactionAverage: 4.6,
      byCategory: byCategory,
      byNeighborhood: byNeighborhood,
    );
  }

  void _addAudit({
    required String action,
    required String entityName,
    required String entityId,
    required String summary,
  }) {
    _auditLogs.insert(
      0,
      AuditLogEntry(
        id: 'aud-${_uuid.v4().substring(0, 6)}',
        actorName: _currentUser?.fullName ?? 'Sistema',
        action: action,
        entityName: entityName,
        entityId: entityId,
        summary: summary,
        createdAt: DateTime.now(),
      ),
    );
  }
}
