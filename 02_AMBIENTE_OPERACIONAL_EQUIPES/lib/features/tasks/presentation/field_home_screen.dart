import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:zela_core/zela_core.dart';

/// E02 / E03 / E15 / E16 / E17 — Painel inicial da equipe operacional em campo.
class FieldHomeScreen extends ConsumerStatefulWidget {
  const FieldHomeScreen({super.key});

  @override
  ConsumerState<FieldHomeScreen> createState() => _FieldHomeScreenState();
}

enum _FieldFilter { active, urgent, overdue, history }

class _FieldHomeScreenState extends ConsumerState<FieldHomeScreen> {
  final _searchCtrl = TextEditingController();
  _FieldFilter _filter = _FieldFilter.active;
  String _version = '1.0.0+1';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmSignOut() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Encerrar turno da equipe?'),
        content: const Text(
          'Você voltará para a tela de acesso para trocar de equipe ou usuário.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Continuar no turno'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await HapticFeedback.mediumImpact();
      await ref.read(sessionProvider.notifier).signOut();
      if (!mounted) return;
      context.go('/login');
    }
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _version = '${info.version}+${info.buildNumber}');
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final session = ref.watch(sessionProvider).asData?.value;
    final ordersAsync = ref.watch(workOrdersProvider);
    final isOffline = ref.watch(offlineModeProvider);
    final pendingSync = ref.watch(pendingSyncCountProvider).asData?.value ?? 0;

    return Title(
      title: 'Ordens de Serviço • ZelaCidade Equipes',
      color: Theme.of(context).colorScheme.primary,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Ordens de serviço'),
              Text(
                session?.fullName ?? 'Equipe Tapa-Buraco e Drenagem Alfa',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Mapa de tarefas e fila offline',
              icon: const Icon(LucideIcons.mapPin),
              onPressed: () => context.push('/tasks/map'),
            ),
            IconButton(
              tooltip: 'Alternar tema claro/escuro',
              icon: Icon(
                ref.watch(themeModeProvider) == ThemeMode.dark
                    ? LucideIcons.sun
                    : LucideIcons.moon,
              ),
              onPressed: () {
                HapticFeedback.selectionClick();
                ref.read(themeModeProvider.notifier).toggle();
              },
            ),
            IconButton(
              tooltip: 'Sair ou trocar equipe',
              icon: const Icon(LucideIcons.logOut),
              onPressed: _confirmSignOut,
            ),
          ],
        ),
        body: Column(
          children: [
            if (isOffline || pendingSync > 0)
              Material(
                color: isOffline ? tokens.warningBg : tokens.infoBg,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isOffline ? LucideIcons.wifiOff : LucideIcons.upload,
                        size: 16,
                        color: isOffline ? tokens.warning : tokens.info,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isOffline
                              ? 'Modo offline ativo — atualizações aguardam rede ($pendingSync pendente(s)).'
                              : '$pendingSync atualização(ões) pendente(s) de confirmação do servidor.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: tokens.textPrimary,
                              ),
                        ),
                      ),
                      if (!isOffline && pendingSync > 0)
                        TextButton(
                          onPressed: () async {
                            await ref
                                .read(zelaRepositoryProvider)
                                .syncPendingQueue();
                            ref.read(dataRevisionProvider.notifier).bump();
                          },
                          child: const Text('Sincronizar'),
                        ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: ordersAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(16),
                  child: AppSkeletonList(),
                ),
                error: (_, _) => AppErrorView(
                  message: 'Não foi possível carregar as ordens de serviço.',
                  onRetry: () => ref.read(dataRevisionProvider.notifier).bump(),
                ),
                data: (all) {
                  final active = all.where((w) => !w.status.isDone).toList();
                  final urgent = all
                      .where(
                        (w) =>
                            !w.status.isDone &&
                            (w.priority == OccurrencePriority.critical ||
                                w.priority == OccurrencePriority.high),
                      )
                      .toList();
                  final overdue =
                      all.where((w) => w.isOverdue).toList();
                  final history =
                      all.where((w) => w.status.isDone).toList();

                    final query = _searchCtrl.text.trim().toLowerCase();
                    final baseList = switch (_filter) {
                      _FieldFilter.active => active,
                      _FieldFilter.urgent => urgent,
                      _FieldFilter.overdue => overdue,
                      _FieldFilter.history => history,
                    };
                    final currentList = query.isEmpty
                        ? baseList
                        : baseList.where((w) {
                            return w.osNumber.toLowerCase().contains(query) ||
                                w.occurrenceProtocol
                                    .toLowerCase()
                                    .contains(query) ||
                                w.title.toLowerCase().contains(query) ||
                                w.normalizedAddress
                                    .toLowerCase()
                                    .contains(query) ||
                                w.neighborhoodName
                                    .toLowerCase()
                                    .contains(query);
                          }).toList(growable: false);

                    final primary = Theme.of(context).colorScheme.primary;

                    return RefreshIndicator(
                      onRefresh: () async {
                        ref.read(dataRevisionProvider.notifier).bump();
                      },
                      child: Scrollbar(
                        child: ListView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: edgeToEdgeScrollPadding(
                            context,
                            horizontal: 16,
                            extraBottom: 28,
                          ),
                          children: [
                            Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 900),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _KpiMiniCard(
                                            label: 'Atribuídas',
                                            value: active.length,
                                            color: primary,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: _KpiMiniCard(
                                            label: 'Urgentes',
                                            value: urgent.length,
                                            color: tokens.warning,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: _KpiMiniCard(
                                            label: 'Atrasadas',
                                            value: overdue.length,
                                            color: tokens.danger,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    TextField(
                                      controller: _searchCtrl,
                                      onChanged: (_) => setState(() {}),
                                      decoration: InputDecoration(
                                        hintText:
                                            'Buscar por OS, protocolo, rua ou bairro...',
                                        prefixIcon: const Icon(
                                          LucideIcons.search,
                                          size: 18,
                                        ),
                                        suffixIcon: _searchCtrl.text.isNotEmpty
                                            ? IconButton(
                                                tooltip: 'Limpar busca',
                                                icon: const Icon(
                                                  LucideIcons.x,
                                                  size: 16,
                                                ),
                                                onPressed: () {
                                                  _searchCtrl.clear();
                                                  setState(() {});
                                                },
                                              )
                                            : null,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    AppCard(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 4,
                                      ),
                                      child: SwitchListTile(
                                        contentPadding: EdgeInsets.zero,
                                        secondary: const Icon(
                                          LucideIcons.wifiOff,
                                          size: 18,
                                        ),
                                        title: const Text(
                                          'Trabalhar em modo offline (campo)',
                                        ),
                                        subtitle: const Text(
                                          'Registra fotos e etapas localmente sem confirmar sincronização até enviar.',
                                        ),
                                        value: isOffline,
                                        onChanged: (v) async {
                                          await HapticFeedback.selectionClick();
                                          ref
                                              .read(offlineModeProvider.notifier)
                                              .setOffline(v);
                                        },
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    AppStatusFilterBar<_FieldFilter>(
                                      padding: EdgeInsets.zero,
                                      selectedValue: _filter,
                                      onSelected: (val) =>
                                          setState(() => _filter = val),
                                      segments: [
                                        AppFilterSegment(
                                          value: _FieldFilter.active,
                                          label: 'Em aberto',
                                          count: active.length,
                                          dotColor: primary,
                                        ),
                                        AppFilterSegment(
                                          value: _FieldFilter.urgent,
                                          label: 'Urgentes',
                                          count: urgent.length,
                                          dotColor: tokens.warning,
                                        ),
                                        AppFilterSegment(
                                          value: _FieldFilter.overdue,
                                          label: 'Atrasadas',
                                          count: overdue.length,
                                          dotColor: tokens.danger,
                                        ),
                                        AppFilterSegment(
                                          value: _FieldFilter.history,
                                          label: 'Histórico',
                                          count: history.length,
                                          dotColor: tokens.success,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    if (currentList.isEmpty)
                                      AppEmptyState(
                                        title: query.isNotEmpty
                                            ? 'Nenhuma OS corresponde à busca'
                                            : 'Nenhuma ordem de serviço nesta fila',
                                        subtitle: query.isNotEmpty
                                            ? 'Limpe o campo de busca ou troque o filtro.'
                                            : 'Altere o filtro acima ou aguarde novas atribuições do gestor.',
                                        actionLabel:
                                            query.isNotEmpty ? 'Limpar busca' : null,
                                        onAction: query.isNotEmpty
                                            ? () {
                                                _searchCtrl.clear();
                                                setState(() {});
                                              }
                                            : null,
                                        icon: LucideIcons.clipboardList,
                                      )
                                    else
                                      for (final wo in currentList) ...[
                                        AppPressable(
                                          key: ValueKey(wo.id),
                                          semanticLabel:
                                              'Ordem de serviço ${wo.osNumber}: ${wo.title}. Status: ${wo.status.label}. Prioridade: ${wo.priority.label}. Bairro ${wo.neighborhoodName}, ${wo.normalizedAddress}.${wo.pendingSync ? ' Sincronização pendente.' : ''}',
                                          onTap: () => context
                                              .push('/work-orders/${wo.id}'),
                                          child: AppCard(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Wrap(
                                                  spacing: 8,
                                                  runSpacing: 6,
                                                  crossAxisAlignment:
                                                      WrapCrossAlignment.center,
                                                  children: [
                                                    Text(
                                                      wo.osNumber,
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .labelMedium
                                                          ?.tabular,
                                                    ),
                                                    PriorityBadge(
                                                      priority: wo.priority,
                                                    ),
                                                    WorkOrderStatusBadge(
                                                      status: wo.status,
                                                      compact: true,
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 8),
                                                Text(
                                                  wo.title,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleMedium,
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  '${wo.normalizedAddress} (${wo.neighborhoodName})',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .bodySmall,
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  'Checklist ${wo.checklist.where((c) => c.completed).length}/${wo.checklist.length} • ${wo.evidences.length} evidência(s)',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .labelSmall
                                                      ?.tabular
                                                      .copyWith(
                                                        color:
                                                            tokens.textSecondary,
                                                      ),
                                                ),
                                                const SizedBox(height: 8),
                                                Row(
                                                  children: [
                                                    Icon(
                                                      LucideIcons.clock,
                                                      size: 14,
                                                      color: wo.isOverdue
                                                          ? tokens.danger
                                                          : tokens.textMuted,
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Expanded(
                                                      child: Text(
                                                        wo.isOverdue
                                                            ? 'SLA interno vencido'
                                                            : 'Prazo: ${AppFormatters.dateTime(wo.slaDueAt)}',
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: Theme.of(context)
                                                            .textTheme
                                                            .labelSmall
                                                            ?.tabular
                                                            .copyWith(
                                                              color: wo.isOverdue
                                                                  ? tokens
                                                                      .danger
                                                                  : tokens
                                                                      .textMuted,
                                                            ),
                                                      ),
                                                    ),
                                                    if (wo.pendingSync) ...[
                                                      const SizedBox(width: 8),
                                                      Icon(
                                                        LucideIcons.wifiOff,
                                                        size: 14,
                                                        color: tokens.warning,
                                                      ),
                                                    ],
                                                    const SizedBox(width: 6),
                                                    Icon(
                                                      LucideIcons.chevronRight,
                                                      size: 16,
                                                      color: tokens.textMuted,
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                      ],
                                    const SizedBox(height: 12),
                                    Center(
                                      child: Text(
                                        'ZelaCidade Equipes • Versão $_version',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.tabular,
                                      ),
                                    ),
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
          ],
        ),
      ),
    );
  }
}

class _KpiMiniCard extends StatelessWidget {
  const _KpiMiniCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppFormatters.integer(value),
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.tabular
                .copyWith(color: color),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}
