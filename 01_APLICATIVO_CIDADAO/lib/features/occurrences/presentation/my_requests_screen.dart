import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

import '../../../core/router/citizen_router.dart';

/// Tela Minhas Solicitações (Seção 4.6 / A24-A25).
class MyRequestsScreen extends ConsumerStatefulWidget {
  const MyRequestsScreen({super.key});

  @override
  ConsumerState<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends ConsumerState<MyRequestsScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();
  CitizenRequestFilter _filter = CitizenRequestFilter.all;

  @override
  void dispose() {
    _scrollController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(tabReselectProvider, (_, _) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
    });

    final sessionAsync = ref.watch(sessionProvider);
    final requestsAsync = ref.watch(myOccurrencesProvider);
    final categories =
        ref.watch(categoriesProvider).asData?.value ?? ItaperunaSeed.categories;
    final neighborhoods = ref.watch(neighborhoodsProvider).asData?.value ??
        ItaperunaSeed.neighborhoods;

    return Title(
      title: 'Minhas solicitações • ZelaCidade',
      color: Theme.of(context).colorScheme.primary,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Minhas solicitações'),
          actions: [
            IconButton(
              tooltip: 'Comunicar problema',
              icon: const Icon(LucideIcons.plus),
              onPressed: () {
                final session = sessionAsync.asData?.value;
                if (session == null) {
                  context.push('/auth?mode=login&from=/report');
                } else {
                  context.push('/report');
                }
              },
            ),
          ],
        ),
        body: sessionAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: AppSkeletonList(),
          ),
          error: (_, _) => AppErrorView(
            message: 'Não foi possível verificar sua sessão agora.',
            onRetry: () => ref.read(dataRevisionProvider.notifier).bump(),
          ),
          data: (user) {
            if (user == null) {
              return AppEmptyState(
                title: 'Entre para acompanhar seus protocolos',
                subtitle:
                    'Como visitante você pode consultar o mapa público. Faça login ou crie uma conta sem CPF para abrir e acompanhar suas solicitações.',
                actionLabel: 'Entrar ou cadastrar',
                icon: LucideIcons.user,
                onAction: () => context.push('/auth?mode=login&from=/requests'),
              );
            }

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Buscar por protocolo ou título...',
                      prefixIcon: const Icon(LucideIcons.search, size: 18),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              tooltip: 'Limpar busca',
                              icon: const Icon(LucideIcons.x, size: 16),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                  ),
                ),
                AppStatusFilterBar<CitizenRequestFilter>(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  selectedValue: _filter,
                  onSelected: (value) => setState(() => _filter = value),
                  segments: [
                    for (final item in CitizenRequestFilter.values)
                      AppFilterSegment(
                        value: item,
                        label: item.label,
                        count: requestsAsync.asData?.value
                            .where((o) => item.matches(o.status))
                            .length,
                      ),
                  ],
                ),
                Expanded(
                  child: requestsAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(16),
                      child: AppSkeletonList(),
                    ),
                    error: (_, _) => AppErrorView(
                      message: 'Não foi possível carregar suas solicitações.',
                      onRetry: () =>
                          ref.read(dataRevisionProvider.notifier).bump(),
                    ),
                    data: (items) {
                      final query = _searchCtrl.text.trim().toLowerCase();
                      final filtered = items.where((o) {
                        if (!_filter.matches(o.status)) return false;
                        if (query.isEmpty) return true;
                        return o.protocol.toLowerCase().contains(query) ||
                            o.title.toLowerCase().contains(query) ||
                            o.normalizedAddress.toLowerCase().contains(query);
                      }).toList(growable: false);

                      if (filtered.isEmpty) {
                        return AppEmptyState(
                          title: query.isNotEmpty ||
                                  _filter != CitizenRequestFilter.all
                              ? 'Nenhuma solicitação neste filtro'
                              : 'Você ainda não registrou ocorrências',
                          subtitle: query.isNotEmpty ||
                                  _filter != CitizenRequestFilter.all
                              ? 'Limpe os filtros para ver todos os seus protocolos.'
                              : 'Envie fotos e localização de um problema urbano em Itaperuna para acompanhar por aqui.',
                          actionLabel: query.isNotEmpty ||
                                  _filter != CitizenRequestFilter.all
                              ? 'Ver todas'
                              : 'Comunicar problema',
                          onAction: () {
                            if (query.isNotEmpty ||
                                _filter != CitizenRequestFilter.all) {
                              _searchCtrl.clear();
                              setState(() => _filter = CitizenRequestFilter.all);
                            } else {
                              context.push('/report');
                            }
                          },
                        );
                      }

                      return PrimaryScrollController(
                        controller: _scrollController,
                        child: Scrollbar(
                          controller: _scrollController,
                          child: ListView.separated(
                            controller: _scrollController,
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: edgeToEdgeScrollPadding(
                              context,
                              horizontal: 16,
                              top: 6,
                              extraBottom: 28,
                            ),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final occ = filtered[index];
                              final cat = categories.firstWhere(
                                (c) => c.id == occ.categoryId,
                                orElse: () => categories.first,
                              );
                              final nb = neighborhoods.firstWhere(
                                (n) => n.id == occ.neighborhoodId,
                                orElse: () => neighborhoods.first,
                              );

                              return AppPressable(
                                key: ValueKey(occ.id),
                                semanticLabel:
                                    'Protocolo ${occ.protocol}: ${occ.title}. Status ${occ.status.label}. Categoria ${cat.name}, bairro ${nb.name}. Atualizada em ${AppFormatters.dateTime(occ.updatedAt)}.${occ.pendingSync ? ' Aguardando sincronização.' : ''}',
                                onTap: () =>
                                    context.push('/occurrences/${occ.id}'),
                                child: AppCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            cat.iconData,
                                            size: 16,
                                            color: cat.color,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              occ.protocol,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelMedium
                                                  ?.tabular,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: OccurrenceStatusBadge(
                                              status: occ.status,
                                              compact: true,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        occ.title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${cat.name} • ${nb.name}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              'Atualizada em ${AppFormatters.dateTime(occ.updatedAt)}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.tabular,
                                            ),
                                          ),
                                          if (occ.pendingSync) ...[
                                            const SizedBox(width: 8),
                                            Tooltip(
                                              message:
                                                  'Aguardando sincronização',
                                              child: Icon(
                                                LucideIcons.wifiOff,
                                                size: 14,
                                                color: context.tokens.warning,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
