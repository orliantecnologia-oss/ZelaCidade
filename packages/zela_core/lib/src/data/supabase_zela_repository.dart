import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/domain_models.dart';
import '../models/enums.dart';
import '../utils/formatters.dart';
import 'itaperuna_seed.dart';
import 'pilot_zela_repository.dart';
import 'zela_repository.dart';

/// Implementação conectada diretamente ao Supabase (PostgREST + Auth + RPCs + PostGIS + Storage).
/// Utiliza fallback offline seguro para fila local quando sem conexão.
class SupabaseZelaRepository implements ZelaRepository {
  SupabaseZelaRepository({
    required this.client,
    required this.defaultMunicipalitySlug,
  });

  final SupabaseClient client;
  final String defaultMunicipalitySlug;
  final PilotZelaRepository _offlineCache = PilotZelaRepository();

  SupabaseClient get _client => client;
  String get _defaultMunicipalitySlug => defaultMunicipalitySlug;

  @override
  bool get isRemoteSupabase => true;

  @override
  bool get isOfflineSimulated => _offlineCache.isOfflineSimulated;

  @override
  void setOfflineSimulated(bool offline) =>
      _offlineCache.setOfflineSimulated(offline);

  @override
  Future<List<Municipality>> getMunicipalities() async {
    final rows = await _client
        .from('municipalities')
        .select(
          'id,slug,name,state_code,institutional_mode,institutional_disclaimer,emergency_notice,center_lat,center_lng,public_map_enabled,community_support_enabled',
        )
        .eq('is_active', true);
    return (rows as List<dynamic>).map((raw) {
      final m = raw as Map<String, dynamic>;
      return Municipality(
        id: m['id'] as String,
        slug: m['slug'] as String,
        name: m['name'] as String,
        stateCode: m['state_code'] as String,
        institutionalMode:
            TenantInstitutionalMode.fromWire(m['institutional_mode'] as String?),
        institutionalDisclaimer: m['institutional_disclaimer'] as String,
        emergencyNotice: m['emergency_notice'] as String,
        centerLat: (m['center_lat'] as num).toDouble(),
        centerLng: (m['center_lng'] as num).toDouble(),
        publicMapEnabled: (m['public_map_enabled'] as bool?) ?? true,
        communitySupportEnabled:
            (m['community_support_enabled'] as bool?) ?? true,
      );
    }).toList(growable: false);
  }

  @override
  Future<Municipality> getActiveMunicipality() async {
    final list = await getMunicipalities();
    for (final m in list) {
      if (m.slug == _defaultMunicipalitySlug) return m;
    }
    return list.isNotEmpty ? list.first : ItaperunaSeed.itaperuna;
  }

  @override
  Future<void> setActiveMunicipality(String municipalityId) =>
      _offlineCache.setActiveMunicipality(municipalityId);

  @override
  Future<void> updateInstitutionalMode(TenantInstitutionalMode mode) async {
    final muni = await getActiveMunicipality();
    await _client
        .from('municipalities')
        .update({'institutional_mode': mode.wireName})
        .eq('id', muni.id);
  }

  @override
  Future<List<Neighborhood>> getNeighborhoods(String municipalityId) async {
    final rows = await _client
        .from('neighborhoods')
        .select('id,municipality_id,name,zone,is_pilot')
        .eq('municipality_id', municipalityId)
        .eq('is_active', true)
        .order('name');
    final list = rows as List<dynamic>;
    if (list.isEmpty) return ItaperunaSeed.neighborhoods;
    return list.map((raw) {
      final r = raw as Map<String, dynamic>;
      return Neighborhood(
        id: r['id'] as String,
        municipalityId: r['municipality_id'] as String,
        name: r['name'] as String,
        zone: (r['zone'] as String?) ?? 'Urbana',
        lat: ItaperunaSeed.itaperuna.centerLat,
        lng: ItaperunaSeed.itaperuna.centerLng,
        isPilot: (r['is_pilot'] as bool?) ?? true,
      );
    }).toList(growable: false);
  }

  @override
  Future<List<Department>> getDepartments(String municipalityId) async {
    final rows = await _client
        .from('departments')
        .select(
          'id,municipality_id,name,acronym,description,working_hours,triage_sla_hours,update_sla_hours,is_active',
        )
        .eq('municipality_id', municipalityId)
        .eq('is_active', true);
    return (rows as List<dynamic>).map((raw) {
      final r = raw as Map<String, dynamic>;
      return Department(
        id: r['id'] as String,
        municipalityId: r['municipality_id'] as String,
        name: r['name'] as String,
        acronym: r['acronym'] as String,
        description: (r['description'] as String?) ?? '',
        workingHours: (r['working_hours'] as String?) ?? 'Seg-Sex 08:00-17:00',
        triageSlaHours: (r['triage_sla_hours'] as int?) ?? 24,
        updateSlaHours: (r['update_sla_hours'] as int?) ?? 72,
      );
    }).toList(growable: false);
  }

  @override
  Future<List<OperationalTeam>> getTeams(String municipalityId) async {
    final rows = await _client
        .from('teams')
        .select('id,municipality_id,department_id,name,service_area,is_active')
        .eq('municipality_id', municipalityId)
        .eq('is_active', true);
    return (rows as List<dynamic>).map((raw) {
      final r = raw as Map<String, dynamic>;
      return OperationalTeam(
        id: r['id'] as String,
        municipalityId: r['municipality_id'] as String,
        departmentId: r['department_id'] as String,
        name: r['name'] as String,
        leaderName: 'Líder de Campo',
        serviceArea: (r['service_area'] as String?) ?? 'Perímetro urbano',
        memberCount: 4,
      );
    }).toList(growable: false);
  }

  @override
  Future<List<OccurrenceCategory>> getCategories(String municipalityId) async {
    final rows = await _client
        .from('categories')
        .select(
          'id,municipality_id,slug,name,description,icon_key,color_hex,default_department_id,default_priority,triage_sla_hours,citizen_guidance,is_public_default,subcategories(id,category_id,name,suggested_priority,is_active)',
        )
        .eq('municipality_id', municipalityId)
        .eq('is_active', true)
        .order('display_order');
    return (rows as List<dynamic>).map((raw) {
      final r = raw as Map<String, dynamic>;
      final hex = ((r['color_hex'] as String?) ?? '#2563EB')
          .replaceFirst('#', '0xFF');
      final subs = ((r['subcategories'] as List<dynamic>?) ?? const [])
          .map((sRaw) {
            final s = sRaw as Map<String, dynamic>;
            return OccurrenceSubcategory(
              id: s['id'] as String,
              categoryId: s['category_id'] as String,
              name: s['name'] as String,
              suggestedPriority: OccurrencePriority.fromWire(
                s['suggested_priority'] as String?,
              ),
              isActive: (s['is_active'] as bool?) ?? true,
            );
          })
          .toList(growable: false);
      return OccurrenceCategory(
        id: r['id'] as String,
        municipalityId: r['municipality_id'] as String,
        slug: r['slug'] as String,
        name: r['name'] as String,
        description: (r['description'] as String?) ?? '',
        iconKey: (r['icon_key'] as String?) ?? 'layers',
        colorValue: int.tryParse(hex) ?? 0xFF2563EB,
        defaultDepartmentId: (r['default_department_id'] as String?) ?? '',
        defaultPriority:
            OccurrencePriority.fromWire(r['default_priority'] as String?),
        triageSlaHours: (r['triage_sla_hours'] as int?) ?? 24,
        citizenGuidance: (r['citizen_guidance'] as String?) ?? '',
        subcategories: subs,
        isPublicDefault: (r['is_public_default'] as bool?) ?? true,
      );
    }).toList(growable: false);
  }

  @override
  Future<List<Announcement>> getAnnouncements(String municipalityId) async {
    final rows = await _client
        .from('announcements')
        .select('id,municipality_id,title,body,origin_label,category,is_pinned,published_at')
        .eq('municipality_id', municipalityId)
        .order('published_at', ascending: false);
    return (rows as List<dynamic>).map((raw) {
      final r = raw as Map<String, dynamic>;
      return Announcement(
        id: r['id'] as String,
        municipalityId: r['municipality_id'] as String,
        title: r['title'] as String,
        body: r['body'] as String,
        originLabel: r['origin_label'] as String,
        category: (r['category'] as String?) ?? 'Aviso',
        isPinned: (r['is_pinned'] as bool?) ?? false,
        publishedAt: DateTime.parse(r['published_at'] as String),
      );
    }).toList(growable: false);
  }

  @override
  Future<UserProfile?> getCurrentUser() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    final profile = await _client
        .from('users_profiles')
        .select('id,full_name,phone,email,preferred_municipality_id')
        .eq('id', user.id)
        .maybeSingle();
    final roleRow = await _client
        .from('user_role_assignments')
        .select('role_code,department_id')
        .eq('user_id', user.id)
        .eq('is_active', true)
        .maybeSingle();
    return UserProfile(
      id: user.id,
      fullName: (profile?['full_name'] as String?) ?? 'Cidadão',
      phone: AppFormatters.formatPhoneBr(profile?['phone'] as String?),
      email: (profile?['email'] as String?) ?? (user.email ?? ''),
      role: UserRole.fromWire(roleRow?['role_code'] as String?),
      municipalityId:
          (profile?['preferred_municipality_id'] as String?) ??
          ItaperunaSeed.municipalityId,
      departmentId: roleRow?['department_id'] as String?,
    );
  }

  @override
  Future<AppResult<UserProfile>> signIn({
    required String identifier,
    required String password,
    UserRole? preferredPilotRole,
  }) async {
    try {
      await _client.auth.signInWithPassword(
        email: identifier.contains('@') ? identifier.trim() : null,
        phone: identifier.contains('@') ? null : identifier.trim(),
        password: password,
      );
      final user = await getCurrentUser();
      if (user == null) {
        return const AppError(AppFailure('Não foi possível carregar seu perfil.'));
      }
      return AppSuccess(user);
    } on AuthException catch (e) {
      return AppError(AppFailure(e.message));
    } catch (_) {
      return const AppError(
        AppFailure('Não foi possível autenticar. Verifique sua conexão.'),
      );
    }
  }

  @override
  Future<AppResult<UserProfile>> registerCitizen({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) async {
    try {
      await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': fullName.trim(), 'phone': phone.trim()},
      );
      final user = await getCurrentUser();
      if (user == null) {
        return const AppError(
          AppFailure('Conta criada. Confirme seu acesso para continuar.'),
        );
      }
      return AppSuccess(user);
    } on AuthException catch (e) {
      return AppError(AppFailure(e.message));
    } catch (_) {
      return const AppError(
        AppFailure('Não foi possível concluir o cadastro agora.'),
      );
    }
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  @override
  Future<AppResult<void>> updateProfile({
    required String fullName,
    required String phone,
    required String email,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const AppError(AppFailure('Sessão expirada. Entre novamente.'));
    }
    await _client.from('users_profiles').update({
      'full_name': fullName.trim(),
      'phone': phone.trim(),
      'email': email.trim(),
    }).eq('id', user.id);
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> requestDataAction({required String requestType}) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const AppError(AppFailure('Entre na sua conta para solicitar.'));
    }
    await _client.from('data_requests').insert({
      'user_id': user.id,
      'request_type': requestType,
    });
    return const AppSuccess(null);
  }

  @override
  Future<NotificationPreferences> getNotificationPreferences() async {
    final user = _client.auth.currentUser;
    if (user == null) return const NotificationPreferences();
    final row = await _client
        .from('notification_preferences')
        .select('push_enabled,email_enabled,sms_enabled,whatsapp_enabled')
        .eq('user_id', user.id)
        .maybeSingle();
    if (row == null) return const NotificationPreferences();
    return NotificationPreferences(
      pushEnabled: (row['push_enabled'] as bool?) ?? true,
      emailEnabled: (row['email_enabled'] as bool?) ?? true,
      smsEnabled: (row['sms_enabled'] as bool?) ?? false,
      whatsappEnabled: (row['whatsapp_enabled'] as bool?) ?? false,
    );
  }

  @override
  Future<void> saveNotificationPreferences(NotificationPreferences prefs) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    await _client.from('notification_preferences').upsert({
      'user_id': user.id,
      'push_enabled': prefs.pushEnabled,
      'email_enabled': prefs.emailEnabled,
      'sms_enabled': prefs.smsEnabled,
      'whatsapp_enabled': prefs.whatsappEnabled,
    });
  }

  @override
  Future<List<Occurrence>> getAllOccurrences(String municipalityId) async {
    // Visitante / público lê estritamente a tabela anonimizada `public_occurrence_cards`
    final rows = await _client
        .from('public_occurrence_cards')
        .select(
          'occurrence_id,municipality_id,protocol,category_id,subcategory_id,neighborhood_id,department_id,title,public_summary,approximate_address,public_latitude,public_longitude,status,priority,support_count,created_at,updated_at',
        )
        .eq('municipality_id', municipalityId)
        .eq('is_visible', true)
        .order('created_at', ascending: false);
    return (rows as List<dynamic>).map((raw) {
      final r = raw as Map<String, dynamic>;
      final created = DateTime.parse(r['created_at'] as String);
      return Occurrence(
        id: r['occurrence_id'] as String,
        municipalityId: r['municipality_id'] as String,
        protocol: r['protocol'] as String,
        clientRequestId: r['occurrence_id'] as String,
        citizenId: '',
        citizenName: 'Morador verificado',
        citizenPhone: '',
        categoryId: r['category_id'] as String,
        subcategoryId: r['subcategory_id'] as String?,
        departmentId: r['department_id'] as String?,
        neighborhoodId: (r['neighborhood_id'] as String?) ?? '',
        title: r['title'] as String,
        description: r['public_summary'] as String,
        normalizedAddress: r['approximate_address'] as String,
        exactLatitude: (r['public_latitude'] as num).toDouble(),
        exactLongitude: (r['public_longitude'] as num).toDouble(),
        publicLatitude: (r['public_latitude'] as num).toDouble(),
        publicLongitude: (r['public_longitude'] as num).toDouble(),
        status: OccurrenceStatus.fromWire(r['status'] as String?),
        priority: OccurrencePriority.fromWire(r['priority'] as String?),
        supportCount: (r['support_count'] as int?) ?? 1,
        attachments: const [],
        history: const [],
        comments: const [],
        slaDueAt: created.add(const Duration(hours: 24)),
        createdAt: created,
        updatedAt: DateTime.parse(r['updated_at'] as String),
      );
    }).toList(growable: false);
  }

  @override
  Future<List<Occurrence>> getMyOccurrences(String citizenId) async {
    final rows = await _client
        .from('occurrences')
        .select(
          'id,municipality_id,protocol,client_request_id,citizen_id,category_id,subcategory_id,department_id,neighborhood_id,title,description,normalized_address,reference_point,exact_latitude,exact_longitude,public_latitude,public_longitude,status,priority,support_count,sla_triage_due_at,created_at,updated_at',
        )
        .eq('citizen_id', citizenId)
        .order('created_at', ascending: false);
    return (rows as List<dynamic>).map((raw) {
      final r = raw as Map<String, dynamic>;
      final created = DateTime.parse(r['created_at'] as String);
      return Occurrence(
        id: r['id'] as String,
        municipalityId: r['municipality_id'] as String,
        protocol: r['protocol'] as String,
        clientRequestId: r['client_request_id'] as String,
        citizenId: r['citizen_id'] as String,
        citizenName: 'Você',
        citizenPhone: '',
        categoryId: r['category_id'] as String,
        subcategoryId: r['subcategory_id'] as String?,
        departmentId: r['department_id'] as String?,
        neighborhoodId: (r['neighborhood_id'] as String?) ?? '',
        title: r['title'] as String,
        description: r['description'] as String,
        normalizedAddress: r['normalized_address'] as String,
        referencePoint: r['reference_point'] as String?,
        exactLatitude: (r['exact_latitude'] as num).toDouble(),
        exactLongitude: (r['exact_longitude'] as num).toDouble(),
        publicLatitude: (r['public_latitude'] as num).toDouble(),
        publicLongitude: (r['public_longitude'] as num).toDouble(),
        status: OccurrenceStatus.fromWire(r['status'] as String?),
        priority: OccurrencePriority.fromWire(r['priority'] as String?),
        supportCount: (r['support_count'] as int?) ?? 1,
        attachments: const [],
        history: const [],
        comments: const [],
        slaDueAt: r['sla_triage_due_at'] != null
            ? DateTime.parse(r['sla_triage_due_at'] as String)
            : created.add(const Duration(hours: 24)),
        createdAt: created,
        updatedAt: DateTime.parse(r['updated_at'] as String),
      );
    }).toList(growable: false);
  }

  @override
  Future<Occurrence?> getOccurrenceById(String id) =>
      _offlineCache.getOccurrenceById(id);

  @override
  Future<Occurrence?> findByProtocol(String protocol) =>
      _offlineCache.findByProtocol(protocol);

  @override
  Future<List<Occurrence>> findNearbyDuplicates({
    required String municipalityId,
    required String categoryId,
    required double latitude,
    required double longitude,
    double radiusMeters = 85,
  }) async {
    final res = await _client.rpc<List<dynamic>>(
      'find_nearby_occurrences',
      params: {
        'p_municipality_id': municipalityId,
        'p_category_id': categoryId,
        'p_latitude': latitude,
        'p_longitude': longitude,
        'p_radius_meters': radiusMeters.round(),
      },
    );
    return res.map((raw) {
      final r = raw as Map<String, dynamic>;
      final created = DateTime.parse(r['created_at'] as String);
      return Occurrence(
        id: r['occurrence_id'] as String,
        municipalityId: municipalityId,
        protocol: r['protocol'] as String,
        clientRequestId: r['occurrence_id'] as String,
        citizenId: '',
        citizenName: 'Morador',
        citizenPhone: '',
        categoryId: categoryId,
        neighborhoodId: '',
        title: r['title'] as String,
        description: r['approximate_address'] as String,
        normalizedAddress: r['approximate_address'] as String,
        exactLatitude: latitude,
        exactLongitude: longitude,
        publicLatitude: latitude,
        publicLongitude: longitude,
        status: OccurrenceStatus.fromWire(r['status'] as String?),
        priority: OccurrencePriority.medium,
        supportCount: (r['support_count'] as int?) ?? 1,
        attachments: const [],
        history: const [],
        comments: const [],
        slaDueAt: created.add(const Duration(hours: 24)),
        createdAt: created,
        updatedAt: created,
      );
    }).toList(growable: false);
  }

  @override
  Future<AppResult<Occurrence>> createOccurrence(
    CreateOccurrenceDraft draft,
  ) async {
    if (isOfflineSimulated) {
      return _offlineCache.createOccurrence(draft);
    }
    try {
      final muni = await getActiveMunicipality();
      final res = await _client.rpc<Map<String, dynamic>>(
        'create_occurrence_idempotent',
        params: {
          'p_client_request_id': draft.clientRequestId,
          'p_municipality_id': muni.id,
          'p_category_id': draft.categoryId,
          'p_subcategory_id': draft.subcategoryId,
          'p_neighborhood_id': draft.neighborhoodId,
          'p_title': draft.title,
          'p_description': draft.description,
          'p_normalized_address': draft.normalizedAddress,
          'p_reference_point': draft.referencePoint,
          'p_latitude': draft.latitude,
          'p_longitude': draft.longitude,
        },
      );

      final user = _client.auth.currentUser;
      final occId = res['id'] as String;
      // Upload de anexos ao bucket privado <user_id>/<occurrence_id>/<att_id>.<ext>
      if (user != null) {
        for (final att in draft.attachments) {
          final bytes = att.bytes;
          if (bytes != null) {
            final mime = (att.mimeType != null && att.mimeType!.isNotEmpty)
                ? att.mimeType!
                : (att.isVideo ? 'video/mp4' : 'image/jpeg');
            final ext = switch (mime.toLowerCase()) {
              'video/webm' => 'webm',
              'video/quicktime' => 'mov',
              'image/png' => 'png',
              'image/webp' => 'webp',
              _ => att.isVideo ? 'mp4' : 'jpg',
            };
            final path = '${user.id}/$occId/${att.id}.$ext';
            await _client.storage.from('occurrence-attachments').uploadBinary(
                  path,
                  bytes,
                  fileOptions: FileOptions(contentType: mime),
                );
            await _client.from('occurrence_attachments').insert({
              'occurrence_id': occId,
              'uploaded_by': user.id,
              'storage_path': path,
              'mime_type': mime,
              'size_bytes': bytes.length,
            });
          }
        }
      }

      final created = Occurrence(
        id: occId,
        municipalityId: muni.id,
        protocol: res['protocol'] as String,
        clientRequestId: draft.clientRequestId,
        citizenId: user?.id ?? '',
        citizenName: 'Você',
        citizenPhone: '',
        categoryId: draft.categoryId,
        subcategoryId: draft.subcategoryId,
        neighborhoodId: draft.neighborhoodId,
        title: draft.title,
        description: draft.description,
        normalizedAddress: draft.normalizedAddress,
        referencePoint: draft.referencePoint,
        exactLatitude: draft.latitude,
        exactLongitude: draft.longitude,
        publicLatitude: draft.latitude,
        publicLongitude: draft.longitude,
        status: OccurrenceStatus.fromWire(res['status'] as String?),
        priority: OccurrencePriority.medium,
        supportCount: 1,
        supportedByCurrentUser: true,
        attachments: draft.attachments,
        history: const [],
        comments: const [],
        slaDueAt: DateTime.now().add(const Duration(hours: 24)),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      return AppSuccess(created);
    } catch (_) {
      return const AppError(
        AppFailure('Não foi possível enviar ao servidor. Tente novamente.'),
      );
    }
  }

  @override
  Future<AppResult<int>> toggleSupport(String occurrenceId) async {
    try {
      final count = await _client.rpc<int>(
        'toggle_occurrence_support',
        params: {'p_occurrence_id': occurrenceId},
      );
      return AppSuccess(count);
    } catch (_) {
      return const AppError(AppFailure('Entre na sua conta para apoiar.'));
    }
  }

  @override
  Future<AppResult<void>> addCitizenComplement({
    required String occurrenceId,
    required String message,
    MediaAttachment? attachment,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return const AppError(AppFailure('Sessão expirada.'));
    await _client.from('occurrence_comments').insert({
      'occurrence_id': occurrenceId,
      'author_id': user.id,
      'body': message.trim(),
      'is_internal': false,
    });
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> submitFeedback({
    required String occurrenceId,
    required bool problemResolved,
    required int rating,
    String? comment,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return const AppError(AppFailure('Sessão expirada.'));
    await _client.from('feedbacks').insert({
      'occurrence_id': occurrenceId,
      'user_id': user.id,
      'problem_resolved': problemResolved,
      'rating': rating,
      'comment': comment?.trim(),
      'requests_reopen': !problemResolved,
    });
    if (!problemResolved) {
      await reopenOccurrence(
        occurrenceId: occurrenceId,
        reason: comment ?? 'Problema persistente reportado na avaliação.',
      );
    }
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> reopenOccurrence({
    required String occurrenceId,
    required String reason,
  }) async {
    await _client.rpc<void>(
      'reopen_occurrence_by_citizen',
      params: {'p_occurrence_id': occurrenceId, 'p_reason': reason},
    );
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> reportAbuse({
    required String occurrenceId,
    required String reason,
    String? details,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return const AppError(AppFailure('Sessão expirada.'));
    await _client.from('abuse_reports').insert({
      'occurrence_id': occurrenceId,
      'reporter_id': user.id,
      'reason': reason,
      'details': details,
    });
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
    await _client.rpc<void>(
      'triage_occurrence',
      params: {
        'p_occurrence_id': occurrenceId,
        'p_new_status': newStatus.wireName,
        'p_priority': priority.wireName,
        'p_department_id': departmentId,
        'p_reason': reason,
        'p_public_note': publicNote,
      },
    );
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> addStaffComment({
    required String occurrenceId,
    required String body,
    required bool isInternal,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return const AppError(AppFailure('Sessão expirada.'));
    await _client.from('occurrence_comments').insert({
      'occurrence_id': occurrenceId,
      'author_id': user.id,
      'body': body.trim(),
      'is_internal': isInternal,
    });
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> linkDuplicate({
    required String primaryOccurrenceId,
    required String duplicateOccurrenceId,
    required String reason,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return const AppError(AppFailure('Sessão expirada.'));
    await _client.from('duplicate_links').insert({
      'primary_occurrence_id': primaryOccurrenceId,
      'duplicate_occurrence_id': duplicateOccurrenceId,
      'linked_by': user.id,
      'link_reason': reason,
    });
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> reviewAiSuggestion({
    required String occurrenceId,
    required String decision,
  }) =>
      _offlineCache.reviewAiSuggestion(
        occurrenceId: occurrenceId,
        decision: decision,
      );

  @override
  Future<AppResult<void>> createAnnouncement({
    required String title,
    required String body,
    required String originLabel,
    required String category,
  }) async {
    final muni = await getActiveMunicipality();
    await _client.from('announcements').insert({
      'municipality_id': muni.id,
      'title': title.trim(),
      'body': body.trim(),
      'origin_label': originLabel.trim(),
      'category': category,
    });
    return const AppSuccess(null);
  }

  @override
  Future<List<AbuseReport>> getAbuseReports() => _offlineCache.getAbuseReports();

  @override
  Future<AppResult<void>> resolveAbuseReport({
    required String reportId,
    required bool hideOccurrence,
  }) =>
      _offlineCache.resolveAbuseReport(
        reportId: reportId,
        hideOccurrence: hideOccurrence,
      );

  @override
  Future<List<WorkOrder>> getWorkOrders(String municipalityId) =>
      _offlineCache.getWorkOrders(municipalityId);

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
    final res = await _client.rpc<Map<String, dynamic>>(
      'create_work_order',
      params: {
        'p_occurrence_id': occurrenceId,
        'p_department_id': departmentId,
        'p_team_id': teamId,
        'p_assigned_user_id': null,
        'p_title': title,
        'p_instructions': instructions,
        'p_priority': priority.wireName,
        'p_scheduled_for': scheduledFor?.toIso8601String(),
      },
    );
    return _offlineCache.createWorkOrder(
      occurrenceId: occurrenceId,
      departmentId: departmentId,
      teamId: teamId,
      title: '${res['os_number']}: $title',
      instructions: instructions,
      priority: priority,
      scheduledFor: scheduledFor,
    );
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
    await _client.rpc<void>(
      'update_work_order_operational',
      params: {
        'p_work_order_id': workOrderId,
        'p_new_status': newStatus.wireName,
        'p_notes': notes,
        'p_impediment_reason': impedimentReason,
        'p_materials_used': materialsUsed,
      },
    );
    return const AppSuccess(null);
  }

  @override
  Future<AppResult<void>> toggleChecklistItem({
    required String workOrderId,
    required String itemId,
  }) =>
      _offlineCache.toggleChecklistItem(workOrderId: workOrderId, itemId: itemId);

  @override
  Future<List<AppNotification>> getNotifications() async {
    final user = _client.auth.currentUser;
    if (user == null) return const [];
    final rows = await _client
        .from('notifications')
        .select('id,title,body,route,is_read,created_at')
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    return (rows as List<dynamic>).map((raw) {
      final r = raw as Map<String, dynamic>;
      return AppNotification(
        id: r['id'] as String,
        title: r['title'] as String,
        body: r['body'] as String,
        route: r['route'] as String,
        isRead: (r['is_read'] as bool?) ?? false,
        createdAt: DateTime.parse(r['created_at'] as String),
      );
    }).toList(growable: false);
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    await _client
        .from('notifications')
        .update({'is_read': true, 'read_at': DateTime.now().toIso8601String()})
        .eq('id', notificationId);
  }

  @override
  Future<List<AuditLogEntry>> getAuditLogs() => _offlineCache.getAuditLogs();

  @override
  Future<int> getPendingSyncCount() => _offlineCache.getPendingSyncCount();

  @override
  Future<AppResult<int>> syncPendingQueue() => _offlineCache.syncPendingQueue();

  @override
  String? get preferredNeighborhoodId => _offlineCache.preferredNeighborhoodId;

  @override
  Future<void> setPreferredNeighborhood(String? neighborhoodId) =>
      _offlineCache.setPreferredNeighborhood(neighborhoodId);

  @override
  Set<String> get followedOccurrenceIds => _offlineCache.followedOccurrenceIds;

  @override
  Future<AppResult<bool>> toggleFollowOccurrence(String occurrenceId) =>
      _offlineCache.toggleFollowOccurrence(occurrenceId);

  @override
  Future<AppResult<int>> bulkTriageOccurrences({
    required List<String> occurrenceIds,
    required OccurrenceStatus newStatus,
    required OccurrencePriority priority,
    required String? departmentId,
    required String reason,
  }) async {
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
    final muni = await getActiveMunicipality();
    if (id != null) {
      await _client.from('categories').update({
        'name': name.trim(),
        'description': description.trim(),
        'default_department_id': defaultDepartmentId,
        'default_priority': defaultPriority.wireName,
        'triage_sla_hours': triageSlaHours,
        'is_active': isActive,
      }).eq('id', id);
      return _offlineCache.upsertCategory(
        id: id,
        name: name,
        description: description,
        defaultDepartmentId: defaultDepartmentId,
        defaultPriority: defaultPriority,
        triageSlaHours: triageSlaHours,
        isActive: isActive,
      );
    }
    final slug = name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    await _client.from('categories').insert({
      'municipality_id': muni.id,
      'slug': slug.isEmpty ? 'categoria' : slug,
      'name': name.trim(),
      'description': description.trim(),
      'default_department_id': defaultDepartmentId,
      'default_priority': defaultPriority.wireName,
      'triage_sla_hours': triageSlaHours,
      'is_active': isActive,
    });
    return _offlineCache.upsertCategory(
      name: name,
      description: description,
      defaultDepartmentId: defaultDepartmentId,
      defaultPriority: defaultPriority,
      triageSlaHours: triageSlaHours,
      isActive: isActive,
    );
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
    final muni = await getActiveMunicipality();
    if (id != null) {
      await _client.from('teams').update({
        'name': name.trim(),
        'department_id': departmentId,
        'service_area': serviceArea.trim(),
        'is_active': isActive,
      }).eq('id', id);
      return _offlineCache.upsertTeam(
        id: id,
        name: name,
        departmentId: departmentId,
        leaderName: leaderName,
        serviceArea: serviceArea,
        memberCount: memberCount,
        isActive: isActive,
      );
    }
    await _client.from('teams').insert({
      'municipality_id': muni.id,
      'department_id': departmentId,
      'name': name.trim(),
      'service_area': serviceArea.trim(),
      'is_active': isActive,
    });
    return _offlineCache.upsertTeam(
      name: name,
      departmentId: departmentId,
      leaderName: leaderName,
      serviceArea: serviceArea,
      memberCount: memberCount,
      isActive: isActive,
    );
  }

  @override
  Future<AppResult<void>> toggleAnnouncementPin(String announcementId) async {
    final rows = await _client
        .from('announcements')
        .select('is_pinned')
        .eq('id', announcementId)
        .limit(1);
    final list = rows as List<dynamic>;
    if (list.isNotEmpty) {
      final current = (list.first as Map<String, dynamic>)['is_pinned'] as bool? ?? false;
      await _client
          .from('announcements')
          .update({'is_pinned': !current})
          .eq('id', announcementId);
    }
    return const AppSuccess(null);
  }

  @override
  Future<DashboardMetrics> getDashboardMetrics(String municipalityId) =>
      _offlineCache.getDashboardMetrics(municipalityId);
}
