import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

/// Shell responsivo do Painel Administrativo (NavigationRail no Desktop/Tablet + NavigationBar no Mobile)
/// com Busca Global rápida (`Ctrl+K` / botão Buscar).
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

  Future<void> _openGlobalSearch(BuildContext context, WidgetRef ref) async {
    final occurrences =
        ref.read(allOccurrencesProvider).asData?.value ?? const <Occurrence>[];
    final workOrders =
        ref.read(workOrdersProvider).asData?.value ?? const <WorkOrder>[];
    final ctrl = TextEditingController();

    final target = await showDialog<({int? branch, String? pushRoute})>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dCtx, setDialogState) {
          final q = ctrl.text.trim().toLowerCase();
          final matchedOccs = occurrences
              .where(
                (o) =>
                    q.isEmpty ||
                    o.protocol.toLowerCase().contains(q) ||
                    o.title.toLowerCase().contains(q) ||
                    o.normalizedAddress.toLowerCase().contains(q),
              )
              .take(5)
              .toList(growable: false);
          final matchedWos = workOrders
              .where(
                (w) =>
                    q.isEmpty ||
                    w.osNumber.toLowerCase().contains(q) ||
                    w.title.toLowerCase().contains(q) ||
                    w.neighborhoodName.toLowerCase().contains(q),
              )
              .take(4)
              .toList(growable: false);

          return AlertDialog(
            title: Row(
              children: [
                Icon(
                  LucideIcons.search,
                  size: 19,
                  color: Theme.of(dCtx).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                const Expanded(child: Text('Busca rápida do painel')),
              ],
            ),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560, maxHeight: 440),
              child: SizedBox(
                width: 560,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: ctrl,
                      autofocus: true,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Buscar protocolo, OS, endereço ou módulo',
                        hintText: 'Ex.: ZC-2026, OS-2026, buraco, Centro...',
                        prefixIcon: Icon(LucideIcons.search, size: 17),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          if (q.isEmpty) ...[
                            Text(
                              'Acesso direto aos módulos',
                              style: Theme.of(dCtx).textTheme.labelSmall,
                            ),
                            const SizedBox(height: 4),
                            for (var i = 0; i < _destinations.length; i++)
                              ListTile(
                                dense: true,
                                leading: Icon(_destinations[i].icon, size: 18),
                                title: Text(_destinations[i].label),
                                trailing: const Icon(
                                  LucideIcons.arrowRight,
                                  size: 15,
                                ),
                                onTap: () => Navigator.of(dCtx)
                                    .pop((branch: i, pushRoute: null)),
                              ),
                            const Divider(),
                          ],
                          if (matchedOccs.isNotEmpty) ...[
                            Text(
                              'Ocorrências (${matchedOccs.length})',
                              style: Theme.of(dCtx).textTheme.labelSmall,
                            ),
                            const SizedBox(height: 4),
                            for (final occ in matchedOccs)
                              ListTile(
                                dense: true,
                                leading: const Icon(
                                  LucideIcons.fileText,
                                  size: 18,
                                ),
                                title: Text(
                                  '${occ.protocol} • ${occ.title}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  '${occ.status.label} • ${occ.normalizedAddress}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onTap: () => Navigator.of(dCtx).pop((
                                  branch: null,
                                  pushRoute: '/occurrences/${occ.id}',
                                )),
                              ),
                          ],
                          if (matchedWos.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Ordens de Serviço (${matchedWos.length})',
                              style: Theme.of(dCtx).textTheme.labelSmall,
                            ),
                            const SizedBox(height: 4),
                            for (final wo in matchedWos)
                              ListTile(
                                dense: true,
                                leading: const Icon(
                                  LucideIcons.wrench,
                                  size: 18,
                                ),
                                title: Text(
                                  '${wo.osNumber} • ${wo.title}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  '${wo.status.label} • ${wo.neighborhoodName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onTap: () => Navigator.of(dCtx)
                                    .pop((branch: 2, pushRoute: null)),
                              ),
                          ],
                          if (matchedOccs.isEmpty && matchedWos.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Text(
                                'Nenhum protocolo ou ordem de serviço encontrado.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dCtx).pop(),
                child: const Text('Fechar'),
              ),
            ],
          );
        },
      ),
    );
    ctrl.dispose();

    if (target == null || !context.mounted) return;
    if (target.pushRoute != null) {
      await context.push(target.pushRoute!);
    } else if (target.branch != null) {
      _onSelect(target.branch!);
    }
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

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
            _openGlobalSearch(context, ref),
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () =>
            _openGlobalSearch(context, ref),
      },
      child: Focus(
        autofocus: false,
        child: Scaffold(
          appBar: AppBar(
            titleSpacing: 16,
            title: Row(
              children: [
                ExcludeSemantics(
                  child: Container(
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
              if (width >= 780)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: OutlinedButton.icon(
                    onPressed: () => _openGlobalSearch(context, ref),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    icon: const Icon(LucideIcons.search, size: 15),
                    label: const Text('Buscar (Ctrl+K)'),
                  ),
                )
              else
                IconButton(
                  tooltip: 'Busca rápida no painel',
                  onPressed: () => _openGlobalSearch(context, ref),
                  icon: const Icon(LucideIcons.search),
                ),
              if ((metrics?.overdueSla ?? 0) > 0 && width >= 640)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    tooltip: 'Ir para a fila de triagem',
                    backgroundColor: tokens.dangerBg,
                    side: BorderSide(color: tokens.danger.withValues(alpha: 0.3)),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      _onSelect(1);
                    },
                    label: Text(
                      '${metrics!.overdueSla} SLA vencido(s)',
                      style:
                          Theme.of(context).textTheme.labelSmall?.tabular.copyWith(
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
        ),
      ),
    );
  }
}
