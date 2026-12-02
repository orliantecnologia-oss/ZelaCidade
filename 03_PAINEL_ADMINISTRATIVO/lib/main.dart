import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zela_core/zela_core.dart';

import 'core/router/admin_router.dart';

Future<void> main() async {
  final config = AppConfig.fromCompileTime(
    appTitle: 'ZelaCidade • Painel Administrativo',
  );
  await ZelaBootstrap.initialize(config: config);

  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
      ],
      child: const ZelaAdminApp(),
    ),
  );
}

class ZelaAdminApp extends ConsumerWidget {
  const ZelaAdminApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(adminRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'ZelaCidade • Painel Administrativo',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const AppScrollBehavior(),
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        final scaled = applySafeTextScaler(context, child);
        return Title(
          title: 'ZelaCidade • Painel Administrativo',
          color: Theme.of(context).colorScheme.primary,
          child: scaled,
        );
      },
    );
  }
}
