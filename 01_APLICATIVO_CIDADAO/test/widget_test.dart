import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zela_core/zela_core.dart';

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
}
