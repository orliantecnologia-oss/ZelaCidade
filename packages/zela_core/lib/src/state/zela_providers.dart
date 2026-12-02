import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import '../data/pilot_zela_repository.dart';
import '../data/supabase_zela_repository.dart';
import '../data/zela_repository.dart';
import '../models/domain_models.dart';
import '../models/enums.dart';

/// Configuração global sobrescrevível no `ProviderScope` de cada app.
final appConfigProvider = Provider<AppConfig>((ref) {
  return AppConfig.fromCompileTime(appTitle: 'ZelaCidade');
});

/// Repositório ativo (Supabase quando configurado; caso contrário Motor Piloto Local).
final zelaRepositoryProvider = Provider<ZelaRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (ZelaBootstrap.isSupabaseActive && config.hasSupabaseCredentials) {
    return SupabaseZelaRepository(
      client: Supabase.instance.client,
      defaultMunicipalitySlug: config.municipalitySlug,
    );
  }
  return PilotZelaRepository();
});

/// Contador de revisão para atualizar providers derivados após mutações.
class DataRevisionNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state = state + 1;
}

final dataRevisionProvider = NotifierProvider<DataRevisionNotifier, int>(
  DataRevisionNotifier.new,
);

/// Controle de Tema Claro (padrão conforme pedido) vs Tema Escuro.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.light;

  void toggle() {
    state = state == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
  }

  void setMode(ThemeMode mode) => state = mode;
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Modo offline simulado / detectado para testes e resiliência de campo.
class OfflineModeNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(zelaRepositoryProvider).isOfflineSimulated;

  void setOffline(bool value) {
    ref.read(zelaRepositoryProvider).setOfflineSimulated(value);
    state = value;
    ref.read(dataRevisionProvider.notifier).bump();
  }
}

final offlineModeProvider = NotifierProvider<OfflineModeNotifier, bool>(
  OfflineModeNotifier.new,
);

/// Sessão do usuário autenticado (null = Visitante).
class SessionNotifier extends AsyncNotifier<UserProfile?> {
  @override
  Future<UserProfile?> build() async {
    ref.watch(dataRevisionProvider);
    return ref.read(zelaRepositoryProvider).getCurrentUser();
  }

  Future<AppResult<UserProfile>> signIn({
    required String identifier,
    required String password,
    UserRole? preferredPilotRole,
  }) async {
    final res = await ref.read(zelaRepositoryProvider).signIn(
          identifier: identifier,
          password: password,
          preferredPilotRole: preferredPilotRole,
        );
    if (res is AppSuccess<UserProfile>) {
      state = AsyncData(res.value);
      ref.read(dataRevisionProvider.notifier).bump();
    }
    return res;
  }

  Future<AppResult<UserProfile>> registerCitizen({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) async {
    final res = await ref.read(zelaRepositoryProvider).registerCitizen(
          fullName: fullName,
          phone: phone,
          email: email,
          password: password,
        );
    if (res is AppSuccess<UserProfile>) {
      state = AsyncData(res.value);
      ref.read(dataRevisionProvider.notifier).bump();
    }
    return res;
  }

  Future<void> signOut() async {
    await ref.read(zelaRepositoryProvider).signOut();
    state = const AsyncData(null);
    ref.read(dataRevisionProvider.notifier).bump();
  }
}

final sessionProvider = AsyncNotifierProvider<SessionNotifier, UserProfile?>(
  SessionNotifier.new,
);

/// Município ativo (Itaperuna-RJ inicialmente).
final activeMunicipalityProvider = FutureProvider<Municipality>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.read(zelaRepositoryProvider).getActiveMunicipality();
});

final municipalitiesProvider = FutureProvider<List<Municipality>>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.read(zelaRepositoryProvider).getMunicipalities();
});

final neighborhoodsProvider = FutureProvider<List<Neighborhood>>((ref) async {
  final muni = await ref.watch(activeMunicipalityProvider.future);
  return ref.read(zelaRepositoryProvider).getNeighborhoods(muni.id);
});

final departmentsProvider = FutureProvider<List<Department>>((ref) async {
  final muni = await ref.watch(activeMunicipalityProvider.future);
  return ref.read(zelaRepositoryProvider).getDepartments(muni.id);
});

final teamsProvider = FutureProvider<List<OperationalTeam>>((ref) async {
  final muni = await ref.watch(activeMunicipalityProvider.future);
  return ref.read(zelaRepositoryProvider).getTeams(muni.id);
});

final categoriesProvider =
    FutureProvider<List<OccurrenceCategory>>((ref) async {
  final muni = await ref.watch(activeMunicipalityProvider.future);
  return ref.read(zelaRepositoryProvider).getCategories(muni.id);
});

final announcementsProvider = FutureProvider<List<Announcement>>((ref) async {
  ref.watch(dataRevisionProvider);
  final muni = await ref.watch(activeMunicipalityProvider.future);
  return ref.read(zelaRepositoryProvider).getAnnouncements(muni.id);
});

final allOccurrencesProvider = FutureProvider<List<Occurrence>>((ref) async {
  ref.watch(dataRevisionProvider);
  final muni = await ref.watch(activeMunicipalityProvider.future);
  return ref.read(zelaRepositoryProvider).getAllOccurrences(muni.id);
});

final myOccurrencesProvider = FutureProvider<List<Occurrence>>((ref) async {
  ref.watch(dataRevisionProvider);
  final user = await ref.watch(sessionProvider.future);
  if (user == null) return const [];
  return ref.read(zelaRepositoryProvider).getMyOccurrences(user.id);
});

final workOrdersProvider = FutureProvider<List<WorkOrder>>((ref) async {
  ref.watch(dataRevisionProvider);
  final muni = await ref.watch(activeMunicipalityProvider.future);
  return ref.read(zelaRepositoryProvider).getWorkOrders(muni.id);
});

final notificationsProvider =
    FutureProvider<List<AppNotification>>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.read(zelaRepositoryProvider).getNotifications();
});

final auditLogsProvider = FutureProvider<List<AuditLogEntry>>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.read(zelaRepositoryProvider).getAuditLogs();
});

final abuseReportsProvider = FutureProvider<List<AbuseReport>>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.read(zelaRepositoryProvider).getAbuseReports();
});

final pendingSyncCountProvider = FutureProvider<int>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.read(zelaRepositoryProvider).getPendingSyncCount();
});

final dashboardMetricsProvider =
    FutureProvider<DashboardMetrics>((ref) async {
  ref.watch(dataRevisionProvider);
  final muni = await ref.watch(activeMunicipalityProvider.future);
  return ref.read(zelaRepositoryProvider).getDashboardMetrics(muni.id);
});

final notificationPreferencesProvider =
    FutureProvider<NotificationPreferences>((ref) async {
  ref.watch(dataRevisionProvider);
  return ref.read(zelaRepositoryProvider).getNotificationPreferences();
});
