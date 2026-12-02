import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

import '../../../core/widgets/admin_page_header.dart';

/// Relatórios / Exportação CSV, Auditoria Imutável e Integração Supabase.
class GovernanceAndExportScreen extends ConsumerWidget {
  const GovernanceAndExportScreen({super.key});

  String _buildCsv(List<Occurrence> list) {
    final buf = StringBuffer()
      ..writeln('protocolo,titulo,status,prioridade,bairro,endereco,apoios,criada_em');
    for (final o in list) {
      final cleanTitle = o.title.replaceAll('"', '""');
      final cleanAddr = o.normalizedAddress.replaceAll('"', '""');
      buf.writeln(
        '"${o.protocol}","$cleanTitle","${o.status.wireName}","${o.priority.wireName}","${o.neighborhoodId}","$cleanAddr",${o.supportCount},"${o.createdAt.toIso8601String()}"',
      );
    }
    return buf.toString();
  }

  Future<void> _previewAndCopyCsv(
    BuildContext context,
    List<Occurrence> list,
  ) async {
    final csv = _buildCsv(list);
    await Clipboard.setData(ClipboardData(text: csv));
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Relatório CSV gerado e copiado'),
        content: SizedBox(
          width: 620,
          child: SingleChildScrollView(
            child: SelectableText(
              csv,
              style: Theme.of(ctx).textTheme.bodySmall?.tabular,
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
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final repo = ref.watch(zelaRepositoryProvider);
    final config = ref.watch(appConfigProvider);
    final occurrences =
        ref.watch(allOccurrencesProvider).asData?.value ?? const <Occurrence>[];
    final auditAsync = ref.watch(auditLogsProvider);

    return Title(
      title: 'Auditoria e Integração • ZelaCidade Admin',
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
                          'Trilha imutável de ações administrativas, exportação CSV e diagnóstico de backend.',
                      actions: [
                        FilledButton.icon(
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            _previewAndCopyCsv(context, occurrences);
                          },
                          icon: const Icon(LucideIcons.download, size: 17),
                          label: Text(
                            'Exportar CSV (${AppFormatters.integer(occurrences.length)})',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
          AppCard(
            backgroundColor:
                repo.isRemoteSupabase ? tokens.successBg : tokens.civicTint,
            borderColor:
                repo.isRemoteSupabase ? tokens.success : tokens.civicBorder,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      repo.isRemoteSupabase
                          ? LucideIcons.circleCheck
                          : LucideIcons.info,
                      size: 18,
                      color: repo.isRemoteSupabase
                          ? tokens.success
                          : Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        repo.isRemoteSupabase
                            ? 'Conectado ao Supabase em Produção / Homologação'
                            : 'Modo Piloto Local Ativo — Pronto para Conectar ao Supabase',
                        style: Theme.of(context).textTheme.titleMedium,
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
          Text(
            'Registro de Auditoria do Sistema',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          auditAsync.when(
            loading: () => const AppSkeletonList(itemCount: 3),
            error: (_, _) => AppErrorView(
              message: 'Não foi possível ler os logs de auditoria.',
              onRetry: () => ref.read(dataRevisionProvider.notifier).bump(),
            ),
            data: (logs) {
              if (logs.isEmpty) {
                return const AppEmptyState(
                  title: 'Nenhum evento auditado ainda',
                  subtitle:
                      'Alterações de status, emissões de OS e mudanças de modo institucional são gravadas automaticamente.',
                  icon: LucideIcons.shieldCheck,
                );
              }
              return Column(
                children: [
                  for (final log in logs) ...[
                    AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: tokens.primarySoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              LucideIcons.shieldCheck,
                              size: 17,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: tokens.primarySoft,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Text(
                                        log.action,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                              fontWeight: FontWeight.w700,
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
                                  style: Theme.of(context).textTheme.bodySmall,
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
