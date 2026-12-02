import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

/// Central de Notificações (A35-A36).
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifAsync = ref.watch(notificationsProvider);
    final tokens = context.tokens;
    final unreadList = notifAsync.asData?.value
            .where((n) => !n.isRead)
            .toList(growable: false) ??
        const <AppNotification>[];

    return Title(
      title: 'Notificações • ZelaCidade',
      color: Theme.of(context).colorScheme.primary,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Central de notificações'),
          actions: [
            if (unreadList.isNotEmpty)
              IconButton(
                tooltip: 'Marcar todas as notificações como lidas',
                icon: const Icon(LucideIcons.checkCheck),
                onPressed: () async {
                  final repo = ref.read(zelaRepositoryProvider);
                  for (final n in unreadList) {
                    await repo.markNotificationRead(n.id);
                  }
                  if (!context.mounted) return;
                  await HapticFeedback.selectionClick();
                  ref.read(dataRevisionProvider.notifier).bump();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Todas as notificações marcadas como lidas.'),
                    ),
                  );
                },
              ),
          ],
        ),
        body: notifAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: AppSkeletonList(),
          ),
          error: (_, _) => AppErrorView(
            message: 'Não foi possível carregar suas notificações.',
            onRetry: () => ref.read(dataRevisionProvider.notifier).bump(),
          ),
          data: (list) {
            if (list.isEmpty) {
              return const AppEmptyState(
                title: 'Nenhuma notificação por enquanto',
                subtitle:
                    'Você será avisado aqui sempre que um protocolo mudar de etapa.',
                icon: LucideIcons.bell,
              );
            }

            return Scrollbar(
              child: ListView.separated(
                padding: edgeToEdgeScrollPadding(context, horizontal: 16),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = list[index];
                  final primary = Theme.of(context).colorScheme.primary;
                  return AppPressable(
                    key: ValueKey(item.id),
                    semanticLabel:
                        '${item.isRead ? 'Lida' : 'Não lida'}. ${item.title}. ${item.body}. ${AppFormatters.dateTime(item.createdAt)}',
                    onTap: () async {
                      await HapticFeedback.lightImpact();
                      await ref
                          .read(zelaRepositoryProvider)
                          .markNotificationRead(item.id);
                      ref.read(dataRevisionProvider.notifier).bump();
                      if (context.mounted) {
                        await context.push(item.route);
                      }
                    },
                    child: AppCard(
                      backgroundColor: item.isRead
                          ? tokens.surfaceElevated
                          : tokens.civicTint,
                      borderColor:
                          item.isRead ? tokens.borderSubtle : tokens.civicBorder,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: item.isRead
                                  ? tokens.surfaceMuted
                                  : tokens.primarySoft,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Icon(
                              LucideIcons.bell,
                              size: 18,
                              color: item.isRead ? tokens.textMuted : primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall,
                                      ),
                                    ),
                                    if (!item.isRead)
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: primary,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item.body,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  AppFormatters.dateTime(item.createdAt),
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.tabular,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
