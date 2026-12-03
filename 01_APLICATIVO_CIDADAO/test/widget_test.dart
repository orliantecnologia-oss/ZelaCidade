import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zela_core/zela_core.dart';

import 'package:zela_cidadao/core/location/zela_location_service.dart';
import 'package:zela_cidadao/core/router/citizen_router.dart';
import 'package:zela_cidadao/features/auth/presentation/auth_screen.dart';
import 'package:zela_cidadao/features/home/presentation/home_screen.dart';
import 'package:zela_cidadao/features/notifications/presentation/announcements_screen.dart';
import 'package:zela_cidadao/features/notifications/presentation/notifications_screen.dart';
import 'package:zela_cidadao/features/occurrences/presentation/my_requests_screen.dart';
import 'package:zela_cidadao/features/occurrences/presentation/occurrence_detail_screen.dart';
import 'package:zela_cidadao/features/onboarding/presentation/welcome_screen.dart';
import 'package:zela_cidadao/features/profile/presentation/help_and_legal_screen.dart';
import 'package:zela_cidadao/features/profile/presentation/profile_screen.dart';
import 'package:zela_cidadao/features/public_map/presentation/public_map_screen.dart';
import 'package:zela_cidadao/features/report/presentation/report_occurrence_screen.dart';

Widget _buildCitizenHarness({
  required Widget screen,
  required ThemeData theme,
  double textScale = 1.0,
}) {
  return ProviderScope(
    child: MediaQuery(
      data: MediaQueryData(
        size: const Size(390, 844),
        textScaler: TextScaler.linear(textScale),
        padding: const EdgeInsets.only(top: 47, bottom: 34),
        viewPadding: const EdgeInsets.only(top: 47, bottom: 34),
      ),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: screen,
      ),
    ),
  );
}

Future<void> _verifyScreen({
  required WidgetTester tester,
  required String name,
  required Widget Function() builder,
  bool captureGoldens = true,
}) async {
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final handle = tester.ensureSemantics();
  try {
    // 1. Light Mode + Acessibilidade WCAG/Android
    await tester.pumpWidget(
      _buildCitizenHarness(screen: builder(), theme: AppTheme.light),
    );
    await tester.runAsync(() async {
      final ctx = tester.element(find.byType(MaterialApp));
      await CristoItaperunaHero.precacheHero(ctx);
      await Future<void>.delayed(const Duration(milliseconds: 120));
    });
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.takeException(), isNull, reason: '$name Light falhou');

    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    if (captureGoldens) {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/${name}_light.png'),
      );
    }

    // 2. Dark Mode + Contraste + Tap Targets
    await tester.pumpWidget(
      _buildCitizenHarness(screen: builder(), theme: AppTheme.dark),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull, reason: '$name Dark falhou');
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    if (captureGoldens) {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/${name}_dark.png'),
      );
    }

    // 3. Font Scale 1.3x + 2.0x (sem overflow)
    await tester.pumpWidget(
      _buildCitizenHarness(
        screen: builder(),
        theme: AppTheme.light,
        textScale: 1.3,
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull, reason: '$name 1.3x falhou');

    if (captureGoldens) {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/${name}_scale130.png'),
      );
    }

    await tester.pumpWidget(
      _buildCitizenHarness(
        screen: builder(),
        theme: AppTheme.light,
        textScale: 2.0,
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull, reason: '$name 2.0x falhou');
  } finally {
    handle.dispose();
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    ZelaMapRuntimeConfig.enableNetworkTiles = false;
  });

  testWidgets('Visual & A11y Gate: Boas-vindas', (tester) async {
    await _verifyScreen(
      tester: tester,
      name: 'citizen_welcome',
      builder: () => const WelcomeScreen(),
    );
  });

  testWidgets('Visual & A11y Gate: Login e Cadastro', (tester) async {
    await _verifyScreen(
      tester: tester,
      name: 'citizen_auth',
      builder: () => const AuthScreen(),
    );
  });

  testWidgets('Visual & A11y Gate: Início do Cidadão', (tester) async {
    await _verifyScreen(
      tester: tester,
      name: 'citizen_home',
      builder: () => const HomeScreen(),
    );
  });

  testWidgets('Visual & A11y Gate: Assistente de Registro', (tester) async {
    await _verifyScreen(
      tester: tester,
      name: 'citizen_report',
      builder: () => const ReportOccurrenceScreen(),
    );
  });

  testWidgets('Visual & A11y Gate: Mapa Público', (tester) async {
    await _verifyScreen(
      tester: tester,
      name: 'citizen_map',
      builder: () => const PublicMapScreen(),
    );
  });

  testWidgets('Visual & A11y Gate: Detalhe da Ocorrência', (tester) async {
    await _verifyScreen(
      tester: tester,
      name: 'citizen_detail',
      builder: () => const OccurrenceDetailScreen(occurrenceId: 'occ-1'),
    );
  });

  testWidgets('A11y Gate: Minhas Solicitações', (tester) async {
    await _verifyScreen(
      tester: tester,
      name: 'citizen_requests',
      captureGoldens: false,
      builder: () => const MyRequestsScreen(),
    );
  });

  testWidgets('A11y Gate: Notificações', (tester) async {
    await _verifyScreen(
      tester: tester,
      name: 'citizen_notifications',
      captureGoldens: false,
      builder: () => const NotificationsScreen(),
    );
  });

  testWidgets('A11y Gate: Comunicados', (tester) async {
    await _verifyScreen(
      tester: tester,
      name: 'citizen_announcements',
      captureGoldens: false,
      builder: () => const AnnouncementsScreen(),
    );
  });

  testWidgets('A11y Gate: Perfil', (tester) async {
    await _verifyScreen(
      tester: tester,
      name: 'citizen_profile',
      captureGoldens: false,
      builder: () => const ProfileScreen(),
    );
  });

  testWidgets('A11y Gate: Ajuda e Legal', (tester) async {
    await _verifyScreen(
      tester: tester,
      name: 'citizen_help_legal',
      captureGoldens: false,
      builder: () => const HelpAndLegalScreen(initialTab: 0),
    );
  });

  testWidgets('Layout Gate: CitizenShell barra inferior ancorada no rodapé',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = container.read(citizenRouterProvider);
    router.go('/home');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            padding: EdgeInsets.only(top: 47, bottom: 34),
          ),
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);

    // Garante que está em modo mobile (sem NavigationRail) e barra no rodapé
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Comunicar problema'), findsOneWidget);
    final ctaTop = tester.getTopLeft(find.text('Comunicar problema')).dy;
    final navTop = tester.getTopLeft(find.text('Início')).dy;
    expect(ctaTop, lessThan(500));
    expect(navTop, greaterThan(720));

    // Também valida com escala 2.0x sem estourar a barra para o meio da tela
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            textScaler: TextScaler.linear(2.0),
            padding: EdgeInsets.only(top: 47, bottom: 34),
          ),
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    final navTopScaled = tester.getTopLeft(find.text('Início')).dy;
    expect(navTopScaled, greaterThan(680));
  });

  testWidgets('Fluxo Cidadão: Visitante acompanha ocorrência na aba Seguindo',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final container = ProviderContainer();
    addTearDown(container.dispose);

    final publicOccs = ItaperunaSeed.occurrences()
        .where((o) => o.isPublic && !o.moderationHidden)
        .toList();
    final extraOcc = publicOccs.firstWhere((o) => o.id != 'occ-1');
    await container
        .read(zelaRepositoryProvider)
        .toggleFollowOccurrence(extraOcc.id);
    container.read(dataRevisionProvider.notifier).bump();

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            padding: EdgeInsets.only(top: 47, bottom: 34),
          ),
          child: MaterialApp(
            theme: AppTheme.light,
            locale: const Locale('pt', 'BR'),
            supportedLocales: const [Locale('pt', 'BR')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const MyRequestsScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Seguindo (2)'), findsOneWidget);
    expect(find.text(extraOcc.title), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Fluxo Cidadão: Seleção de bairro preferido na Home',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            padding: EdgeInsets.only(top: 47, bottom: 34),
          ),
          child: MaterialApp(
            theme: AppTheme.light,
            locale: const Locale('pt', 'BR'),
            supportedLocales: const [Locale('pt', 'BR')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const HomeScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Escolher meu bairro'), findsOneWidget);
    await tester.tap(find.text('Escolher meu bairro'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    final firstNeighborhood = ItaperunaSeed.neighborhoods.first;
    expect(find.text('Escolher Meu Bairro'), findsOneWidget);
    await tester.tap(find.text(firstNeighborhood.name));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Bairro: ${firstNeighborhood.name}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Localização: Usar minha localização preenche endereço, bairro e coordenadas exatas',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final secondNb = ItaperunaSeed.neighborhoods[1];
    final container = ProviderContainer(
      overrides: [
        zelaLocationServiceProvider.overrideWithValue(
          _FakeZelaLocationService(
            ZelaLocationSuccess(
              CapturedLocation(
                latitude: secondNb.lat,
                longitude: secondNb.lng,
                accuracyMeters: 6.2,
                timestamp: DateTime(2026, 12, 2, 22, 30),
                formattedAddress:
                    'Av. Cardoso Moreira, nº 412 — ${secondNb.name}',
                resolvedNeighborhoodId: secondNb.id,
                resolvedNeighborhoodName: secondNb.name,
                fromLiveGeocoding: true,
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            padding: EdgeInsets.only(top: 47, bottom: 34),
          ),
          child: MaterialApp(
            theme: AppTheme.light,
            locale: const Locale('pt', 'BR'),
            supportedLocales: const [Locale('pt', 'BR')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const ReportOccurrenceScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Passo 1 -> Passo 2 (Fotos e vídeo) -> Passo 3 (Localização)
    await tester.tap(find.text('Continuar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tester.tap(find.text('Continuar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Usar minha localização'), findsOneWidget);
    await tester.tap(find.text('Usar minha localização'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.text('Localização em tempo real confirmada (±6 m)'),
      findsOneWidget,
    );
    expect(
      find.text('Av. Cardoso Moreira, nº 412 — ${secondNb.name}'),
      findsOneWidget,
    );
    expect(find.text('${secondNb.name} (${secondNb.zone})'), findsOneWidget);
    expect(find.text('Atualizar minha localização'), findsOneWidget);

    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    // Passo 3 -> Passo 4 (Detalhes) -> Passo 5 (Confirmação)
    await tester.tap(find.text('Continuar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Quer acrescentar detalhes?'), findsOneWidget);

    await tester.tap(find.text('Continuar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Revise antes de enviar'), findsOneWidget);
    expect(find.text('Coordenadas'), findsOneWidget);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Localização: Permissão bloqueada exibe instrução clara',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final container = ProviderContainer(
      overrides: [
        zelaLocationServiceProvider.overrideWithValue(
          const _FakeZelaLocationService(
            ZelaLocationFailure(
              code: ZelaLocationErrorCode.permissionDeniedForever,
              message:
                  'O acesso à localização está bloqueado no navegador. Libere nas configurações do site.',
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            padding: EdgeInsets.only(top: 47, bottom: 34),
          ),
          child: MaterialApp(
            theme: AppTheme.light,
            locale: const Locale('pt', 'BR'),
            supportedLocales: const [Locale('pt', 'BR')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const ReportOccurrenceScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Continuar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tester.tap(find.text('Continuar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tester.tap(find.text('Usar minha localização'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Permissão de localização necessária'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Localização: Mapa Público centraliza e habilita ordenação Perto de mim',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final firstNb = ItaperunaSeed.neighborhoods.first;
    final container = ProviderContainer(
      overrides: [
        zelaLocationServiceProvider.overrideWithValue(
          _FakeZelaLocationService(
            ZelaLocationSuccess(
              CapturedLocation(
                latitude: firstNb.lat,
                longitude: firstNb.lng,
                accuracyMeters: 9.0,
                timestamp: DateTime(2026, 12, 2, 22, 30),
                formattedAddress: 'Centro, Itaperuna',
                resolvedNeighborhoodId: firstNb.id,
                resolvedNeighborhoodName: firstNb.name,
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            padding: EdgeInsets.only(top: 47, bottom: 34),
          ),
          child: MaterialApp(
            theme: AppTheme.light,
            locale: const Locale('pt', 'BR'),
            supportedLocales: const [Locale('pt', 'BR')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const PublicMapScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    final chipFinder = find.text('Usar minha localização');
    await tester.ensureVisible(chipFinder);
    await tester.tap(chipFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Perto de mim'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Localização: Geocodificação reversa resolve rua, bairro e fallback',
      () async {
    final prevTiles = ZelaMapRuntimeConfig.enableNetworkTiles;
    ZelaMapRuntimeConfig.enableNetworkTiles = true;
    addTearDown(() => ZelaMapRuntimeConfig.enableNetworkTiles = prevTiles);

    final targetNb = ItaperunaSeed.neighborhoods[1];
    final nominatimMock = MockClient((req) async {
      if (req.url.host == 'nominatim.openstreetmap.org') {
        return http.Response(
          jsonEncode({
            'address': {
              'road': 'Rua Major Porfírio Henriques',
              'house_number': '125',
              'suburb': targetNb.name,
              'city': 'Itaperuna',
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response('{}', 404);
    });

    final place = await resolveAddressAndNeighborhood(
      latitude: targetNb.lat,
      longitude: targetNb.lng,
      neighborhoods: ItaperunaSeed.neighborhoods,
      httpClient: nominatimMock,
    );
    expect(place.fromLiveGeocoding, isTrue);
    expect(
      place.formattedAddress,
      'Rua Major Porfírio Henriques, nº 125 — ${targetNb.name}',
    );
    expect(place.neighborhoodId, targetNb.id);

    final firstNb = ItaperunaSeed.neighborhoods.first;
    final bigDataFallbackMock = MockClient((req) async {
      if (req.url.host == 'nominatim.openstreetmap.org') {
        return http.Response('rate limit', 429);
      }
      return http.Response(
        jsonEncode({
          'locality': firstNb.name,
          'city': 'Itaperuna',
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final fallbackPlace = await resolveAddressAndNeighborhood(
      latitude: firstNb.lat,
      longitude: firstNb.lng,
      neighborhoods: ItaperunaSeed.neighborhoods,
      httpClient: bigDataFallbackMock,
    );
    expect(fallbackPlace.fromLiveGeocoding, isTrue);
    expect(fallbackPlace.neighborhoodId, firstNb.id);
    expect(fallbackPlace.formattedAddress, contains(firstNb.name));
  });

  testWidgets(
      'Mídia: Tour de 5 passos exibe detalhe e foto/vídeo sem rolagem em 390x844',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _buildCitizenHarness(
          screen: const ReportOccurrenceScreen(),
          theme: AppTheme.light,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Passo 1: Detalhe específico fica visível imediatamente sem rolar
      expect(find.text('Passo 1 de 5 · Categoria'), findsOneWidget);
      final detailFinder = find.text('Detalhe específico');
      final nextBtnFinder = find.text('Continuar');
      expect(detailFinder, findsOneWidget);
      expect(
        tester.getBottomLeft(detailFinder).dy,
        lessThan(tester.getTopLeft(nextBtnFinder).dy),
      );

      // Passo 2: Fotos e vídeo lado a lado sem necessidade de rolagem
      await tester.tap(nextBtnFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Passo 2 de 5 · Fotos e vídeo'), findsOneWidget);
      final photoFinder = find.text('Adicionar foto');
      final videoFinder = find.text('Adicionar vídeo');

      expect(photoFinder, findsOneWidget);
      expect(videoFinder, findsOneWidget);
      expect(
        (tester.getTopLeft(photoFinder).dy - tester.getTopLeft(videoFinder).dy)
            .abs(),
        lessThan(4.0),
      );
      expect(
        tester.getBottomLeft(videoFinder).dy,
        lessThan(tester.getTopLeft(find.text('Continuar')).dy),
      );

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      await tester.tap(videoFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Gravar vídeo agora'), findsOneWidget);
      expect(find.text('Escolher vídeo da galeria'), findsOneWidget);

      await tester.tapAt(const Offset(10, 10));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      await tester.tap(photoFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Tirar foto agora'), findsOneWidget);
      expect(find.text('Escolher da galeria'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      handle.dispose();
    }
  });
}

class _FakeZelaLocationService implements ZelaLocationService {
  const _FakeZelaLocationService(this.outcome);

  final ZelaLocationOutcome outcome;

  @override
  Future<ZelaLocationOutcome> captureCurrentLocation({
    required List<Neighborhood> neighborhoods,
  }) async =>
      outcome;

  @override
  Future<bool> openDeviceAppSettings() async => true;

  @override
  Future<bool> openDeviceLocationSettings() async => true;
}
