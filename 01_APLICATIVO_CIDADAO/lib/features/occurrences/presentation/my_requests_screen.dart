import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

import '../../../core/router/citizen_router.dart';

enum _RequestsScope { mine, following }

/// Tela Minhas Solicitações + Acompanhamentos ("Seguindo") — funciona tanto
/// para cidadãos autenticados quanto para visitantes que acompanham ocorrências públicas.
class MyRequestsScreen extends ConsumerStatefulWidget {
  const MyRequestsScreen({super.key});

  @override
  ConsumerState<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends ConsumerState<MyRequestsScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchCtrl = TextEditingController();
  CitizenRequestFilter _filter = CitizenRequestFilter.all;
  _RequestsScope _scope = _RequestsScope.mine;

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

    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sessionAsync = ref.watch(sessionProvider);
    final requestsAsync = ref.watch(myOccurrencesProvider);
    final allOccurrencesAsync = ref.watch(allOccurrencesProvider);
    final followedIds = ref.watch(followedOccurrencesProvider);
    final categories =
        ref.watch(categoriesProvider).asData?.value ?? ItaperunaSeed.categories;
    final neighborhoods = ref.watch(neighborhoodsProvider).asData?.value ??
        ItaperunaSeed.neighborhoods;

    final followedList = (allOccurrencesAsync.asData?.value ?? const <Occurrence>[])
        .where((o) => followedIds.contains(o.id) && o.isPublic && !o.moderationHidden)
        .toList(growable: false);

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
            final effectiveScope =
                user == null && followedList.isNotEmpty
                    ? _RequestsScope.following
                    : _scope;

            if (user == null && effectiveScope == _RequestsScope.mine) {
              return AppEmptyState(
                title: 'Entre para acompanhar seus protocolos',
                subtitle:
                    'Como visitante você pode consultar o mapa público e seguir ocorrências da sua rua. Faça login ou crie uma conta sem CPF para abrir protocolos.',
                actionLabel: 'Entrar ou cadastrar',
                icon: LucideIcons.user,
                onAction: () => context.push('/auth?mode=login&from=/requests'),
              );
            }

            final baseAsync = effectiveScope == _RequestsScope.following
                ? AsyncValue.data(followedList)
                : requestsAsync;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (user != null)
                        ChoiceChip(
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          label: Text(
                            'Meus envios (${requestsAsync.asData?.value.length ?? 0})',
                          ),
                          selected: effectiveScope == _RequestsScope.mine,
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            setState(() => _scope = _RequestsScope.mine);
                          },
                        ),
                      ChoiceChip(
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        avatar: const Icon(LucideIcons.bellRing, size: 15),
                        label: Text('Seguindo (${followedList.length})'),
                        selected: effectiveScope == _RequestsScope.following,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _scope = _RequestsScope.following);
                        },
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: TextField(
                    controller: _searchCtrl,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Buscar por protocolo, título ou rua',
                      hintText: 'Ex.: ZC-2026 ou Av. Cardoso Moreira',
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
                        count: baseAsync.asData?.value
                            .where((o) => item.matches(o.status))
                            .length,
                      ),
                  ],
                ),
                Expanded(
                  child: baseAsync.when(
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
                              : effectiveScope == _RequestsScope.following
                                  ? 'Você não está seguindo nenhuma ocorrência'
                                  : 'Você ainda não registrou ocorrências',
                          subtitle: query.isNotEmpty ||
                                  _filter != CitizenRequestFilter.all
                              ? 'Limpe os filtros para ver todos os protocolos.'
                              : effectiveScope == _RequestsScope.following
                                  ? 'Toque em "Seguir" em qualquer ocorrência no mapa para acompanhar por aqui.'
                                  : 'Envie fotos e localização de um problema urbano em Itaperuna para acompanhar por aqui.',
                          actionLabel: query.isNotEmpty ||
                                  _filter != CitizenRequestFilter.all
                              ? 'Ver todas'
                              : effectiveScope == _RequestsScope.following
                                  ? 'Abrir mapa'
                                  : 'Comunicar problema',
                          onAction: () {
                            if (query.isNotEmpty ||
                                _filter != CitizenRequestFilter.all) {
                              _searchCtrl.clear();
                              setState(() => _filter = CitizenRequestFilter.all);
                            } else if (effectiveScope == _RequestsScope.following) {
                              context.go('/map');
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
                                          Container(
                                            width: 26,
                                            height: 26,
                                            decoration: BoxDecoration(
                                              color: isDark
                                                  ? tokens.primarySoft
                                                  : cat.color.withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Icon(
                                              cat.iconData,
                                              size: 14,
                                              color: isDark
                                                  ? Theme.of(context)
                                                      .colorScheme
                                                      .primary
                                                  : cat.color,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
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
