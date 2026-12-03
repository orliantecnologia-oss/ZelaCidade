import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:zela_core/zela_core.dart';

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('pt_BR');
  });
  group('ZelaCidade — Regras de Negócio Core (RN001-RN030)', () {
    test('RN019: criação com mesmo clientRequestId é idempotente', () async {
      final repo = PilotZelaRepository();
      await repo.signIn(identifier: 'mariana@exemplo.com', password: 'password123');

      const draft = CreateOccurrenceDraft(
        clientRequestId: 'req-fixed-uuid-123',
        categoryId: 'cat-vias',
        subcategoryId: 'sub-vias-1',
        neighborhoodId: 'nb-centro',
        title: 'Buraco próximo à praça',
        description: 'Buraco atrapalhando passagem de ônibus na via principal.',
        normalizedAddress: 'Rua Dez de Maio, 100 - Centro, Itaperuna',
        latitude: -21.2051,
        longitude: -41.8891,
      );

      final first = await repo.createOccurrence(draft);
      final second = await repo.createOccurrence(draft);

      expect(first, isA<AppSuccess<Occurrence>>());
      expect(second, isA<AppSuccess<Occurrence>>());

      final firstOcc = (first as AppSuccess<Occurrence>).value;
      final secondOcc = (second as AppSuccess<Occurrence>).value;

      expect(secondOcc.id, firstOcc.id);
      expect(secondOcc.protocol, firstOcc.protocol);
    });

    test('RN007 e RN027: triagem exige motivo para encerramento sem execução e mudança de prioridade', () async {
      final repo = PilotZelaRepository();
      await repo.signIn(
        identifier: 'admin@zelacidade.com',
        password: 'password123',
        preferredPilotRole: UserRole.institutionalAdmin,
      );

      final all = await repo.getAllOccurrences(ItaperunaSeed.municipalityId);
      final target = all.first;

      final closeWithoutReason = await repo.triageOccurrence(
        occurrenceId: target.id,
        newStatus: OccurrenceStatus.closedWithoutExecution,
        priority: target.priority,
        departmentId: target.departmentId,
        categoryId: target.categoryId,
        reason: '',
        publicNote: 'Tentativa sem motivo',
      );
      expect(closeWithoutReason, isA<AppError<void>>());

      final priorityWithoutReason = await repo.triageOccurrence(
        occurrenceId: target.id,
        newStatus: OccurrenceStatus.inTriage,
        priority: OccurrencePriority.critical,
        departmentId: target.departmentId,
        categoryId: target.categoryId,
        reason: '',
        publicNote: 'Mudança sem justificativa',
      );
      expect(priorityWithoutReason, isA<AppError<void>>());
    });

    test('RN008: notas internas nunca são expostas em citizenVisibleComments', () async {
      final repo = PilotZelaRepository();
      final occ = await repo.getOccurrenceById('occ-1');
      expect(occ, isNotNull);
      expect(occ!.comments.any((c) => c.isInternal), isTrue);
      expect(occ.citizenVisibleComments.any((c) => c.isInternal), isFalse);
    });

    test('Radar anti-duplicidade encontra ocorrência aberta próxima da mesma categoria', () async {
      final repo = PilotZelaRepository();
      final matches = await repo.findNearbyDuplicates(
        municipalityId: ItaperunaSeed.municipalityId,
        categoryId: 'cat-vias',
        latitude: -21.2047,
        longitude: -41.8884,
        radiusMeters: 90,
      );
      expect(matches.any((m) => m.id == 'occ-1'), isTrue);
    });

    test('Modo offline cria item pendente e sincroniza ao retornar conexão', () async {
      final repo = PilotZelaRepository();
      await repo.signIn(identifier: 'mariana@exemplo.com', password: 'password123');
      repo.setOfflineSimulated(true);

      final res = await repo.createOccurrence(
        const CreateOccurrenceDraft(
          clientRequestId: 'req-offline-001',
          categoryId: 'cat-limpeza',
          neighborhoodId: 'nb-surubi',
          title: 'Entulho na calçada',
          description: 'Entulho acumulado impedindo passagem de pedestres.',
          normalizedAddress: 'Rua Principal, 20 - Surubi, Itaperuna',
          latitude: -21.1924,
          longitude: -41.8842,
        ),
      );
      expect(res, isA<AppSuccess<Occurrence>>());
      expect((res as AppSuccess<Occurrence>).value.pendingSync, isTrue);
      expect(await repo.getPendingSyncCount(), 1);

      repo.setOfflineSimulated(false);
      final synced = await repo.syncPendingQueue();
      expect(synced, isA<AppSuccess<int>>());
      expect((synced as AppSuccess<int>).value, 1);
      expect(await repo.getPendingSyncCount(), 0);
    });

    test('Formatadores mascaram telefone e anonimizam coordenada pública', () {
      expect(AppFormatters.formatPhoneBr('5522998423109'), '(22) 99842-3109');
      expect((null as String?).orPlaceholder(), '—');
      expect('null'.orPlaceholder(), '—');
      final pub = AppFormatters.anonymizeCoordinate(-21.204689, -41.888342);
      expect(pub.$1, -21.205);
      expect(pub.$2, -41.888);
    });
  });

  group('ZelaCore — Acessibilidade & Widgets Compartilhados (WCAG 2.2 AA)', () {
    testWidgets('AppPressable ativa por teclado (Enter) e preserva semântica única',
        (tester) async {
      final handle = tester.ensureSemantics();
      try {
        var taps = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Center(
                child: AppPressable(
                  autofocus: true,
                  semanticLabel: 'Abrir protocolo piloto',
                  onTap: () => taps++,
                  child: const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Conteúdo visual interno'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(taps, 1);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      } finally {
        handle.dispose();
      }
    });

    testWidgets(
        'State Triad (Empty/Error) e Timeline funcionam em tema claro/escuro e escala 2.0x',
        (tester) async {
      final handle = tester.ensureSemantics();
      try {
        for (final theme in [AppTheme.light, AppTheme.dark]) {
          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(
                size: Size(390, 844),
                textScaler: TextScaler.linear(2.0),
              ),
              child: MaterialApp(
                theme: theme,
                home: Scaffold(
                  body: Column(
                    children: [
                      Expanded(
                        child: AppEmptyState(
                          title: 'Nenhuma ocorrência encontrada',
                          subtitle: 'Tente alterar os filtros aplicados.',
                          actionLabel: 'Limpar filtros',
                          onAction: () {},
                        ),
                      ),
                      Expanded(
                        child: AppErrorView(
                          message: 'Sem resposta temporária do servidor.',
                          onRetry: () {},
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        }

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              textScaler: TextScaler.linear(2.0),
            ),
            child: MaterialApp(
              theme: AppTheme.light,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      OccurrenceTimelineView(
                        currentStatus: OccurrenceStatus.inExecution,
                        history: ItaperunaSeed.occurrences().first.history,
                      ),
                      AppAttachmentPreview(
                        attachment: MediaAttachment(
                          id: 'att-test',
                          label: 'Tampa danificada',
                          stage: 'after',
                          createdAt: DateTime(2026, 12, 1),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      } finally {
        handle.dispose();
      }
    });

    testWidgets(
        'AppStatusFilterBar adapta mobile 2x2 e desktop sem overflow em 2.0x',
        (tester) async {
      final handle = tester.ensureSemantics();
      try {
        for (final scenario in <(Size, ThemeData, double)>[
          (const Size(390, 844), AppTheme.light, 1.0),
          (const Size(390, 844), AppTheme.dark, 1.0),
          (const Size(390, 844), AppTheme.light, 2.0),
          (const Size(1280, 820), AppTheme.light, 1.0),
        ]) {
          var selected = 'all';
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                size: scenario.$1,
                textScaler: TextScaler.linear(scenario.$3),
              ),
              child: MaterialApp(
                theme: scenario.$2,
                home: Scaffold(
                  body: StatefulBuilder(
                    builder: (ctx, setState) => AppStatusFilterBar<String>(
                      selectedValue: selected,
                      onSelected: (v) => setState(() => selected = v),
                      segments: [
                        AppFilterSegment(
                          value: 'all',
                          label: 'Todas',
                          count: 9,
                          dotColor: Theme.of(ctx).colorScheme.primary,
                        ),
                        AppFilterSegment(
                          value: 'open',
                          label: 'Em aberto',
                          count: 2,
                          dotColor: ctx.tokens.info,
                        ),
                        AppFilterSegment(
                          value: 'progress',
                          label: 'Em andamento',
                          count: 6,
                          dotColor: ctx.tokens.warning,
                        ),
                        AppFilterSegment(
                          value: 'done',
                          label: 'Concluídas',
                          count: 1,
                          dotColor: ctx.tokens.success,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 260));
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

          await tester.tap(find.text('Concluídas'));
          await tester.pump(const Duration(milliseconds: 260));
          expect(tester.takeException(), isNull);
        }
      } finally {
        handle.dispose();
      }
    });

    test('AnalyticsSnapshot, CRUD de catálogos, triagem em lote e engajamento cidadão', () async {
      final repo = PilotZelaRepository();
      final occs = await repo.getAllOccurrences(ItaperunaSeed.municipalityId);
      final wos = await repo.getWorkOrders(ItaperunaSeed.municipalityId);
      final cats = await repo.getCategories(ItaperunaSeed.municipalityId);
      final depts = await repo.getDepartments(ItaperunaSeed.municipalityId);
      final nbs = await repo.getNeighborhoods(ItaperunaSeed.municipalityId);

      final snap = computeAnalyticsSnapshot(
        occurrences: occs,
        workOrders: wos,
        categories: cats,
        departments: depts,
        neighborhoods: nbs,
        period: AnalyticsPeriod.days30,
      );
      expect(snap.trendBuckets.length, 6);
      expect(snap.categorySlices, isNotEmpty);
      expect(snap.departmentSla, isNotEmpty);
      expect(snap.neighborhoodRanking, isNotEmpty);
      expect(snap.resolvedShowcase, isNotEmpty);

      await repo.setPreferredNeighborhood('nb-centro');
      expect(repo.preferredNeighborhoodId, 'nb-centro');

      final followRes = await repo.toggleFollowOccurrence('occ-3');
      expect(followRes, isA<AppSuccess<bool>>());
      expect(repo.followedOccurrenceIds.contains('occ-3'), isTrue);

      final catRes = await repo.upsertCategory(
        name: 'Acessibilidade em Calçadas',
        description: 'Rampas e piso tátil.',
        defaultDepartmentId: depts.first.id,
        defaultPriority: OccurrencePriority.high,
        triageSlaHours: 12,
        isActive: true,
      );
      expect(catRes, isA<AppSuccess<OccurrenceCategory>>());

      final teamRes = await repo.upsertTeam(
        name: 'Equipe Sinalização Extra',
        departmentId: depts.first.id,
        leaderName: 'Marina Silva',
        serviceArea: 'Centro e Lions',
        memberCount: 5,
        isActive: true,
      );
      expect(teamRes, isA<AppSuccess<OperationalTeam>>());

      final bulkRes = await repo.bulkTriageOccurrences(
        occurrenceIds: ['occ-1', 'occ-3'],
        newStatus: OccurrenceStatus.forwarded,
        priority: OccurrencePriority.high,
        departmentId: depts.first.id,
        reason: 'Lote encaminhado para força-tarefa.',
      );
      expect(bulkRes, isA<AppSuccess<int>>());
      expect((bulkRes as AppSuccess<int>).value, 2);
    });

    testWidgets(
        'Gráficos ZelaTrendAreaChart, ZelaDonutChart e ZelaHorizontalComparisonChart em Light/Dark e 2.0x',
        (tester) async {
      final snap = computeAnalyticsSnapshot(
        occurrences: ItaperunaSeed.occurrences(),
        workOrders: ItaperunaSeed.workOrders(),
        categories: ItaperunaSeed.categories,
        departments: ItaperunaSeed.departments,
        neighborhoods: ItaperunaSeed.neighborhoods,
      );
      final handle = tester.ensureSemantics();
      try {
        for (final scenario in <(ThemeData, double)>[
          (AppTheme.light, 1.0),
          (AppTheme.dark, 1.0),
          (AppTheme.light, 2.0),
        ]) {
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                size: const Size(390, 844),
                textScaler: TextScaler.linear(scenario.$2),
              ),
              child: MaterialApp(
                theme: scenario.$1,
                home: Scaffold(
                  body: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        ZelaTrendAreaChart(buckets: snap.trendBuckets),
                        const SizedBox(height: 12),
                        ZelaDonutChart(
                          slices: snap.categorySlices,
                          title: 'Categorias',
                          subtitle: 'Distribuição',
                        ),
                        const SizedBox(height: 12),
                        ZelaHorizontalComparisonChart(
                          title: 'Secretarias',
                          subtitle: 'SLA',
                          items: [
                            for (final d in snap.departmentSla)
                              ComparisonBarItem(
                                id: d.id,
                                label: d.acronym,
                                sublabel: d.name,
                                primaryValue: d.total.toDouble(),
                                maxValue: 10,
                                trailingLabel: '${d.total}',
                                color: AppColors.lightPrimary,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        }
      } finally {
        handle.dispose();
      }
    });

    testWidgets(
        'MediaAttachment vídeo suporta metadados, preview acessível e lightbox',
        (tester) async {
      final videoAtt = MediaAttachment(
        id: 'att-vid-1',
        label: 'vazamento_rua.mp4',
        mediaType: MediaAttachmentType.video,
        mimeType: 'video/mp4',
        sizeBytes: 3460301,
        createdAt: DateTime(2026, 12, 3),
      );
      expect(videoAtt.isVideo, isTrue);
      expect(videoAtt.isPhoto, isFalse);
      expect(videoAtt.formattedSize, '3,3 MB');

      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 180,
                  child: AppAttachmentPreview(
                    attachment: videoAtt,
                    expandable: true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Vídeo'), findsOneWidget);
        expect(find.text('3,3 MB'), findsOneWidget);
        expect(find.text('Reproduzir'), findsOneWidget);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

        await tester.tap(find.text('Reproduzir'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('vazamento_rua.mp4'), findsWidgets);
        expect(
          find.text('Vídeo anexado (3,3 MB) • Pronto para análise'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      } finally {
        handle.dispose();
      }
    });
  });
}
