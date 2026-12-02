import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zela_core/zela_core.dart';

import 'core/router/citizen_router.dart';

Future<void> main() async {
  final config = AppConfig.fromCompileTime(
    appTitle: 'ZelaCidade',
    nativeFlavor: appFlavor,
  );
  await ZelaBootstrap.initialize(config: config);

  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
      ],
      child: const ZelaCidadaoApp(),
    ),
  );
}

/// Aplicativo do Cidadão — ZelaCidade.
class ZelaCidadaoApp extends ConsumerWidget {
  const ZelaCidadaoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(citizenRouterProvider);

    return MaterialApp.router(
      title: 'ZelaCidade',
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
          title: 'ZelaCidade • Participação Cidadã',
          color: Theme.of(context).colorScheme.primary,
          child: scaled,
        );
      },
    );
  }
}
