import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

import '../../../core/widgets/admin_page_header.dart';

/// Catálogos Configuráveis, Setores, Equipes, Comunicados e Moderação.
class CatalogAndConfigScreen extends ConsumerStatefulWidget {
  const CatalogAndConfigScreen({super.key});

  @override
  ConsumerState<CatalogAndConfigScreen> createState() =>
      _CatalogAndConfigScreenState();
}

class _CatalogAndConfigScreenState
    extends ConsumerState<CatalogAndConfigScreen> {
  final _annTitleCtrl = TextEditingController();
  final _annBodyCtrl = TextEditingController();
  int _activeTab = 0;
  String _annOrigin = 'Plataforma ZelaCidade';
  String _annCategory = 'aviso';
  String? _annTitleError;
  String? _annBodyError;

  @override
  void dispose() {
    _annTitleCtrl.dispose();
    _annBodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _publishAnnouncement() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final title = _annTitleCtrl.text.trim();
    final body = _annBodyCtrl.text.trim();
    final nextTitleErr =
        title.length < 4 ? 'Informe o título (mín. 4 caracteres).' : null;
    final nextBodyErr =
        body.length < 8 ? 'Escreva a mensagem completa (mín. 8 caracteres).' : null;
    if (nextTitleErr != null || nextBodyErr != null) {
      await HapticFeedback.heavyImpact();
      setState(() {
        _annTitleError = nextTitleErr;
        _annBodyError = nextBodyErr;
      });
      return;
    }
    setState(() {
      _annTitleError = null;
      _annBodyError = null;
    });

    final res = await ref.read(zelaRepositoryProvider).createAnnouncement(
          title: title,
          body: body,
          originLabel: _annOrigin,
          category: _annCategory,
        );
    if (!mounted) return;
    if (res is AppSuccess<void>) {
      _annTitleCtrl.clear();
      _annBodyCtrl.clear();
      await HapticFeedback.mediumImpact();
      ref.read(dataRevisionProvider.notifier).bump();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Comunicado publicado aos cidadãos.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final muniAsync = ref.watch(activeMunicipalityProvider);
    final categories =
        ref.watch(categoriesProvider).asData?.value ?? ItaperunaSeed.categories;
    final departments = ref.watch(departmentsProvider).asData?.value ??
        ItaperunaSeed.departments;
    final teams = ref.watch(teamsProvider).asData?.value ?? ItaperunaSeed.teams;
    final announcements =
        ref.watch(announcementsProvider).asData?.value ?? const <Announcement>[];
    final abuseReports =
        ref.watch(abuseReportsProvider).asData?.value ?? const <AbuseReport>[];

    final primary = Theme.of(context).colorScheme.primary;

    return Title(
      title: 'Catálogos e Configuração • ZelaCidade Admin',
      color: primary,
      child: Scrollbar(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1380),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AdminPageHeader(
                      title: 'Catálogos, Equipes e Governança',
                      subtitle:
                          'Configure categorias de atendimento, setores, comunicados oficiais e fila de moderação.',
                    ),
                    const SizedBox(height: 14),
                    AppStatusFilterBar<int>(
                      padding: EdgeInsets.zero,
                      selectedValue: _activeTab,
                      semanticActionPrefix: 'Abrir aba',
                      activeSuffix: 'aba ativa',
                      itemUnitLabel: 'item(ns)',
                      onSelected: (index) => setState(() => _activeTab = index),
                      segments: [
                        AppFilterSegment(
                          value: 0,
                          label: 'Categorias e SLAs',
                          count: categories.length,
                          icon: LucideIcons.layers,
                        ),
                        AppFilterSegment(
                          value: 1,
                          label: 'Setores e Equipes',
                          count: departments.length + teams.length,
                          icon: LucideIcons.users,
                        ),
                        AppFilterSegment(
                          value: 2,
                          label: 'Comunicados e Modo',
                          count: announcements.length,
                          icon: LucideIcons.megaphone,
                        ),
                        AppFilterSegment(
                          value: 3,
                          label: 'Moderação',
                          count: abuseReports.length,
                          dotColor: abuseReports.isNotEmpty
                              ? tokens.warning
                              : tokens.success,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (_activeTab == 0)
                      _buildCategoriesTab(context, tokens, categories)
                    else if (_activeTab == 1)
                      _buildTeamsTab(context, tokens, departments, teams)
                    else if (_activeTab == 2)
                      _buildAnnouncementsTab(
                        context,
                        muniAsync,
                        announcements,
                      )
                    else
                      _buildModerationTab(context, tokens, abuseReports),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoriesTab(
    BuildContext context,
    AppBrandTokens tokens,
    List<OccurrenceCategory> categories,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoCols = constraints.maxWidth >= 860;
        final cards = [
          for (final cat in categories)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: cat.color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(cat.iconData, size: 19, color: cat.color),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cat.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              'SLA inicial de triagem: ${cat.triageSlaHours}h',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.tabular,
                            ),
                          ],
                        ),
                      ),
                      PriorityBadge(priority: cat.defaultPriority),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    cat.description,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final sub in cat.subcategories)
                        Chip(label: Text(sub.name)),
                    ],
                  ),
                ],
              ),
            ),
        ];

        if (!twoCols) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final card in cards) ...[
                card,
                const SizedBox(height: 10),
              ],
            ],
          );
        }

        return Column(
          children: [
            for (var i = 0; i < cards.length; i += 2) ...[
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: cards[i]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: i + 1 < cards.length
                          ? cards[i + 1]
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }

  Widget _buildTeamsTab(
    BuildContext context,
    AppBrandTokens tokens,
    List<Department> departments,
    List<OperationalTeam> teams,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Setores e Secretarias',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoCols = constraints.maxWidth >= 860;
            final deptCards = [
              for (final d in departments)
                AppCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${d.acronym} • ${d.name}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${d.description} • Expediente: ${d.workingHours}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Chip(label: Text('Triagem ${d.triageSlaHours}h')),
                    ],
                  ),
                ),
            ];
            if (!twoCols) {
              return Column(
                children: [
                  for (final c in deptCards) ...[c, const SizedBox(height: 8)],
                ],
              );
            }
            return Column(
              children: [
                for (var i = 0; i < deptCards.length; i += 2) ...[
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: deptCards[i]),
                        const SizedBox(width: 12),
                        Expanded(
                          child: i + 1 < deptCards.length
                              ? deptCards[i + 1]
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        Text(
          'Equipes Operacionais em Campo',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        for (final t in teams) ...[
          AppCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tokens.primarySoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  LucideIcons.users,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              title: Text(t.name),
              subtitle: Text(
                'Líder: ${t.leaderName} • Cobertura: ${t.serviceArea} • ${t.memberCount} integrantes',
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildAnnouncementsTab(
    BuildContext context,
    AsyncValue<Municipality> muniAsync,
    List<Announcement> announcements,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Regime Institucional do Município',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        muniAsync.when(
          loading: () => const AppSkeletonList(itemCount: 1),
          error: (_, _) => const SizedBox.shrink(),
          data: (muni) => AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Altere o status institucional apenas quando houver convênio formalizado com o município.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final mode in TenantInstitutionalMode.values)
                      ChoiceChip(
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        label: Text(mode.shortBadge),
                        selected: muni.institutionalMode == mode,
                        onSelected: (_) async {
                          if (muni.institutionalMode == mode) return;
                          FocusManager.instance.primaryFocus?.unfocus();
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text(
                                'Alterar vínculo institucional?',
                              ),
                              content: Text(
                                'O banner público de transparência será atualizado para "${mode.shortBadge}" em todas as telas do cidadão.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(ctx).pop(false),
                                  child: const Text('Cancelar'),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      Navigator.of(ctx).pop(true),
                                  child: const Text('Confirmar'),
                                ),
                              ],
                            ),
                          );
                          if (confirm != true || !mounted) return;
                          await ref
                              .read(zelaRepositoryProvider)
                              .updateInstitutionalMode(mode);
                          await HapticFeedback.selectionClick();
                          ref.read(dataRevisionProvider.notifier).bump();
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                InstitutionalBanner(municipality: muni),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Publicar novo comunicado ao cidadão',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _annTitleCtrl,
                onChanged: (_) {
                  if (_annTitleError != null) {
                    setState(() => _annTitleError = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Título do comunicado',
                  errorText: _annTitleError,
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _annOrigin,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Origem declarada'),
                items: const [
                  DropdownMenuItem(
                    value: 'Plataforma ZelaCidade',
                    child: Text('Plataforma ZelaCidade (Independente)'),
                  ),
                  DropdownMenuItem(
                    value: 'Defesa Civil / Informação pública',
                    child: Text('Defesa Civil / Informação pública'),
                  ),
                  DropdownMenuItem(
                    value: 'Prefeitura Parceira',
                    child: Text('Prefeitura Parceira (Convênio)'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _annOrigin = v);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _annCategory,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Tipo'),
                items: const [
                  DropdownMenuItem(value: 'aviso', child: Text('Aviso')),
                  DropdownMenuItem(
                    value: 'alerta',
                    child: Text('Alerta de serviço'),
                  ),
                  DropdownMenuItem(
                    value: 'utilidade',
                    child: Text('Utilidade pública'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _annCategory = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _annBodyCtrl,
                maxLines: 3,
                onChanged: (_) {
                  if (_annBodyError != null) {
                    setState(() => _annBodyError = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Mensagem do comunicado',
                  errorText: _annBodyError,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _publishAnnouncement,
                icon: const Icon(LucideIcons.megaphone, size: 17),
                label: const Text('Publicar comunicado'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final a in announcements) ...[
          AppCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(a.title),
              subtitle: Text('${a.originLabel}\n${a.body}'),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildModerationTab(
    BuildContext context,
    AppBrandTokens tokens,
    List<AbuseReport> abuseReports,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Moderação e Segurança da Informação',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        if (abuseReports.isEmpty)
          const AppEmptyState(
            title: 'Nenhuma sinalização pendente',
            subtitle:
                'Denúncias de exposição pessoal ou conteúdo impróprio enviadas pelos cidadãos aparecem aqui.',
            icon: LucideIcons.shieldCheck,
          )
        else
          for (final report in abuseReports) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${report.occurrenceProtocol} • ${report.reason}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    report.details.orPlaceholder('Sem detalhes adicionais.'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Status moderação: ${report.status}',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  if (report.status == 'pending') ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            context.push('/occurrences/${report.occurrenceId}');
                          },
                          icon: const Icon(LucideIcons.externalLink, size: 16),
                          label: const Text('Inspecionar ocorrência'),
                        ),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.danger,
                          ),
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: Text(
                                  'Ocultar ${report.occurrenceProtocol} do mapa público?',
                                ),
                                content: const Text(
                                  'A ocorrência deixará de aparecer no mapa e buscas públicas dos cidadãos, mantendo o registro na auditoria interna.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(ctx).pop(false),
                                    child: const Text('Cancelar'),
                                  ),
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: tokens.danger,
                                    ),
                                    onPressed: () =>
                                        Navigator.of(ctx).pop(true),
                                    child: const Text('Confirmar ocultação'),
                                  ),
                                ],
                              ),
                            );
                            if (ok != true || !mounted) return;
                            await ref
                                .read(zelaRepositoryProvider)
                                .resolveAbuseReport(
                                  reportId: report.id,
                                  hideOccurrence: true,
                                );
                            await HapticFeedback.mediumImpact();
                            ref.read(dataRevisionProvider.notifier).bump();
                          },
                          icon: const Icon(LucideIcons.eyeOff, size: 16),
                          label: const Text('Ocultar do mapa público'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            await ref
                                .read(zelaRepositoryProvider)
                                .resolveAbuseReport(
                                  reportId: report.id,
                                  hideOccurrence: false,
                                );
                            await HapticFeedback.lightImpact();
                            ref.read(dataRevisionProvider.notifier).bump();
                          },
                          icon: const Icon(LucideIcons.check, size: 16),
                          label: const Text('Arquivar denúncia'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}
