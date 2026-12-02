import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zela_core/zela_core.dart';

import 'core/router/field_router.dart';

Future<void> main() async {
  final config = AppConfig.fromCompileTime(
    appTitle: 'ZelaCidade Equipes',
    nativeFlavor: appFlavor,
  );
  await ZelaBootstrap.initialize(config: config);

  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
      ],
      child: const ZelaEquipesApp(),
    ),
  );
}

/// Ambiente Operacional para Equipes em Campo (APK Android + PWA Web).
class ZelaEquipesApp extends ConsumerWidget {
  const ZelaEquipesApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(fieldRouterProvider);

    return MaterialApp.router(
      title: 'ZelaCidade Equipes',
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
          title: 'ZelaCidade Equipes • Operação em Campo',
          color: Theme.of(context).colorScheme.primary,
          child: scaled,
        );
      },
    );
  }
}
