import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

import '../../../core/router/citizen_router.dart';

/// Shell principal com barra inferior moderna (Início, Mapa, + central, Notificações, Perfil),
/// NavigationRail em telas largas (>=640dp) e banner honesto de sincronização offline.
class CitizenShell extends ConsumerWidget {
  const CitizenShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  void _onSelectBranch(WidgetRef ref, int index) {
    HapticFeedback.lightImpact();
    if (index == navigationShell.currentIndex) {
      ref.read(tabReselectProvider.notifier).trigger();
      return;
    }
    navigationShell.goBranch(
      index,
      initialLocation: false,
    );
  }

  void _onReportTap(BuildContext context) {
    HapticFeedback.mediumImpact();
    context.push('/report');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final isOffline = ref.watch(offlineModeProvider);
    final pendingSync = ref.watch(pendingSyncCountProvider).asData?.value ?? 0;
    final unreadCount = ref
            .watch(notificationsProvider)
            .asData
            ?.value
            .where((n) => !n.isRead)
            .length ??
        0;
    final isWide = MediaQuery.sizeOf(context).width >= 640;

    return PopScope(
      canPop: navigationShell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && navigationShell.currentIndex != 0) {
          navigationShell.goBranch(0);
        }
      },
      child: Scaffold(
        body: Column(
          children: [
            if (isOffline || pendingSync > 0)
              _OfflineSyncBanner(
                isOffline: isOffline,
                pendingCount: pendingSync,
                onSyncTap: () async {
                  final res = await ref
                      .read(zelaRepositoryProvider)
                      .syncPendingQueue();
                  if (!context.mounted) return;
                  if (res is AppSuccess<int>) {
                    await HapticFeedback.mediumImpact();
                    if (!context.mounted) return;
                    ref.read(dataRevisionProvider.notifier).bump();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '${res.value} registro(s) sincronizado(s) com o servidor.',
                        ),
                      ),
                    );
                  } else if (res is AppError<int>) {
                    await HapticFeedback.heavyImpact();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(res.failure.message)),
                    );
                  }
                },
              ),
            Expanded(
              child: isWide
                  ? Row(
                      children: [
                        NavigationRail(
                          selectedIndex: navigationShell.currentIndex,
                          onDestinationSelected: (i) => _onSelectBranch(ref, i),
                          labelType: NavigationRailLabelType.all,
                          backgroundColor: tokens.surfaceElevated,
                          leading: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: FloatingActionButton(
                              heroTag: 'rail_report_btn',
                              tooltip: 'Comunicar problema urbano',
                              backgroundColor:
                                  Theme.of(context).colorScheme.primary,
                              foregroundColor:
                                  Theme.of(context).colorScheme.onPrimary,
                              elevation: 2,
                              onPressed: () => _onReportTap(context),
                              child: const Icon(LucideIcons.plus),
                            ),
                          ),
                          destinations: [
                            const NavigationRailDestination(
                              icon: Icon(LucideIcons.home),
                              label: Text('Início'),
                            ),
                            const NavigationRailDestination(
                              icon: Icon(LucideIcons.mapPin),
                              label: Text('Mapa'),
                            ),
                            NavigationRailDestination(
                              icon: Semantics(
                                label: unreadCount > 0
                                    ? '$unreadCount não lida(s)'
                                    : null,
                                child: Badge(
                                  isLabelVisible: unreadCount > 0,
                                  child: const Icon(LucideIcons.bell),
                                ),
                              ),
                              label: const Text('Notificações'),
                            ),
                            const NavigationRailDestination(
                              icon: Icon(LucideIcons.user),
                              label: Text('Perfil'),
                            ),
                          ],
                        ),
                        const VerticalDivider(width: 1),
                        Expanded(child: navigationShell),
                      ],
                    )
                  : navigationShell,
            ),
          ],
        ),
        bottomNavigationBar: isWide
            ? null
            : _ModernCitizenBottomBar(
                currentIndex: navigationShell.currentIndex,
                unreadCount: unreadCount,
                onSelect: (i) => _onSelectBranch(ref, i),
                onAddTap: () => _onReportTap(context),
              ),
      ),
    );
  }
}

class _ModernCitizenBottomBar extends StatelessWidget {
  const _ModernCitizenBottomBar({
    required this.currentIndex,
    required this.unreadCount,
    required this.onSelect,
    required this.onAddTap,
  });

  final int currentIndex;
  final int unreadCount;
  final ValueChanged<int> onSelect;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        border: Border(top: BorderSide(color: tokens.borderSubtle, width: 0.8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.05),
            blurRadius: 14,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 68),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _BottomNavSlot(
                  icon: LucideIcons.home,
                  label: 'Início',
                  selected: currentIndex == 0,
                  onTap: () => onSelect(0),
                ),
                _BottomNavSlot(
                  icon: LucideIcons.mapPin,
                  label: 'Mapa',
                  selected: currentIndex == 1,
                  onTap: () => onSelect(1),
                ),
                Expanded(
                  child: Center(
                    heightFactor: 1.0,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Tooltip(
                        message: 'Comunicar problema urbano',
                        excludeFromSemantics: true,
                        child: Semantics(
                          button: true,
                          label: 'Nova solicitação. Comunicar problema urbano.',
                          child: Material(
                            type: MaterialType.transparency,
                            child: InkWell(
                              onTap: onAddTap,
                              borderRadius: BorderRadius.circular(28),
                              focusColor: primary.withValues(alpha: 0.20),
                              child: Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: tokens.surfaceElevated,
                                    width: 3,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: primary.withValues(alpha: 0.34),
                                      blurRadius: 16,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  LucideIcons.plus,
                                  size: 26,
                                  color: onPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _BottomNavSlot(
                  icon: LucideIcons.bell,
                  label: 'Notificações',
                  selected: currentIndex == 2,
                  showBadge: unreadCount > 0,
                  badgeCount: unreadCount,
                  onTap: () => onSelect(2),
                ),
                _BottomNavSlot(
                  icon: LucideIcons.user,
                  label: 'Perfil',
                  selected: currentIndex == 3,
                  onTap: () => onSelect(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNavSlot extends StatelessWidget {
  const _BottomNavSlot({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.showBadge = false,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool showBadge;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    final color = selected ? primary : tokens.textSecondary;
    final semanticLabel = badgeCount > 0
        ? '$label, $badgeCount não lida(s)'
        : label;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: semanticLabel,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            focusColor: primary.withValues(alpha: 0.16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 68),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? tokens.primarySoft : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Badge(
                        isLabelVisible: showBadge,
                        smallSize: 8,
                        child: Icon(
                          icon,
                          size: 20,
                          color: color,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    ExcludeSemantics(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontSize: 10.5,
                              color: color,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OfflineSyncBanner extends StatelessWidget {
  const _OfflineSyncBanner({
    required this.isOffline,
    required this.pendingCount,
    required this.onSyncTap,
  });

  final bool isOffline;
  final int pendingCount;
  final VoidCallback onSyncTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Material(
      color: isOffline ? tokens.warningBg : tokens.infoBg,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Icon(
                isOffline ? LucideIcons.wifiOff : LucideIcons.upload,
                size: 16,
                color: isOffline ? tokens.warning : tokens.info,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  container: true,
                  liveRegion: true,
                  child: Text(
                    isOffline
                        ? 'Sem internet — novos envios ficam salvos na fila local ($pendingCount pendente(s)).'
                        : '$pendingCount registro(s) salvo(s) aguardando sincronização.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ),
              if (!isOffline && pendingCount > 0)
                TextButton(
                  onPressed: onSyncTap,
                  child: const Text('Sincronizar'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
