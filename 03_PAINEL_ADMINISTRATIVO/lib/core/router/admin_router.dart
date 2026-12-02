import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/admin_login_screen.dart';
import '../../features/catalog/presentation/catalog_and_config_screen.dart';
import '../../features/dashboard/presentation/executive_dashboard_screen.dart';
import '../../features/governance/presentation/governance_and_export_screen.dart';
import '../../features/map/presentation/admin_operational_map_screen.dart';
import '../../features/shell/presentation/admin_shell.dart';
import '../../features/triage/presentation/admin_occurrence_detail_screen.dart';
import '../../features/triage/presentation/occurrences_triage_screen.dart';
import '../../features/work_orders/presentation/work_orders_control_screen.dart';

final _rootNavKey = GlobalKey<NavigatorState>();

final adminRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavKey,
    initialLocation: '/login',
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const AdminLoginScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AdminShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const ExecutiveDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/triage',
                builder: (context, state) => const OccurrencesTriageScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/work-orders',
                builder: (context, state) => const WorkOrdersControlScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/map',
                builder: (context, state) =>
                    const AdminOperationalMapScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/catalog',
                builder: (context, state) => const CatalogAndConfigScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/governance',
                builder: (context, state) =>
                    const GovernanceAndExportScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/occurrences/:id',
        parentNavigatorKey: _rootNavKey,
        builder: (context, state) => AdminOccurrenceDetailScreen(
          occurrenceId: state.pathParameters['id'] ?? '',
        ),
      ),
    ],
  );
});
