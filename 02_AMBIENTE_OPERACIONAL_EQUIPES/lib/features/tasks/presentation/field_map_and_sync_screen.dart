import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

/// E04 / E16: Mapa operacional das OS atribuídas + Fila de sincronização.
class FieldMapAndSyncScreen extends ConsumerWidget {
  const FieldMapAndSyncScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(workOrdersProvider);
    final muni = ref.watch(activeMunicipalityProvider).asData?.value ??
        ItaperunaSeed.itaperuna;
    final occurrences =
        ref.watch(allOccurrencesProvider).asData?.value ?? const <Occurrence>[];
    final categories =
        ref.watch(categoriesProvider).asData?.value ?? ItaperunaSeed.categories;

    return Title(
      title: 'Mapa de tarefas • ZelaCidade Equipes',
      color: Theme.of(context).colorScheme.primary,
      child: Scaffold(
        appBar: AppBar(title: const Text('Mapa operacional de tarefas')),
        body: ordersAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: AppSkeletonList(),
          ),
          error: (_, _) => AppErrorView(
            message: 'Não foi possível carregar o mapa de tarefas.',
            onRetry: () => ref.read(dataRevisionProvider.notifier).bump(),
          ),
          data: (orders) {
            final pending = orders.where((w) => w.pendingSync).toList();
            return RefreshIndicator(
              onRefresh: () async {
                ref.read(dataRevisionProvider.notifier).bump();
              },
              child: Scrollbar(
                child: ListView(
                  padding: edgeToEdgeScrollPadding(context, horizontal: 16),
                  children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 900),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ZelaMapCanvas(
                              centerLat: muni.centerLat,
                              centerLng: muni.centerLng,
                              zoom: 12.8,
                              occurrences: occurrences,
                              categories: categories,
                              usePublicCoordinates: false,
                              height: 310,
                              onRecenter: () {
                                HapticFeedback.lightImpact();
                              },
                              onSelectOccurrence: (occ) {
                                HapticFeedback.lightImpact();
                                WorkOrder? linkedWo;
                                for (final wo in orders) {
                                  if (wo.occurrenceId == occ.id) {
                                    linkedWo = wo;
                                    break;
                                  }
                                }
                                if (linkedWo != null) {
                                  context.push('/work-orders/${linkedWo.id}');
                                } else {
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Protocolo ${occ.protocol} ainda sem Ordem de Serviço vinculada a esta equipe.',
                                        ),
                                      ),
                                    );
                                }
                              },
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Sincronização pendente (${pending.length})',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.tabular,
                            ),
                            const SizedBox(height: 8),
                            if (pending.isEmpty)
                              const AppCard(
                                child: Row(
                                  children: [
                                    Icon(LucideIcons.circleCheck, size: 18),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Todas as atualizações locais foram confirmadas pelo servidor.',
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              for (final wo in pending) ...[
                                AppCard(
                                  child: ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(LucideIcons.wifiOff),
                                    title: Text('${wo.osNumber} • ${wo.title}'),
                                    subtitle: const Text(
                                      'Pendente de envio — aguardando confirmação do servidor.',
                                    ),
                                    trailing: const Icon(
                                      LucideIcons.chevronRight,
                                      size: 16,
                                    ),
                                    onTap: () =>
                                        context.push('/work-orders/${wo.id}'),
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
