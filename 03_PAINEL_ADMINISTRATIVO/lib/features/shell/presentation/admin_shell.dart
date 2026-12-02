import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

/// Shell responsivo do Painel Administrativo (NavigationRail no Desktop/Tablet + NavigationBar no Mobile).
class AdminShell extends ConsumerWidget {
  const AdminShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  static const _destinations = <({String label, IconData icon})>[
    (label: 'Visão Geral', icon: LucideIcons.barChart3),
    (label: 'Triagem', icon: LucideIcons.inbox),
    (label: 'Ordens de Serviço', icon: LucideIcons.wrench),
    (label: 'Mapa', icon: LucideIcons.mapPin),
    (label: 'Catálogos', icon: LucideIcons.layers),
    (label: 'Auditoria', icon: LucideIcons.shieldCheck),
  ];

  void _onSelect(int index) {
    HapticFeedback.lightImpact();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    final muni = ref.watch(activeMunicipalityProvider).asData?.value;
    final user = ref.watch(sessionProvider).asData?.value;
    final metrics = ref.watch(dashboardMetricsProvider).asData?.value;
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 1024;
    final isTablet = width >= 640 && width < 1024;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: primary,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                LucideIcons.building2,
                size: 18,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ZelaCidade Admin • ${muni?.displayCity ?? 'Itaperuna • RJ'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    '${muni?.institutionalMode.shortBadge ?? 'Plataforma Independente'} • ${user?.role.label ?? 'Equipe de Gestão'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if ((metrics?.overdueSla ?? 0) > 0 && width >= 640)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                tooltip: 'Ir para a fila de triagem',
                backgroundColor: tokens.dangerBg,
                side: BorderSide(color: tokens.danger.withValues(alpha: 0.3)),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  _onSelect(1);
                },
                label: Text(
                  '${metrics!.overdueSla} SLA vencido(s)',
                  style: Theme.of(context).textTheme.labelSmall?.tabular.copyWith(
                        color: tokens.danger,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ),
          if (!isDesktop && !isTablet)
            IconButton(
              tooltip: 'Auditoria e exportação CSV',
              onPressed: () => _onSelect(5),
              icon: Icon(
                LucideIcons.shieldCheck,
                color: navigationShell.currentIndex == 5 ? primary : null,
              ),
            ),
          IconButton(
            tooltip: 'Alternar tema claro/escuro',
            onPressed: () {
              HapticFeedback.selectionClick();
              ref.read(themeModeProvider.notifier).toggle();
            },
            icon: Icon(
              ref.watch(themeModeProvider) == ThemeMode.dark
                  ? LucideIcons.sun
                  : LucideIcons.moon,
            ),
          ),
          IconButton(
            tooltip: 'Sair do painel',
            onPressed: () async {
              FocusManager.instance.primaryFocus?.unfocus();
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Sair do painel administrativo?'),
                  content: const Text(
                    'Você será desconectado e redirecionado para a tela de acesso.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text('Cancelar'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text('Sair'),
                    ),
                  ],
                ),
              );
              if (confirm != true || !context.mounted) return;
              await ref.read(sessionProvider.notifier).signOut();
              if (!context.mounted) return;
              context.go('/login');
            },
            icon: const Icon(LucideIcons.logOut),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Row(
        children: [
          if (isDesktop || isTablet)
            NavigationRail(
              extended: isDesktop,
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _onSelect,
              destinations: [
                for (final d in _destinations)
                  NavigationRailDestination(
                    icon: Icon(d.icon, size: 20),
                    label: Text(d.label),
                  ),
              ],
            ),
          if (isDesktop || isTablet) const VerticalDivider(width: 1),
          Expanded(child: navigationShell),
        ],
      ),
      bottomNavigationBar: (!isDesktop && !isTablet)
          ? NavigationBar(
              selectedIndex: navigationShell.currentIndex.clamp(0, 4),
              onDestinationSelected: _onSelect,
              destinations: [
                for (final d in _destinations.take(5))
                  NavigationDestination(
                    icon: Icon(d.icon, size: 20),
                    label: d.label,
                  ),
              ],
            )
          : null,
    );
  }
}
