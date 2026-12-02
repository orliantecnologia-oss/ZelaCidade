import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zela_core/zela_core.dart';

import 'package:zela_admin/features/auth/presentation/admin_login_screen.dart';
import 'package:zela_admin/features/catalog/presentation/catalog_and_config_screen.dart';
import 'package:zela_admin/features/dashboard/presentation/executive_dashboard_screen.dart';
import 'package:zela_admin/features/governance/presentation/governance_and_export_screen.dart';
import 'package:zela_admin/features/map/presentation/admin_operational_map_screen.dart';
import 'package:zela_admin/features/triage/presentation/admin_occurrence_detail_screen.dart';
import 'package:zela_admin/features/triage/presentation/occurrences_triage_screen.dart';
import 'package:zela_admin/features/work_orders/presentation/work_orders_control_screen.dart';

Widget _buildAdminHarness({
  required Widget screen,
  required ThemeData theme,
  Size size = const Size(1280, 820),
  double textScale = 1.0,
}) {
  return ProviderScope(
    child: MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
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
        home: Scaffold(body: screen),
      ),
    ),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    ZelaMapRuntimeConfig.enableNetworkTiles = false;
  });

  testWidgets('Visual & A11y Gate Desktop/Mobile: Painel Administrativo',
      (tester) async {
    final handle = tester.ensureSemantics();
    try {
      for (final entry in <(String, Widget)>[
        ('admin_login', const AdminLoginScreen()),
        ('admin_dashboard', const ExecutiveDashboardScreen()),
        ('admin_triage', const OccurrencesTriageScreen()),
        ('admin_occ_detail', const AdminOccurrenceDetailScreen(occurrenceId: 'occ-1')),
        ('admin_work_orders', const WorkOrdersControlScreen()),
        ('admin_map', const AdminOperationalMapScreen()),
        ('admin_catalog', const CatalogAndConfigScreen()),
        ('admin_governance', const GovernanceAndExportScreen()),
      ]) {
        await tester.binding.setSurfaceSize(const Size(1280, 820));
        await tester.pumpWidget(
          _buildAdminHarness(screen: entry.$2, theme: AppTheme.light),
        );
        if (entry.$1 == 'admin_occ_detail' || entry.$1 == 'admin_triage') {
          await tester.runAsync(() async {
            final ctx = tester.element(find.byType(MaterialApp));
            await precacheImage(
              const AssetImage(
                'assets/photos/pothole_centro.png',
                package: 'zela_core',
              ),
              ctx,
            );
            await Future<void>.delayed(const Duration(milliseconds: 80));
          });
        }
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: '${entry.$1} Desktop falhou');
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/${entry.$1}_desktop_light.png'),
        );

        await tester.pumpWidget(
          _buildAdminHarness(screen: entry.$2, theme: AppTheme.dark),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull, reason: '${entry.$1} Dark falhou');
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        await tester.binding.setSurfaceSize(const Size(390, 844));
        await tester.pumpWidget(
          _buildAdminHarness(
            screen: entry.$2,
            theme: AppTheme.light,
            size: const Size(390, 844),
            textScale: 1.3,
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull, reason: '${entry.$1} Mobile 1.3x falhou');
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }
    } finally {
      await tester.binding.setSurfaceSize(null);
      handle.dispose();
    }
  });
}
