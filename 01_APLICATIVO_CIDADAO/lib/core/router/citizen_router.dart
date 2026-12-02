import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_screen.dart';
import '../../features/home/presentation/citizen_shell.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/notifications/presentation/announcements_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/occurrences/presentation/my_requests_screen.dart';
import '../../features/occurrences/presentation/occurrence_detail_screen.dart';
import '../../features/onboarding/presentation/welcome_screen.dart';
import '../../features/profile/presentation/help_and_legal_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/public_map/presentation/public_map_screen.dart';
import '../../features/report/presentation/report_occurrence_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'citizenRoot');

/// Notifier para acionar scroll-to-top ao tocar novamente na aba ativa.
class TabReselectNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void trigger() => state = state + 1;
}

final tabReselectProvider = NotifierProvider<TabReselectNotifier, int>(
  TabReselectNotifier.new,
);

/// Provedor único e estável de roteamento do Aplicativo do Cidadão.
final citizenRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/welcome',
    routes: [
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/auth',
        builder: (context, state) {
          final mode = state.uri.queryParameters['mode'] ?? 'login';
          final returnTo = state.uri.queryParameters['from'];
          return AuthScreen(
            initialRegister: mode == 'register',
            returnRoute: returnTo,
          );
        },
      ),
      GoRoute(
        path: '/report',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ReportOccurrenceScreen(),
      ),
      GoRoute(
        path: '/occurrences/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return OccurrenceDetailScreen(occurrenceId: id);
        },
      ),
      GoRoute(
        path: '/requests',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const MyRequestsScreen(),
      ),
      GoRoute(
        path: '/announcements',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AnnouncementsScreen(),
      ),
      GoRoute(
        path: '/help',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const HelpAndLegalScreen(initialTab: 0),
      ),
      GoRoute(
        path: '/legal',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final tab = int.tryParse(state.uri.queryParameters['tab'] ?? '1') ?? 1;
          return HelpAndLegalScreen(initialTab: tab);
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return CitizenShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/map',
                builder: (context, state) => const PublicMapScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/notifications',
                builder: (context, state) => const NotificationsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
