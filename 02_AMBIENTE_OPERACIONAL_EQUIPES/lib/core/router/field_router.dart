import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/field_login_screen.dart';
import '../../features/tasks/presentation/field_home_screen.dart';
import '../../features/tasks/presentation/field_map_and_sync_screen.dart';
import '../../features/tasks/presentation/work_order_detail_screen.dart';

final _fieldRootKey = GlobalKey<NavigatorState>(debugLabel: 'fieldRoot');

final fieldRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _fieldRootKey,
    initialLocation: '/login',
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const FieldLoginScreen(),
      ),
      GoRoute(
        path: '/tasks',
        builder: (context, state) => const FieldHomeScreen(),
      ),
      GoRoute(
        path: '/tasks/map',
        builder: (context, state) => const FieldMapAndSyncScreen(),
      ),
      GoRoute(
        path: '/work-orders/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return WorkOrderDetailScreen(workOrderId: id);
        },
      ),
    ],
  );
});
