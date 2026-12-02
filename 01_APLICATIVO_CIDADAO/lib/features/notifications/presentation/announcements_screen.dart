import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

/// Comunicados Institucionais e da Plataforma (Seção 4.12 / A37-A38).
class AnnouncementsScreen extends ConsumerWidget {
  const AnnouncementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncList = ref.watch(announcementsProvider);
    final tokens = context.tokens;

    return Title(
      title: 'Comunicados • ZelaCidade',
      color: Theme.of(context).colorScheme.primary,
      child: Scaffold(
        appBar: AppBar(title: const Text('Comunicados')),
        body: asyncList.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: AppSkeletonList(),
          ),
          error: (_, _) => AppErrorView(
            message: 'Não foi possível carregar os comunicados.',
            onRetry: () => ref.read(dataRevisionProvider.notifier).bump(),
          ),
          data: (list) {
            if (list.isEmpty) {
              return const AppEmptyState(
                title: 'Sem comunicados no momento',
                subtitle:
                    'Avisos de manutenção, orientações e notas institucionais aparecerão aqui.',
                icon: LucideIcons.megaphone,
              );
            }
            return Scrollbar(
              child: ListView.separated(
                padding: edgeToEdgeScrollPadding(context, horizontal: 16),
                itemCount: list.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return CristoItaperunaHero(
                      minHeight: 176,
                      borderRadius: 22,
                      imageAlignment: const Alignment(0.0, -0.25),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 72, 18, 18),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Comunicados de Itaperuna',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Notas operacionais, alertas preventivos e transparência local.',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.92),
                                  ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  final item = list[index - 1];
                  return AppCard(
                    backgroundColor:
                        item.isPinned ? tokens.civicTint : tokens.surfaceElevated,
                    borderColor:
                        item.isPinned ? tokens.civicBorder : tokens.borderSubtle,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              LucideIcons.megaphone,
                              size: 16,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item.originLabel,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                    ),
                              ),
                            ),
                            Text(
                              AppFormatters.shortDate(item.publishedAt),
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.tabular,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          item.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.body,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: tokens.textPrimary,
                              ),
                        ),
                      ],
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
