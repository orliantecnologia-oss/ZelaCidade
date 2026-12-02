import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

import '../../../core/widgets/admin_page_header.dart';

/// Central de Governança: Exportação CSV/JSON com filtros, Relatório Executivo,
/// Auditoria Imutável pesquisável e Diagnóstico Supabase.
class GovernanceAndExportScreen extends ConsumerStatefulWidget {
  const GovernanceAndExportScreen({super.key});

  @override
  ConsumerState<GovernanceAndExportScreen> createState() =>
      _GovernanceAndExportScreenState();
}

class _GovernanceAndExportScreenState
    extends ConsumerState<GovernanceAndExportScreen> {
  final _auditSearchCtrl = TextEditingController();
  OccurrenceStatus? _exportStatusFilter;

  @override
  void dispose() {
    _auditSearchCtrl.dispose();
    super.dispose();
  }

  List<Occurrence> _filteredOccurrences(List<Occurrence> list) {
    if (_exportStatusFilter == null) return list;
    return list
        .where((o) => o.status == _exportStatusFilter)
        .toList(growable: false);
  }

  String _buildCsv(List<Occurrence> list) {
    final buf = StringBuffer()
      ..writeln(
        'protocolo,titulo,status,prioridade,bairro,endereco,apoios,sla_vencido,criada_em,atualizada_em',
      );
    for (final o in list) {
      final cleanTitle = o.title.replaceAll('"', '""');
      final cleanAddr = o.normalizedAddress.replaceAll('"', '""');
      buf.writeln(
        '"${o.protocol}","$cleanTitle","${o.status.wireName}","${o.priority.wireName}","${o.neighborhoodId}","$cleanAddr",${o.supportCount},${o.isSlaOverdue},"${o.createdAt.toIso8601String()}","${o.updatedAt.toIso8601String()}"',
      );
    }
    return buf.toString();
  }

  String _buildJson(List<Occurrence> list) {
    final payload = [
      for (final o in list)
        {
          'protocol': o.protocol,
          'title': o.title,
          'status': o.status.label,
          'priority': o.priority.label,
          'neighborhoodId': o.neighborhoodId,
          'address': o.normalizedAddress,
          'supportCount': o.supportCount,
          'slaOverdue': o.isSlaOverdue,
          'createdAt': o.createdAt.toIso8601String(),
          'updatedAt': o.updatedAt.toIso8601String(),
        },
    ];
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  String _buildExecutiveSummary(
    Municipality? muni,
    AnalyticsSnapshot? snap,
    List<Occurrence> filtered,
  ) {
    final city = muni?.displayCity ?? 'Itaperuna • RJ';
    final buf = StringBuffer()
      ..writeln('RELATÓRIO EXECUTIVO DE ZELADORIA URBANA — ZELACIDADE')
      ..writeln('Município: $city')
      ..writeln('Gerado em: ${AppFormatters.fullDateTime(DateTime.now())}')
      ..writeln('====================================================')
      ..writeln('Registros no recorte exportado: ${filtered.length}');
    if (snap != null) {
      buf
        ..writeln(
          'Taxa de resolução (${snap.period.label}): ${snap.resolutionRatePercent.round()}% (${snap.resolvedCount} de ${snap.totalCount})',
        )
        ..writeln(
          'Tempo médio de solução: ${AppFormatters.decimal(snap.avgResolutionHours)} horas',
        )
        ..writeln('Ocorrências com SLA vencido: ${snap.overdueCount}')
        ..writeln(
          'Nota média de satisfação cidadã: ${AppFormatters.decimal(snap.satisfactionAverage)}/5',
        )
        ..writeln('')
        ..writeln('DESEMPENHO POR SECRETARIA:')
        ..writeln(
          snap.departmentSla.isEmpty
              ? '- Sem secretarias com demanda neste recorte'
              : snap.departmentSla
                  .map(
                    (d) =>
                        '- ${d.acronym} (${d.name}): ${d.total} demanda(s), ${d.onTimePercent.round()}% no prazo, média ${AppFormatters.decimal(d.avgResolutionHours)}h',
                  )
                  .join('\n'),
        )
        ..writeln('')
        ..writeln('PRINCIPAIS BAIRROS POR DEMANDA:')
        ..writeln(
          snap.neighborhoodRanking
              .take(5)
              .map(
                (n) =>
                    '- ${n.name}: ${n.total} registro(s), ${n.resolved} resolvida(s), ${n.supportSum} apoio(s)',
              )
              .join('\n'),
        );
    }
    return buf.toString();
  }

  Future<void> _exportAndPreview({
    required String filename,
    required String mimeType,
    required String title,
    required String content,
  }) async {
    final downloaded = await downloadTextFile(
      filename: filename,
      content: content,
      mimeType: mimeType,
    );
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  downloaded
                      ? 'Arquivo "$filename" baixado e copiado para a área de transferência.'
                      : 'Conteúdo copiado para a área de transferência ($filename).',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                SelectableText(
                  content,
                  style: Theme.of(ctx).textTheme.bodySmall?.tabular,
                ),
              ],
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final repo = ref.watch(zelaRepositoryProvider);
    final config = ref.watch(appConfigProvider);
    final muni = ref.watch(activeMunicipalityProvider).asData?.value;
    final snap = ref.watch(analyticsSnapshotProvider).asData?.value;
    final occurrences =
        ref.watch(allOccurrencesProvider).asData?.value ?? const <Occurrence>[];
    final filteredExport = _filteredOccurrences(occurrences);
    final auditAsync = ref.watch(auditLogsProvider);
    final auditQuery = _auditSearchCtrl.text.trim().toLowerCase();

    return Title(
      title: 'Auditoria e Exportação • ZelaCidade Admin',
      color: Theme.of(context).colorScheme.primary,
      child: Scrollbar(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1380),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AdminPageHeader(
                      title: 'Auditoria, Relatórios e Conexão Supabase',
                      subtitle:
                          'Exportação real em CSV/JSON, resumo executivo para reuniões e trilha imutável.',
                      actions: [
                        OutlinedButton.icon(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            _exportAndPreview(
                              filename: 'zelacidade-resumo-executivo.txt',
                              mimeType: 'text/plain',
                              title: 'Relatório Executivo Gerencial',
                              content: _buildExecutiveSummary(
                                muni,
                                snap,
                                filteredExport,
                              ),
                            );
                          },
                          icon: const Icon(LucideIcons.fileText, size: 16),
                          label: const Text('Relatório Executivo'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            _exportAndPreview(
                              filename: 'zelacidade-ocorrencias.json',
                              mimeType: 'application/json',
                              title: 'Exportação JSON',
                              content: _buildJson(filteredExport),
                            );
                          },
                          icon: const Icon(LucideIcons.download, size: 16),
                          label: const Text('JSON'),
                        ),
                        FilledButton.icon(
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            _exportAndPreview(
                              filename: 'zelacidade-ocorrencias.csv',
                              mimeType: 'text/csv',
                              title: 'Exportação CSV',
                              content: _buildCsv(filteredExport),
                            );
                          },
                          icon: const Icon(LucideIcons.download, size: 17),
                          label: Text(
                            'CSV (${AppFormatters.integer(filteredExport.length)})',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 240,
                              maxWidth: 340,
                            ),
                            child: DropdownButtonFormField<OccurrenceStatus?>(
                              initialValue: _exportStatusFilter,
                              isExpanded: true,
                              isDense: true,
                              decoration: const InputDecoration(
                                labelText: 'Filtrar exportação por status',
                              ),
                              items: [
                                const DropdownMenuItem<OccurrenceStatus?>(
                                  value: null,
                                  child: Text('Todos os status'),
                                ),
                                for (final s in OccurrenceStatus.values)
                                  DropdownMenuItem<OccurrenceStatus?>(
                                    value: s,
                                    child: Text(s.label),
                                  ),
                              ],
                              onChanged: (v) =>
                                  setState(() => _exportStatusFilter = v),
                            ),
                          ),
                          Text(
                            '${AppFormatters.integer(filteredExport.length)} ocorrência(s) selecionada(s) para exportação',
                            style:
                                Theme.of(context).textTheme.bodySmall?.tabular,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppCard(
                      backgroundColor: repo.isRemoteSupabase
                          ? tokens.successBg
                          : tokens.civicTint,
                      borderColor: repo.isRemoteSupabase
                          ? tokens.success
                          : tokens.civicBorder,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ExcludeSemantics(
                                child: Icon(
                                  repo.isRemoteSupabase
                                      ? LucideIcons.circleCheck
                                      : LucideIcons.info,
                                  size: 18,
                                  color: repo.isRemoteSupabase
                                      ? tokens.success
                                      : Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  repo.isRemoteSupabase
                                      ? 'Conectado ao Supabase em Produção / Homologação'
                                      : 'Modo Piloto Local Ativo — Pronto para Conectar ao Supabase',
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            repo.isRemoteSupabase
                                ? 'URL ativa: ${config.supabaseUrl}'
                                : 'Execute as migrations SQL 0001..0006 no projeto Supabase e compile com --dart-define-from-file=supabase/env.prod.example.json para alternar automaticamente sem alterar telas.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            'Registro de Auditoria do Sistema',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 240,
                            maxWidth: 360,
                          ),
                          child: TextField(
                            controller: _auditSearchCtrl,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              isDense: true,
                              labelText: 'Filtrar trilha de auditoria',
                              prefixIcon: const Icon(LucideIcons.search, size: 16),
                              suffixIcon: _auditSearchCtrl.text.isNotEmpty
                                  ? IconButton(
                                      tooltip: 'Limpar filtro',
                                      icon: const Icon(LucideIcons.x, size: 15),
                                      onPressed: () {
                                        _auditSearchCtrl.clear();
                                        setState(() {});
                                      },
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    auditAsync.when(
                      loading: () => const AppSkeletonList(itemCount: 3),
                      error: (_, _) => AppErrorView(
                        message: 'Não foi possível ler os logs de auditoria.',
                        onRetry: () =>
                            ref.read(dataRevisionProvider.notifier).bump(),
                      ),
                      data: (logs) {
                        final visibleLogs = auditQuery.isEmpty
                            ? logs
                            : logs
                                .where(
                                  (l) =>
                                      l.action
                                          .toLowerCase()
                                          .contains(auditQuery) ||
                                      l.actorName
                                          .toLowerCase()
                                          .contains(auditQuery) ||
                                      l.entityId
                                          .toLowerCase()
                                          .contains(auditQuery) ||
                                      l.summary
                                          .toLowerCase()
                                          .contains(auditQuery),
                                )
                                .toList(growable: false);

                        if (visibleLogs.isEmpty) {
                          return const AppEmptyState(
                            title: 'Nenhum evento auditado neste filtro',
                            subtitle:
                                'Alterações de status, emissões de OS, cadastros e mudanças de modo são gravados automaticamente.',
                            icon: LucideIcons.shieldCheck,
                          );
                        }
                        return Column(
                          children: [
                            for (final log in visibleLogs) ...[
                              MergeSemantics(
                                child: AppCard(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      ExcludeSemantics(
                                        child: Container(
                                          width: 34,
                                          height: 34,
                                          decoration: BoxDecoration(
                                            color: tokens.primarySoft,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Icon(
                                            LucideIcons.shieldCheck,
                                            size: 17,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 4,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: tokens.primarySoft,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            99),
                                                  ),
                                                  child: Text(
                                                    log.action,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .labelSmall
                                                        ?.copyWith(
                                                          color:
                                                              Theme.of(context)
                                                                  .colorScheme
                                                                  .primary,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                  ),
                                                ),
                                                Text(
                                                  '${log.entityName} (${log.entityId})',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .labelSmall
                                                      ?.tabular,
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              log.summary,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall,
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Por ${log.actorName} em ${AppFormatters.fullDateTime(log.createdAt)}',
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
                              ),
                              const SizedBox(height: 8),
                            ],
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
