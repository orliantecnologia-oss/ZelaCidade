import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zela_core/zela_core.dart';

import 'package:zela_equipes/features/auth/presentation/field_login_screen.dart';
import 'package:zela_equipes/features/tasks/presentation/field_home_screen.dart';
import 'package:zela_equipes/features/tasks/presentation/field_map_and_sync_screen.dart';
import 'package:zela_equipes/features/tasks/presentation/work_order_detail_screen.dart';

Widget _buildFieldHarness({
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

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    ZelaMapRuntimeConfig.enableNetworkTiles = false;
  });

  testWidgets('Visual & A11y Gate: Login Equipes e Início Operacional',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final handle = tester.ensureSemantics();
    try {
      for (final entry in <(String, Widget)>[
        ('field_login', const FieldLoginScreen()),
        ('field_home', const FieldHomeScreen()),
        ('field_wo_detail', const WorkOrderDetailScreen(workOrderId: 'wo-1')),
      ]) {
        await tester.pumpWidget(
          _buildFieldHarness(screen: entry.$2, theme: AppTheme.light),
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/${entry.$1}_light.png'),
        );

        await tester.pumpWidget(
          _buildFieldHarness(screen: entry.$2, theme: AppTheme.dark),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

        await tester.pumpWidget(
          _buildFieldHarness(
            screen: entry.$2,
            theme: AppTheme.light,
            textScale: 2.0,
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));
        expect(tester.takeException(), isNull);
      }

      // Valida também FieldMapAndSyncScreen nos critérios WCAG e escala 2.0x
      await tester.pumpWidget(
        _buildFieldHarness(
          screen: const FieldMapAndSyncScreen(),
          theme: AppTheme.light,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      await tester.pumpWidget(
        _buildFieldHarness(
          screen: const FieldMapAndSyncScreen(),
          theme: AppTheme.dark,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.pumpWidget(
        _buildFieldHarness(
          screen: const FieldMapAndSyncScreen(),
          theme: AppTheme.light,
          textScale: 2.0,
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);
    } finally {
      handle.dispose();
    }
  });
}
