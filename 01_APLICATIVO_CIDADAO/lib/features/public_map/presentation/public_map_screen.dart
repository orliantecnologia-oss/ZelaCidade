import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

import '../../../core/location/zela_location_service.dart';

enum _MapStatusFilter { all, open, inProgress, resolved }

enum _MapSortOrder { recent, mostSupported, myNeighborhood, nearby }

/// Tela de Mapa Público — Direção Visual Light / Itaperuna:
/// Filtros em pílulas horizontais (Todas, Em aberto, Em andamento, Concluídas),
/// mapa limpo com pinos gota Azul/Amarelo/Verde, botão GPS circular flutuante
/// e lista de "Ocorrências próximas" com miniatura fotográfica.
class PublicMapScreen extends ConsumerStatefulWidget {
  const PublicMapScreen({super.key});

  @override
  ConsumerState<PublicMapScreen> createState() => _PublicMapScreenState();
}

class _PublicMapScreenState extends ConsumerState<PublicMapScreen> {
  final _searchCtrl = TextEditingController();
  _MapStatusFilter _statusFilter = _MapStatusFilter.all;
  _MapSortOrder _sortOrder = _MapSortOrder.recent;
  String? _selectedCategoryId;
  String? _selectedNeighborhoodId;
  bool _showFiltersDrawer = false;
  LatLng? _userPin;
  bool _locating = false;

  Future<void> _centerOnMyLocation(List<Neighborhood> neighborhoods) async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final outcome = await ref
          .read(zelaLocationServiceProvider)
          .captureCurrentLocation(neighborhoods: neighborhoods);
      if (!mounted) return;
      switch (outcome) {
        case ZelaLocationSuccess(:final location):
          unawaited(HapticFeedback.lightImpact());
          setState(() {
            _userPin = LatLng(location.latitude, location.longitude);
            _sortOrder = _MapSortOrder.nearby;
          });
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  'Mapa centralizado na sua localização (${location.accuracyLabel}).',
                ),
              ),
            );
        case ZelaLocationFailure(:final message):
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _matchesStatus(Occurrence occ) {
    return switch (_statusFilter) {
      _MapStatusFilter.all => true,
      _MapStatusFilter.open =>
        occ.status == OccurrenceStatus.received ||
            occ.status == OccurrenceStatus.inTriage,
      _MapStatusFilter.inProgress =>
        occ.status == OccurrenceStatus.forwarded ||
            occ.status == OccurrenceStatus.scheduled ||
            occ.status == OccurrenceStatus.inExecution ||
            occ.status == OccurrenceStatus.awaitingInfo ||
            occ.status == OccurrenceStatus.reopened,
      _MapStatusFilter.resolved => occ.status == OccurrenceStatus.resolved,
    };
  }

  Future<void> _openPreviewSheet(
    BuildContext context,
    Occurrence occ,
    List<OccurrenceCategory> categories,
    List<Neighborhood> neighborhoods,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final nb = neighborhoods.firstWhere(
      (n) => n.id == occ.neighborhoodId,
      orElse: () => neighborhoods.first,
    );
    var supported = occ.supportedByCurrentUser;
    var supportCount = occ.supportCount;
    var toggling = false;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.viewPaddingOf(modalCtx).bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: modalCtx.tokens.primarySoft,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            occ.protocol,
                            style: Theme.of(modalCtx)
                                .textTheme
                                .labelMedium
                                ?.tabular
                                .copyWith(
                                  color: Theme.of(modalCtx).colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        const Spacer(),
                        OccurrenceStatusBadge(status: occ.status, compact: true),
                      ],
                    ),
                    if (occ.attachments.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      AppAttachmentPreview(
                        attachment: occ.attachments.first,
                        aspectRatio: 16 / 9,
                        borderRadius: 16,
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      occ.title,
                      style: Theme.of(modalCtx).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          LucideIcons.mapPin,
                          size: 14,
                          color: Theme.of(modalCtx).colorScheme.primary,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            '${nb.name} · ${AppFormatters.relativeTime(occ.updatedAt)}',
                            style: Theme.of(modalCtx).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      occ.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(modalCtx).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              shape: const StadiumBorder(),
                            ),
                            onPressed: toggling
                                ? null
                                : () async {
                                    setModalState(() => toggling = true);
                                    await HapticFeedback.lightImpact();
                                    await ref
                                        .read(zelaRepositoryProvider)
                                        .toggleSupport(occ.id);
                                    ref
                                        .read(dataRevisionProvider.notifier)
                                        .bump();
                                    if (!modalCtx.mounted) return;
                                    setModalState(() {
                                      supported = !supported;
                                      supportCount += supported ? 1 : -1;
                                      toggling = false;
                                    });
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context)
                                      ..hideCurrentSnackBar()
                                      ..showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            supported
                                                ? 'Apoio registrado nesta ocorrência.'
                                                : 'Apoio removido.',
                                          ),
                                        ),
                                      );
                                  },
                            icon: const Icon(LucideIcons.thumbsUp, size: 16),
                            label: Text(
                              supported
                                  ? 'Apoiado ($supportCount)'
                                  : 'Apoiar ($supportCount)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () {
                              Navigator.of(modalCtx).pop();
                              context.push('/occurrences/${occ.id}');
                            },
                            child: const Text('Ver detalhes'),
                          ),
                        ),
                      ],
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

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    final muni = ref.watch(activeMunicipalityProvider).asData?.value ??
        ItaperunaSeed.itaperuna;
    final occsAsync = ref.watch(allOccurrencesProvider);
    final categories =
        ref.watch(categoriesProvider).asData?.value ?? ItaperunaSeed.categories;
    final neighborhoods = ref.watch(neighborhoodsProvider).asData?.value ??
        ItaperunaSeed.neighborhoods;

    final activeAdvancedFilters = (_searchCtrl.text.trim().isNotEmpty ? 1 : 0) +
        (_selectedCategoryId != null ? 1 : 0) +
        (_selectedNeighborhoodId != null ? 1 : 0);

    return Title(
      title: 'Mapa da Cidade • ZelaCidade',
      color: primary,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mapa da Cidade'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Badge.count(
                count: activeAdvancedFilters,
                isLabelVisible: activeAdvancedFilters > 0,
                backgroundColor: primary,
                textColor: onPrimary,
                child: IconButton(
                  tooltip: activeAdvancedFilters > 0
                      ? 'Filtros avançados ($activeAdvancedFilters ativo(s))'
                      : 'Filtrar por bairro, categoria ou protocolo',
                  onPressed: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    HapticFeedback.selectionClick();
                    setState(() => _showFiltersDrawer = !_showFiltersDrawer);
                  },
                  icon: Icon(
                    _showFiltersDrawer
                        ? LucideIcons.x
                        : LucideIcons.slidersHorizontal,
                    size: 20,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: occsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: AppSkeletonList(),
          ),
          error: (_, _) => AppErrorView(
            message: 'Não conseguimos carregar o mapa público.',
            onRetry: () => ref.read(dataRevisionProvider.notifier).bump(),
          ),
          data: (all) {
            final query = _searchCtrl.text.trim().toLowerCase();
            final scoped = all.where((o) {
              if (!o.isPublic || o.moderationHidden) return false;
              if (_selectedCategoryId != null &&
                  o.categoryId != _selectedCategoryId) {
                return false;
              }
              if (_selectedNeighborhoodId != null &&
                  o.neighborhoodId != _selectedNeighborhoodId) {
                return false;
              }
              if (query.isEmpty) return true;
              return o.title.toLowerCase().contains(query) ||
                  o.normalizedAddress.toLowerCase().contains(query) ||
                  o.protocol.toLowerCase().contains(query);
            }).toList(growable: false);

            final openCount = scoped
                .where(
                  (o) =>
                      o.status == OccurrenceStatus.received ||
                      o.status == OccurrenceStatus.inTriage,
                )
                .length;
            final inProgressCount = scoped
                .where(
                  (o) =>
                      o.status == OccurrenceStatus.forwarded ||
                      o.status == OccurrenceStatus.scheduled ||
                      o.status == OccurrenceStatus.inExecution ||
                      o.status == OccurrenceStatus.awaitingInfo ||
                      o.status == OccurrenceStatus.reopened,
                )
                .length;
            final resolvedCount = scoped
                .where((o) => o.status == OccurrenceStatus.resolved)
                .length;

            const distanceCalc = Distance();
            final preferredNbId = ref.watch(preferredNeighborhoodProvider);
            final filtered =
                scoped.where(_matchesStatus).toList(growable: false)
                  ..sort((a, b) {
                    switch (_sortOrder) {
                      case _MapSortOrder.mostSupported:
                        final cmp = b.supportCount.compareTo(a.supportCount);
                        return cmp != 0
                            ? cmp
                            : b.updatedAt.compareTo(a.updatedAt);
                      case _MapSortOrder.myNeighborhood:
                        if (preferredNbId != null) {
                          final ap = a.neighborhoodId == preferredNbId ? 0 : 1;
                          final bp = b.neighborhoodId == preferredNbId ? 0 : 1;
                          if (ap != bp) return ap.compareTo(bp);
                        }
                        return b.updatedAt.compareTo(a.updatedAt);
                      case _MapSortOrder.nearby:
                        if (_userPin != null) {
                          final da = distanceCalc.as(
                            LengthUnit.Meter,
                            _userPin!,
                            LatLng(a.publicLatitude, a.publicLongitude),
                          );
                          final db = distanceCalc.as(
                            LengthUnit.Meter,
                            _userPin!,
                            LatLng(b.publicLatitude, b.publicLongitude),
                          );
                          return da.compareTo(db);
                        }
                        return b.updatedAt.compareTo(a.updatedAt);
                      case _MapSortOrder.recent:
                        return b.updatedAt.compareTo(a.updatedAt);
                    }
                  });

            return Column(
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: AppStatusFilterBar<_MapStatusFilter>(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                      selectedValue: _statusFilter,
                      onSelected: (value) =>
                          setState(() => _statusFilter = value),
                      segments: [
                        AppFilterSegment(
                          value: _MapStatusFilter.all,
                          label: 'Todas',
                          count: scoped.length,
                          dotColor: primary,
                        ),
                        AppFilterSegment(
                          value: _MapStatusFilter.open,
                          label: 'Em aberto',
                          count: openCount,
                          dotColor: tokens.info,
                        ),
                        AppFilterSegment(
                          value: _MapStatusFilter.inProgress,
                          label: 'Em andamento',
                          count: inProgressCount,
                          dotColor: tokens.warning,
                        ),
                        AppFilterSegment(
                          value: _MapStatusFilter.resolved,
                          label: 'Concluídas',
                          count: resolvedCount,
                          dotColor: tokens.success,
                        ),
                      ],
                    ),
                  ),
                ),

                // Filtros avançados expansíveis (busca, categoria e bairro)
                if (_showFiltersDrawer)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                    child: Column(
                      children: [
                        TextField(
                          controller: _searchCtrl,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Buscar rua, bairro ou protocolo...',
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
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String?>(
                                initialValue: _selectedCategoryId,
                                isDense: true,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Categoria',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                ),
                                items: [
                                  const DropdownMenuItem<String?>(
                                    value: null,
                                    child: Text('Todas as categorias'),
                                  ),
                                  for (final c in categories)
                                    DropdownMenuItem<String?>(
                                      value: c.id,
                                      child: Text(
                                        c.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: (v) =>
                                    setState(() => _selectedCategoryId = v),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButtonFormField<String?>(
                                initialValue: _selectedNeighborhoodId,
                                isDense: true,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Bairro',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                ),
                                items: [
                                  const DropdownMenuItem<String?>(
                                    value: null,
                                    child: Text('Todos os bairros'),
                                  ),
                                  for (final n in neighborhoods)
                                    DropdownMenuItem<String?>(
                                      value: n.id,
                                      child: Text(
                                        n.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: (v) =>
                                    setState(() => _selectedNeighborhoodId = v),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                // Mapa + Lista de Ocorrências próximas
                Expanded(
                  child: Scrollbar(
                    child: ListView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: edgeToEdgeScrollPadding(
                        context,
                        horizontal: 16,
                        top: 4,
                        extraBottom: 28,
                      ),
                      children: [
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 960),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ZelaMapCanvas(
                                  centerLat:
                                      _userPin?.latitude ?? muni.centerLat,
                                  centerLng:
                                      _userPin?.longitude ?? muni.centerLng,
                                  zoom: _userPin != null ? 15.8 : 13.0,
                                  selectedPin: _userPin,
                                  occurrences: filtered,
                                  categories: categories,
                                  usePublicCoordinates: true,
                                  showPrivacyPill: false,
                                  height: 300,
                                  onRecenter: () {
                                    HapticFeedback.lightImpact();
                                    setState(() => _userPin = null);
                                    ScaffoldMessenger.of(context)
                                      ..hideCurrentSnackBar()
                                      ..showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Mapa centralizado em Itaperuna · RJ.',
                                          ),
                                        ),
                                      );
                                  },
                                  onSelectOccurrence: (occ) => _openPreviewSheet(
                                    context,
                                    occ,
                                    categories,
                                    neighborhoods,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Semantics(
                                        header: true,
                                        child: Text(
                                          'Ocorrências próximas (${AppFormatters.integer(filtered.length)})',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.tabular
                                              .copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                    ),
                                    if (_statusFilter != _MapStatusFilter.all ||
                                        activeAdvancedFilters > 0)
                                      TextButton.icon(
                                        onPressed: () {
                                          FocusManager.instance.primaryFocus
                                              ?.unfocus();
                                          setState(() {
                                            _statusFilter =
                                                _MapStatusFilter.all;
                                            _selectedCategoryId = null;
                                            _selectedNeighborhoodId = null;
                                            _searchCtrl.clear();
                                          });
                                        },
                                        icon: const Icon(
                                          LucideIcons.rotateCcw,
                                          size: 14,
                                        ),
                                        label: const Text('Limpar filtros'),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    ChoiceChip(
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.padded,
                                      label: const Text('Mais recentes'),
                                      selected:
                                          _sortOrder == _MapSortOrder.recent,
                                      onSelected: (_) => setState(
                                        () => _sortOrder = _MapSortOrder.recent,
                                      ),
                                    ),
                                    ChoiceChip(
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.padded,
                                      label: const Text('Mais apoiadas'),
                                      selected: _sortOrder ==
                                          _MapSortOrder.mostSupported,
                                      onSelected: (_) => setState(
                                        () => _sortOrder =
                                            _MapSortOrder.mostSupported,
                                      ),
                                    ),
                                    if (preferredNbId != null)
                                      ChoiceChip(
                                        materialTapTargetSize:
                                            MaterialTapTargetSize.padded,
                                        label: const Text('Meu bairro primeiro'),
                                        selected: _sortOrder ==
                                            _MapSortOrder.myNeighborhood,
                                        onSelected: (_) => setState(
                                          () => _sortOrder =
                                              _MapSortOrder.myNeighborhood,
                                        ),
                                      ),
                                    ActionChip(
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.padded,
                                      avatar: _locating
                                          ? const SizedBox(
                                              width: 14,
                                              height: 14,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Icon(
                                              LucideIcons.locateFixed,
                                              size: 15,
                                            ),
                                      label: Text(
                                        _locating
                                            ? 'Localizando...'
                                            : 'Usar minha localização',
                                      ),
                                      onPressed: _locating
                                          ? null
                                          : () => _centerOnMyLocation(
                                                neighborhoods,
                                              ),
                                    ),
                                    if (_userPin != null)
                                      ChoiceChip(
                                        materialTapTargetSize:
                                            MaterialTapTargetSize.padded,
                                        label: const Text('Perto de mim'),
                                        selected:
                                            _sortOrder == _MapSortOrder.nearby,
                                        onSelected: (_) => setState(
                                          () =>
                                              _sortOrder = _MapSortOrder.nearby,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                if (filtered.isEmpty)
                                  AppEmptyState(
                                    title: 'Nenhum registro com estes filtros',
                                    subtitle:
                                        'Ajuste o status, bairro ou busca para ver as ocorrências públicas.',
                                    actionLabel: 'Limpar filtros',
                                    onAction: () {
                                      FocusManager.instance.primaryFocus
                                          ?.unfocus();
                                      _searchCtrl.clear();
                                      setState(() {
                                        _statusFilter = _MapStatusFilter.all;
                                        _selectedCategoryId = null;
                                        _selectedNeighborhoodId = null;
                                      });
                                    },
                                  )
                                else
                                  for (final occ in filtered) ...[
                                    _MapNearbyCard(
                                      occurrence: occ,
                                      neighborhoods: neighborhoods,
                                      distanceMeters: _userPin == null
                                          ? null
                                          : distanceCalc.as(
                                              LengthUnit.Meter,
                                              _userPin!,
                                              LatLng(
                                                occ.publicLatitude,
                                                occ.publicLongitude,
                                              ),
                                            ),
                                      onTap: () =>
                                          context.push('/occurrences/${occ.id}'),
                                    ),
                                    const SizedBox(height: 10),
                                  ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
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

class _MapNearbyCard extends StatelessWidget {
  const _MapNearbyCard({
    required this.occurrence,
    required this.neighborhoods,
    required this.onTap,
    this.distanceMeters,
  });

  final Occurrence occurrence;
  final List<Neighborhood> neighborhoods;
  final VoidCallback onTap;
  final double? distanceMeters;

  String? _formatDistance(double? meters) {
    if (meters == null || !meters.isFinite) return null;
    if (meters < 1000) return '${meters.round()} m';
    return '${AppFormatters.decimal(meters / 1000)} km';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final nb = neighborhoods.firstWhere(
      (n) => n.id == occurrence.neighborhoodId,
      orElse: () => neighborhoods.first,
    );
    final thumb = occurrence.attachments.isNotEmpty
        ? occurrence.attachments.first
        : MediaAttachment(
            id: 'map-thumb-${occurrence.id}',
            label: occurrence.title,
            createdAt: occurrence.createdAt,
          );

    return AppPressable(
      borderRadius: 20,
      semanticLabel:
          'Ver ocorrência ${occurrence.title}, bairro ${nb.name}, status ${occurrence.status.label}',
      onTap: onTap,
      child: AppCard(
        elevated: true,
        radius: 20,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            SizedBox(
              width: 78,
              child: AppAttachmentPreview(
                attachment: thumb,
                aspectRatio: 1.04,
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
                  const SizedBox(height: 4),
                  Text(
                    '${nb.name}${_formatDistance(distanceMeters) != null ? ' · ${_formatDistance(distanceMeters)}' : ''} · ${AppFormatters.relativeTime(occurrence.updatedAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.tabular
                        .copyWith(color: tokens.textSecondary),
                  ),
                  const SizedBox(height: 6),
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
