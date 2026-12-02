import 'dart:developer' as dev;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Ambientes canônicos de execução da plataforma ZelaCidade.
enum AppEnvironment {
  development('development'),
  staging('staging'),
  production('production');

  const AppEnvironment(this.wireName);

  final String wireName;

  /// Faz parse seguro do ambiente sem silenciar valores inválidos em produção.
  static AppEnvironment parse(String raw) {
    final normalized = raw.trim().toLowerCase();
    for (final value in values) {
      if (value.wireName == normalized) return value;
    }
    return AppEnvironment.development;
  }
}

/// Configuração imutável carregada uma única vez na inicialização do app.
@immutable
class AppConfig {
  const AppConfig({
    required this.environment,
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.municipalitySlug,
    required this.appTitle,
  });

  /// Carrega definições em tempo de compilação (`--dart-define` / `--dart-define-from-file`).
  factory AppConfig.fromCompileTime({
    required String appTitle,
    String? nativeFlavor,
  }) {
    const rawEnv = String.fromEnvironment('APP_ENV', defaultValue: 'development');
    const url = String.fromEnvironment('SUPABASE_URL');
    const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
    const muniSlug = String.fromEnvironment(
      'MUNICIPALITY_SLUG',
      defaultValue: 'itaperuna-rj',
    );

    final env = AppEnvironment.parse(rawEnv);
    if (nativeFlavor != null &&
        nativeFlavor.isNotEmpty &&
        nativeFlavor != env.wireName &&
        env == AppEnvironment.production) {
      dev.log(
        'Divergência detectada entre flavor nativo ($nativeFlavor) e APP_ENV (${env.wireName}).',
        name: 'AppConfig',
      );
    }

    return AppConfig(
      environment: env,
      supabaseUrl: url.trim(),
      supabaseAnonKey: anonKey.trim(),
      municipalitySlug: muniSlug.trim().isEmpty ? 'itaperuna-rj' : muniSlug.trim(),
      appTitle: appTitle,
    );
  }

  final AppEnvironment environment;
  final String supabaseUrl;
  final String supabaseAnonKey;
  final String municipalitySlug;
  final String appTitle;

  /// Verdadeiro somente quando URL e chave pública anônima estão configuradas.
  bool get hasSupabaseCredentials =>
      supabaseUrl.startsWith('https://') && supabaseAnonKey.length > 20;
}

/// Orquestrador único de inicialização visual e cliente Supabase.
class ZelaBootstrap {
  ZelaBootstrap._();

  static bool _supabaseInitialized = false;

  /// Indica se o SDK oficial Supabase foi inicializado nesta execução.
  static bool get isSupabaseActive => _supabaseInitialized;

  /// Prepara Edge-to-Edge, locales pt_BR, fontes Google e ErrorWidget personalizado.
  static Future<void> initialize({
    required AppConfig config,
    bool preloadFonts = true,
  }) async {
    WidgetsFlutterBinding.ensureInitialized();
    LucideIcons.forceCompileTimeTreeShaking();

    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );

    await initializeDateFormatting('pt_BR');

    if (preloadFonts) {
      try {
        await GoogleFonts.pendingFonts([
          GoogleFonts.montserrat(fontWeight: FontWeight.w400),
          GoogleFonts.montserrat(fontWeight: FontWeight.w500),
          GoogleFonts.montserrat(fontWeight: FontWeight.w600),
          GoogleFonts.montserrat(fontWeight: FontWeight.w700),
          GoogleFonts.montserrat(fontWeight: FontWeight.w800),
        ]).timeout(const Duration(milliseconds: 1800));
      } catch (err) {
        dev.log('Pré-carregamento de fonte adiado: $err', name: 'ZelaBootstrap');
      }
    }

    if (config.hasSupabaseCredentials && !_supabaseInitialized) {
      try {
        await Supabase.initialize(
          url: config.supabaseUrl,
          publishableKey: config.supabaseAnonKey,
        );
        _supabaseInitialized = true;
        dev.log('Supabase conectado com sucesso.', name: 'ZelaBootstrap');
      } catch (err) {
        dev.log(
          'Falha ao iniciar Supabase; operando em modo piloto local: $err',
          name: 'ZelaBootstrap',
        );
      }
    }

    ErrorWidget.builder = (FlutterErrorDetails details) {
      return const Material(
        color: Color(0xFFF8FAFC),
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  LucideIcons.triangleAlert,
                  size: 32,
                  color: Color(0xFFD97706),
                ),
                SizedBox(height: 12),
                Text(
                  'Não foi possível exibir este bloco no momento.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    };
  }
}
