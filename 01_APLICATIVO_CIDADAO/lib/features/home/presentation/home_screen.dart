import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

import '../../../core/router/citizen_router.dart';

/// Tela Inicial do Cidadão — Estética moderna Bento + Fotografia aérea do Cristo Redentor:
/// Cabeçalho personalizado com pílula da cidade e sino elevado, Banner panorâmico com a
/// foto real do Cristo desobstruída no topo + CTA na base, Grade 2x2 Bento com ícones
/// tonais e lista de ocorrências recentes com miniaturas reais.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      CristoItaperunaHero.precacheHero(context);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _openProtocolSearch(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final ctrl = TextEditingController();
    final foundId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        String? error;
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                MediaQuery.viewInsetsOf(ctx).bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Acompanhar protocolo',
                      style: Theme.of(ctx).textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Digite o código gerado no envio (ex.: ZC-2026-8419A2).',
                    style: Theme.of(ctx).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: ctrl,
                    autofocus: true,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      labelText: 'Número do protocolo',
                      hintText: 'ZC-2026-8419A2',
                      errorText: error,
                      prefixIcon: const Icon(LucideIcons.search, size: 18),
                    ),
                    onSubmitted: (_) async {
                      if (ctrl.text.trim().isEmpty) {
                        await HapticFeedback.heavyImpact();
                        setModalState(
                          () => error =
                              'Digite o código do protocolo (ex.: ZC-2026-8419A2).',
                        );
                        return;
                      }
                      final occ = await ref
                          .read(zelaRepositoryProvider)
                          .findByProtocol(ctrl.text);
                      if (!ctx.mounted) return;
                      if (occ == null) {
                        await HapticFeedback.heavyImpact();
                        setModalState(
                          () => error = 'Protocolo não encontrado nesta cidade.',
                        );
                        return;
                      }
                      Navigator.of(ctx).pop(occ.id);
                    },
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () async {
                      if (ctrl.text.trim().isEmpty) {
                        await HapticFeedback.heavyImpact();
                        setModalState(
                          () => error =
                              'Digite o código do protocolo (ex.: ZC-2026-8419A2).',
                        );
                        return;
                      }
                      final occ = await ref
                          .read(zelaRepositoryProvider)
                          .findByProtocol(ctrl.text);
                      if (!ctx.mounted) return;
                      if (occ == null) {
                        await HapticFeedback.heavyImpact();
                        setModalState(
                          () => error = 'Protocolo não encontrado nesta cidade.',
                        );
                        return;
                      }
                      Navigator.of(ctx).pop(occ.id);
                    },
                    child: const Text('Consultar andamento'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    ctrl.dispose();
    if (foundId != null && context.mounted) {
      await context.push('/occurrences/$foundId');
    }
  }

  void _handleStartReport(BuildContext context) {
    HapticFeedback.mediumImpact();
    context.push('/report');
  }

  Future<void> _openTransparencySheet(
    BuildContext context,
    AnalyticsSnapshot snap,
    String cityName,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.viewPaddingOf(ctx).bottom + 24,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Transparência Pública • $cityName',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Indicadores abertos dos últimos 30 dias sem ocultamento de demandas.',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                ZelaDonutChart(
                  slices: snap.categorySlices,
                  title: 'Demandas por tema na cidade',
                  subtitle: '${snap.resolvedCount} concluída(s) de ${snap.totalCount}',
                ),
                const SizedBox(height: 12),
                ZelaHorizontalComparisonChart(
                  title: 'Bairros com maior participação',
                  subtitle: 'Registros e apoios dos moradores',
                  items: [
                    for (final n in snap.neighborhoodRanking.take(5))
                      ComparisonBarItem(
                        id: n.id,
                        label: n.name,
                        sublabel:
                            '${n.resolved} resolvida(s) • ${n.supportSum} apoio(s)',
                        primaryValue: n.total.toDouble(),
                        maxValue: snap.neighborhoodRanking.isEmpty
                            ? 1.0
                            : snap.neighborhoodRanking.first.total.toDouble(),
                        trailingLabel: '${n.total} registro(s)',
                        color: Theme.of(ctx).colorScheme.primary,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
    final session = ref.watch(sessionProvider).asData?.value;
    final muniAsync = ref.watch(activeMunicipalityProvider);
    final announcementsAsync = ref.watch(announcementsProvider);
    final occurrencesAsync = ref.watch(allOccurrencesProvider);
    final snap = ref.watch(analyticsSnapshotProvider).asData?.value;
    final preferredNbId = ref.watch(preferredNeighborhoodProvider);
    final categories =
        ref.watch(categoriesProvider).asData?.value ?? const <OccurrenceCategory>[];
    final neighborhoods =
        ref.watch(neighborhoodsProvider).asData?.value ?? const <Neighborhood>[];
    final unreadNotifications = ref
            .watch(notificationsProvider)
            .asData
            ?.value
            .where((n) => !n.isRead)
            .length ??
        0;

    final greeting = session == null
        ? 'Olá, tudo bem?'
        : 'Olá, ${session.fullName.trim().split(' ').first}';

    return Title(
      title: 'Início • ZelaCidade',
      color: Theme.of(context).colorScheme.primary,
      child: Scaffold(
        body: PrimaryScrollController(
          controller: _scrollController,
          child: Scrollbar(
            controller: _scrollController,
            child: RefreshIndicator(
              onRefresh: () async {
                ref.read(dataRevisionProvider.notifier).bump();
              },
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final horiz = constraints.maxWidth > 920
                      ? (constraints.maxWidth - 920) / 2
                      : 16.0;
                  return CustomScrollView(
                    controller: _scrollController,
                    slivers: [
                      SliverPadding(
                        padding: edgeToEdgeScrollPadding(
                          context,
                          horizontal: horiz,
                          top: 10,
                          extraBottom: 32,
                        ),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        SafeArea(
                          bottom: false,
                          top: true,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: _buildTopHeader(
                              context,
                              tokens: tokens,
                              greeting: greeting,
                              muni: muniAsync.asData?.value,
                              unreadNotifications: unreadNotifications,
                              neighborhoods: neighborhoods,
                              preferredNbId: preferredNbId,
                            ),
                          ),
                        ),
                        _buildCristoHeroCard(context, tokens),
                        const SizedBox(height: 18),
                        _QuickActionsGrid(
                          onMyRequests: () => context.push('/requests'),
                          onPublicMap: () => context.go('/map'),
                          onTrackProtocol: () => _openProtocolSearch(context),
                          onHelp: () => context.push('/help'),
                        ),
                        if (snap != null) ...[
                          const SizedBox(height: 16),
                          _TransparencyPulseCard(
                            snap: snap,
                            cityName: muniAsync.asData?.value.name ?? 'Itaperuna',
                            onTap: () => _openTransparencySheet(
                              context,
                              snap,
                              muniAsync.asData?.value.name ?? 'Itaperuna',
                            ),
                          ),
                        ],
                        if (snap != null && snap.resolvedShowcase.isNotEmpty) ...[
                          const SizedBox(height: 22),
                          _SectionHeader(
                            title: 'Entregas na cidade (Antes e Depois)',
                            actionLabel: 'Mapa',
                            onAction: () => context.go('/map'),
                          ),
                          const SizedBox(height: 10),
                          _ResolvedShowcaseCarousel(
                            items: snap.resolvedShowcase,
                            onTapItem: (occ) =>
                                context.push('/occurrences/${occ.id}'),
                          ),
                        ],
                        const SizedBox(height: 24),
                        _SectionHeader(
                          title: preferredNbId != null
                              ? 'Ocorrências recentes (Meu bairro em destaque)'
                              : 'Ocorrências recentes',
                          actionLabel: 'Ver todas',
                          onAction: () => context.go('/map'),
                        ),
                        const SizedBox(height: 10),
                        occurrencesAsync.when(
                          loading: () => const AppSkeletonList(itemCount: 3),
                          error: (_, _) => AppErrorView(
                            message:
                                'Não foi possível carregar as ocorrências recentes.',
                            onRetry: () =>
                                ref.read(dataRevisionProvider.notifier).bump(),
                          ),
                          data: (list) {
                            final publicList = list
                                .where((o) => o.isPublic && !o.moderationHidden)
                                .toList();
                            if (preferredNbId != null) {
                              publicList.sort((a, b) {
                                final aPref = a.neighborhoodId == preferredNbId ? 0 : 1;
                                final bPref = b.neighborhoodId == preferredNbId ? 0 : 1;
                                if (aPref != bPref) return aPref.compareTo(bPref);
                                return b.updatedAt.compareTo(a.updatedAt);
                              });
                            }
                            final visible =
                                publicList.take(4).toList(growable: false);
                            if (visible.isEmpty) {
                              return AppEmptyState(
                                title: 'Nenhuma ocorrência registrada ainda',
                                subtitle:
                                    'Seja o primeiro morador a comunicar um problema urbano em Itaperuna.',
                                actionLabel: 'Comunicar problema',
                                onAction: () => _handleStartReport(context),
                              );
                            }
                            return Column(
                              children: [
                                for (final occ in visible) ...[
                                  _RecentOccurrenceCard(
                                    occurrence: occ,
                                    categories: categories,
                                    neighborhoods: neighborhoods,
                                    onTap: () =>
                                        context.push('/occurrences/${occ.id}'),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        _SectionHeader(
                          title: 'O que está acontecendo em Itaperuna',
                          actionLabel: 'Comunicados',
                          onAction: () => context.push('/announcements'),
                        ),
                        const SizedBox(height: 10),
                        announcementsAsync.when(
                          loading: () => const AppSkeletonList(itemCount: 1),
                          error: (_, _) => AppErrorView(
                            message:
                                'Não conseguimos carregar os comunicados agora.',
                            onRetry: () =>
                                ref.read(dataRevisionProvider.notifier).bump(),
                          ),
                          data: (list) {
                            if (list.isEmpty) {
                              return const AppEmptyState(
                                title: 'Nenhum comunicado publicado',
                                subtitle:
                                    'Avisos e notas da cidade aparecerão aqui.',
                                icon: LucideIcons.megaphone,
                              );
                            }
                            final top = list.first;
                            return AppPressable(
                              borderRadius: 20,
                              semanticLabel: 'Abrir comunicado: ${top.title}',
                              onTap: () => context.push('/announcements'),
                              child: AppCard(
                                elevated: true,
                                radius: 20,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 30,
                                          height: 30,
                                          decoration: BoxDecoration(
                                            color: tokens.primarySoft,
                                            borderRadius:
                                                BorderRadius.circular(9),
                                          ),
                                          child: Icon(
                                            LucideIcons.megaphone,
                                            size: 15,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            top.originLabel,
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelMedium
                                                ?.copyWith(
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .primary,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                        ),
                                        Icon(
                                          LucideIcons.chevronRight,
                                          size: 18,
                                          color: tokens.textMuted,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      top.title,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      top.body,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        if (muniAsync.asData?.value != null) ...[
                          const SizedBox(height: 16),
                          InstitutionalBanner(
                            municipality: muniAsync.asData!.value,
                          ),
                        ],
                      ]),
                    ),
                  ),
                ],
              );
            },
          ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openPreferredNeighborhoodSheet(
    BuildContext context,
    List<Neighborhood> neighborhoods,
    String? preferredNbId,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.viewPaddingOf(ctx).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Escolher Meu Bairro',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Destaca ocorrências e facilita novos registros na sua região.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  label: const Text('Toda a cidade'),
                  selected: preferredNbId == null,
                  onSelected: (_) async {
                    await ref
                        .read(zelaRepositoryProvider)
                        .setPreferredNeighborhood(null);
                    ref.read(dataRevisionProvider.notifier).bump();
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                ),
                for (final nb in neighborhoods)
                  ChoiceChip(
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    label: Text(nb.name),
                    selected: preferredNbId == nb.id,
                    onSelected: (_) async {
                      await ref
                          .read(zelaRepositoryProvider)
                          .setPreferredNeighborhood(nb.id);
                      ref.read(dataRevisionProvider.notifier).bump();
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader(
    BuildContext context, {
    required AppBrandTokens tokens,
    required String greeting,
    required Municipality? muni,
    required int unreadNotifications,
    required List<Neighborhood> neighborhoods,
    required String? preferredNbId,
  }) {
    final primary = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final preferredNb = preferredNbId == null
        ? null
        : neighborhoods.cast<Neighborhood?>().firstWhere(
              (n) => n?.id == preferredNbId,
              orElse: () => null,
            );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  greeting,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.civicTint,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.mapPin,
                          size: 13,
                          color: primary,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            muni != null
                                ? muni.displayCity.replaceAll('•', '·')
                                : 'Itaperuna · RJ',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: primary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: () => _openPreferredNeighborhoodSheet(
                      context,
                      neighborhoods,
                      preferredNbId,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: preferredNb != null
                              ? tokens.primarySoft
                              : tokens.surfaceMuted,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: tokens.borderSubtle),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                preferredNb != null
                                    ? 'Bairro: ${preferredNb.name}'
                                    : 'Escolher meu bairro',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: preferredNb != null
                                          ? primary
                                          : tokens.textSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            ExcludeSemantics(
                              child: Icon(
                                LucideIcons.chevronDown,
                                size: 12,
                                color: preferredNb != null
                                    ? primary
                                    : tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Stack(
          clipBehavior: Clip.none,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: tokens.surfaceElevated,
                shape: BoxShape.circle,
                border: isDark
                    ? Border.all(color: tokens.borderSubtle, width: 1)
                    : null,
                boxShadow: isDark
                    ? null
                    : [
                        BoxShadow(
                          color: primary.withValues(alpha: 0.08),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: IconButton(
                tooltip: 'Notificações ($unreadNotifications não lidas)',
                onPressed: () {
                  HapticFeedback.lightImpact();
                  context.go('/notifications');
                },
                icon: Icon(
                  LucideIcons.bell,
                  size: 21,
                  color: tokens.textPrimary,
                ),
              ),
            ),
            if (unreadNotifications > 0)
              Positioned(
                right: 8,
                top: 8,
                child: ExcludeSemantics(
                  child: IgnorePointer(
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: tokens.danger,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: tokens.surfaceElevated,
                          width: 1.8,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildCristoHeroCard(BuildContext context, AppBrandTokens tokens) {
    final primary = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: primary.withValues(alpha: 0.16),
                  blurRadius: 26,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      child: CristoItaperunaHero(
        minHeight: 286,
        borderRadius: 26,
        imageAlignment: const Alignment(0.0, -0.32),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 174, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Juntos por uma\nItaperuna melhor!',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.16,
                      letterSpacing: -0.3,
                    ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.lightTextPrimary,
                  minimumSize: const Size(double.infinity, 52),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: const StadiumBorder(),
                  elevation: 0,
                ),
                onPressed: () => _handleStartReport(context),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE3F2FD),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        LucideIcons.megaphone,
                        size: 16,
                        color: AppColors.lightPrimary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'Comunicar problema',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: AppColors.lightTextPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      LucideIcons.arrowRight,
                      size: 17,
                      color: AppColors.lightTextPrimary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionsGrid extends StatelessWidget {
  const _QuickActionsGrid({
    required this.onMyRequests,
    required this.onPublicMap,
    required this.onTrackProtocol,
    required this.onHelp,
  });

  final VoidCallback onMyRequests;
  final VoidCallback onPublicMap;
  final VoidCallback onTrackProtocol;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final items = [
      (
        icon: LucideIcons.clipboardList,
        label: 'Minhas solicitações',
        hint: 'Seus protocolos',
        accent: primary,
        onTap: onMyRequests,
      ),
      (
        icon: LucideIcons.mapPin,
        label: 'Mapa da cidade',
        hint: 'Ver perto de você',
        accent: tokens.success,
        onTap: onPublicMap,
      ),
      (
        icon: LucideIcons.search,
        label: 'Acompanhar protocolo',
        hint: 'Buscar código',
        accent: tokens.info,
        onTap: onTrackProtocol,
      ),
      (
        icon: LucideIcons.headphones,
        label: 'Ajuda',
        hint: 'Dúvidas e 199',
        accent: tokens.warning,
        onTap: onHelp,
      ),
    ];

    if (textScale >= 1.65) {
      return Column(
        children: [
          for (final item in items) ...[
            _QuickActionTile(
              icon: item.icon,
              label: item.label,
              hint: item.hint,
              accent: item.accent,
              onTap: item.onTap,
              horizontal: true,
            ),
            const SizedBox(height: 10),
          ],
        ],
      );
    }

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _QuickActionTile(
                  icon: items[0].icon,
                  label: items[0].label,
                  hint: items[0].hint,
                  accent: items[0].accent,
                  onTap: items[0].onTap,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickActionTile(
                  icon: items[1].icon,
                  label: items[1].label,
                  hint: items[1].hint,
                  accent: items[1].accent,
                  onTap: items[1].onTap,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _QuickActionTile(
                  icon: items[2].icon,
                  label: items[2].label,
                  hint: items[2].hint,
                  accent: items[2].accent,
                  onTap: items[2].onTap,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickActionTile(
                  icon: items[3].icon,
                  label: items[3].label,
                  hint: items[3].hint,
                  accent: items[3].accent,
                  onTap: items[3].onTap,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.hint,
    required this.accent,
    required this.onTap,
    this.horizontal = false,
  });

  final IconData icon;
  final String label;
  final String hint;
  final Color accent;
  final VoidCallback onTap;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badgeBg =
        isDark ? tokens.surfaceMuted : accent.withValues(alpha: 0.11);

    return AppPressable(
      borderRadius: 22,
      semanticLabel: '$label. $hint',
      onTap: onTap,
      child: AppCard(
        elevated: true,
        radius: 22,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        child: horizontal
            ? Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, size: 22, color: accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          hint,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(icon, size: 22, color: accent),
                  ),
                  const SizedBox(height: 11),
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontSize: 11,
                          color: tokens.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
            ),
          ),
        ),
        TextButton(
          onPressed: onAction,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                actionLabel,
                style: TextStyle(color: primary, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 4),
              Icon(LucideIcons.arrowRight, size: 15, color: primary),
            ],
          ),
        ),
      ],
    );
  }
}

class _RecentOccurrenceCard extends StatelessWidget {
  const _RecentOccurrenceCard({
    required this.occurrence,
    required this.categories,
    required this.neighborhoods,
    required this.onTap,
  });

  final Occurrence occurrence;
  final List<OccurrenceCategory> categories;
  final List<Neighborhood> neighborhoods;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final neighborhood = neighborhoods.firstWhere(
      (n) => n.id == occurrence.neighborhoodId,
      orElse: () => Neighborhood(
        id: occurrence.neighborhoodId,
        municipalityId: occurrence.municipalityId,
        name: 'Itaperuna',
        zone: 'Urbana',
        lat: occurrence.publicLatitude,
        lng: occurrence.publicLongitude,
      ),
    );
    final thumb = occurrence.attachments.isNotEmpty
        ? occurrence.attachments.first
        : MediaAttachment(
            id: 'thumb-${occurrence.id}',
            label: occurrence.title,
            createdAt: occurrence.createdAt,
          );

    return AppPressable(
      borderRadius: 20,
      semanticLabel:
          '${occurrence.title}, bairro ${neighborhood.name}, status ${occurrence.status.label}',
      onTap: onTap,
      child: AppCard(
        elevated: true,
        radius: 20,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            SizedBox(
              width: 82,
              child: AppAttachmentPreview(
                attachment: thumb,
                aspectRatio: 1.0,
                borderRadius: 14,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    occurrence.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${neighborhood.name} · ${AppFormatters.relativeTime(occurrence.updatedAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.tabular
                        .copyWith(color: tokens.textSecondary),
                  ),
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OccurrenceStatusBadge(
                        status: occurrence.status,
                        compact: true,
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.thumbsUp,
                            size: 13,
                            color: tokens.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            AppFormatters.integer(occurrence.supportCount),
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.tabular
                                .copyWith(color: tokens.textSecondary),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: tokens.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _TransparencyPulseCard extends StatelessWidget {
  const _TransparencyPulseCard({
    required this.snap,
    required this.cityName,
    required this.onTap,
  });

  final AnalyticsSnapshot snap;
  final String cityName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    return AppPressable(
      borderRadius: 18,
      semanticLabel:
          'Pulso de transparência em $cityName: ${snap.resolvedCount} demandas resolvidas, média de ${AppFormatters.decimal(snap.avgResolutionHours)} horas, nota ${AppFormatters.decimal(snap.satisfactionAverage)} de 5. Toque para ver gráficos.',
      onTap: onTap,
      child: AppCard(
        backgroundColor: tokens.civicTint,
        borderColor: tokens.civicBorder,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tokens.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(LucideIcons.barChart3, size: 20, color: primary),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pulso de $cityName • Transparência',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(color: primary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${snap.resolvedCount} resolvida(s) • Média ${AppFormatters.decimal(snap.avgResolutionHours)}h • Nota ${AppFormatters.decimal(snap.satisfactionAverage)}/5',
                    style: Theme.of(context).textTheme.bodySmall?.tabular,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(LucideIcons.chevronRight, size: 18, color: primary),
          ],
        ),
      ),
    );
  }
}

class _ResolvedShowcaseCarousel extends StatelessWidget {
  const _ResolvedShowcaseCarousel({
    required this.items,
    required this.onTapItem,
  });

  final List<ResolvedShowcaseItem> items;
  final ValueChanged<Occurrence> onTapItem;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            SizedBox(
              width: 280,
              child: Builder(
                builder: (context) {
                  final item = items[i];
                  return AppPressable(
                    borderRadius: 18,
                    semanticLabel:
                        'Solução concluída: ${item.occurrence.title} em ${item.neighborhoodName}',
                    onTap: () => onTapItem(item.occurrence),
                    child: AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (item.beforeAttachment != null &&
                              item.afterAttachment != null)
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Antes',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall,
                                      ),
                                      const SizedBox(height: 3),
                                      AppAttachmentPreview(
                                        attachment: item.beforeAttachment!,
                                        aspectRatio: 4 / 3,
                                        borderRadius: 10,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Depois',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color: tokens.success,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      const SizedBox(height: 3),
                                      AppAttachmentPreview(
                                        attachment: item.afterAttachment!,
                                        aspectRatio: 4 / 3,
                                        borderRadius: 10,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          else if (item.afterAttachment != null ||
                              item.beforeAttachment != null)
                            AppAttachmentPreview(
                              attachment: (item.afterAttachment ??
                                  item.beforeAttachment)!,
                              aspectRatio: 16 / 9,
                              borderRadius: 10,
                            ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.successBg,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  'Resolvida',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: tokens.success,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                              Text(
                                item.neighborhoodName,
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.occurrence.title,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          if ((item.workOrder?.completionNotes ?? '')
                              .isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              item.workOrder!.completionNotes!,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
