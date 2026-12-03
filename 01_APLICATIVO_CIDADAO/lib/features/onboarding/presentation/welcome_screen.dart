import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zela_core/zela_core.dart';

/// Capa oficial e Boas-vindas ZelaCidade — Estética editorial Light / Itaperuna:
/// Fotografia aérea real do Cristo Redentor e de Itaperuna limpa no topo,
/// sobreposta por um painel curvo moderno com tipografia Montserrat, pincelada
/// amarela e ações rápidas na zona do polegar.
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceCtrl;
  late final Animation<double> _headerAnim;
  late final Animation<double> _heroScaleAnim;
  late final Animation<double> _copyAnim;
  late final Animation<double> _brushAnim;
  late final Animation<double> _ctaAnim;

  bool _precached = false;
  bool _entranceStarted = false;

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 540),
    );
    _headerAnim = CurvedAnimation(
      parent: _entranceCtrl,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOutCubic),
    );
    _heroScaleAnim = CurvedAnimation(
      parent: _entranceCtrl,
      curve: const Interval(0.05, 0.68, curve: Curves.easeOutCubic),
    );
    _copyAnim = CurvedAnimation(
      parent: _entranceCtrl,
      curve: const Interval(0.16, 0.76, curve: Curves.easeOutCubic),
    );
    _brushAnim = CurvedAnimation(
      parent: _entranceCtrl,
      curve: const Interval(0.38, 0.96, curve: Curves.easeOutCubic),
    );
    _ctaAnim = CurvedAnimation(
      parent: _entranceCtrl,
      curve: const Interval(0.32, 1.0, curve: Curves.easeOutCubic),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      CristoItaperunaHero.precacheHero(context);
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _entranceCtrl.value = 1.0;
    } else if (!_entranceStarted) {
      _entranceStarted = true;
      _entranceCtrl.forward();
    }
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    super.dispose();
  }

  Future<void> _openCityAndGovernanceSheet(BuildContext context) async {
    final munisAsync = ref.read(municipalitiesProvider);
    final activeMuni = ref.read(activeMunicipalityProvider).asData?.value ??
        ItaperunaSeed.itaperuna;
    final munis = munisAsync.asData?.value ?? [activeMuni];

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.viewPaddingOf(ctx).bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Cidade ativa e transparência',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                ),
                const SizedBox(height: 12),
                for (final m in munis)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppPressable(
                      semanticLabel: 'Selecionar cidade ${m.displayCity}',
                      onTap: () async {
                        await HapticFeedback.lightImpact();
                        await ref
                            .read(zelaRepositoryProvider)
                            .setActiveMunicipality(m.id);
                        ref.read(dataRevisionProvider.notifier).bump();
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                      child: AppCard(
                        backgroundColor: m.id == activeMuni.id
                            ? ctx.tokens.civicTint
                            : ctx.tokens.surfaceElevated,
                        borderColor: m.id == activeMuni.id
                            ? ctx.tokens.civicBorder
                            : ctx.tokens.borderSubtle,
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.mapPin,
                              size: 18,
                              color: Theme.of(ctx).colorScheme.primary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                m.slug == 'itaperuna-rj'
                                    ? '${m.displayCity} (Piloto ativo)'
                                    : '${m.displayCity} (Expansão prevista)',
                                style: Theme.of(ctx).textTheme.titleSmall,
                              ),
                            ),
                            if (m.id == activeMuni.id)
                              Icon(
                                LucideIcons.circleCheck,
                                size: 18,
                                color: Theme.of(ctx).colorScheme.primary,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                InstitutionalBanner(
                  municipality: activeMuni,
                  showEmergencyNotice: true,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    final muni = ref.watch(activeMunicipalityProvider).asData?.value ??
        ItaperunaSeed.itaperuna;
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Title(
      title: 'Boas-vindas • ZelaCidade',
      color: primary,
      child: Scaffold(
        backgroundColor: tokens.surfaceElevated,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final heroHeight = (constraints.maxHeight * 0.36).clamp(220.0, 320.0);

            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Cabeçalho limpo da marca + Capa fotográfica aérea real 100% desobstruída
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AnimatedBuilder(
                          animation: _headerAnim,
                          builder: (context, child) {
                            final v = _headerAnim.value;
                            return Opacity(
                              opacity: 0.30 + 0.70 * v,
                              child: Transform.translate(
                                offset: Offset(0, -8 * (1 - v)),
                                child: child,
                              ),
                            );
                          },
                          child: Container(
                            color: tokens.surfaceElevated,
                            padding: EdgeInsets.fromLTRB(
                              20,
                              topInset + 10,
                              20,
                              12,
                            ),
                            child: const Center(
                              child: ZelaLogoMark(compact: true),
                            ),
                          ),
                        ),
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 24),
                              child: ClipRect(
                                child: AnimatedBuilder(
                                  animation: _heroScaleAnim,
                                  builder: (context, child) {
                                    final scale = 1.035 - 0.035 * _heroScaleAnim.value;
                                    return Transform.scale(
                                      scale: scale,
                                      child: child,
                                    );
                                  },
                                  child: CristoItaperunaHero(
                                    minHeight: heroHeight,
                                    borderRadius: 0,
                                    showBottomScrim: false,
                                    imageAlignment: const Alignment(0.0, -0.25),
                                    child: SizedBox(
                                      width: double.infinity,
                                      height: heroHeight,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: Container(
                                height: 28,
                                decoration: BoxDecoration(
                                  color: tokens.surfaceElevated,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(30),
                                  ),
                                  boxShadow: isDark
                                      ? null
                                      : [
                                          BoxShadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.10),
                                            blurRadius: 16,
                                            offset: const Offset(0, -4),
                                          ),
                                        ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    // 2. Tipografia limpa de alto contraste sobre o cartão curvo + CTAs na zona do polegar
                    Expanded(
                      flex: 0,
                      child: Stack(
                        children: [
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 92,
                            child: AnimatedBuilder(
                              animation: _ctaAnim,
                              builder: (context, child) => Transform.translate(
                                offset: Offset(0, 22 * (1 - _ctaAnim.value)),
                                child: child,
                              ),
                              child: ExcludeSemantics(
                                child: CustomPaint(
                                  painter: _WelcomeBottomWavesPainter(
                                    blue: primary,
                                    yellow: tokens.accentYellow,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              24,
                              2,
                              24,
                              bottomInset + 18,
                            ),
                            child: Center(
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 420),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    AnimatedBuilder(
                                      animation: _entranceCtrl,
                                      builder: (context, _) {
                                        final v = _copyAnim.value;
                                        return Opacity(
                                          opacity: 0.25 + 0.75 * v,
                                          child: Transform.translate(
                                            offset: Offset(0, 12 * (1 - v)),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                Semantics(
                                                  header: true,
                                                  label:
                                                      'Cuide da cidade com um toque.',
                                                  child: ExcludeSemantics(
                                                    child: Column(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .stretch,
                                                      children: [
                                                        Text(
                                                          'Cuide da cidade',
                                                          textAlign:
                                                              TextAlign.center,
                                                          style:
                                                              Theme.of(context)
                                                                  .textTheme
                                                                  .displaySmall
                                                                  ?.copyWith(
                                                                    fontSize:
                                                                        28,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w800,
                                                                    color: tokens
                                                                        .textPrimary,
                                                                    height:
                                                                        1.14,
                                                                  ),
                                                        ),
                                                        const SizedBox(
                                                            height: 2),
                                                        Wrap(
                                                          alignment:
                                                              WrapAlignment
                                                                  .center,
                                                          crossAxisAlignment:
                                                              WrapCrossAlignment
                                                                  .center,
                                                          children: [
                                                            Text(
                                                              'com um ',
                                                              style: Theme.of(
                                                                      context)
                                                                  .textTheme
                                                                  .displaySmall
                                                                  ?.copyWith(
                                                                    fontSize:
                                                                        28,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w800,
                                                                    color: tokens
                                                                        .textPrimary,
                                                                    height:
                                                                        1.14,
                                                                  ),
                                                            ),
                                                            YellowBrushUnderline(
                                                              word: 'toque.',
                                                              drawProgress:
                                                                  _brushAnim
                                                                      .value,
                                                              style: Theme.of(
                                                                      context)
                                                                  .textTheme
                                                                  .displaySmall
                                                                  ?.copyWith(
                                                                    fontSize:
                                                                        28,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w800,
                                                                    color:
                                                                        primary,
                                                                    height:
                                                                        1.14,
                                                                  ),
                                                            ),
                                                          ],
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 10),
                                                Text(
                                                  'Conecte-se a Itaperuna, envie fotos com localização exata e acompanhe cada etapa.',
                                                  textAlign: TextAlign.center,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .bodyMedium
                                                      ?.copyWith(
                                                        color: tokens
                                                            .textSecondary,
                                                        height: 1.45,
                                                      ),
                                                ),
                                                const SizedBox(height: 12),
                                                const Wrap(
                                                  alignment:
                                                      WrapAlignment.center,
                                                  spacing: 6,
                                                  runSpacing: 6,
                                                  children: [
                                                    _WelcomeFeatureChip(
                                                      icon: LucideIcons.camera,
                                                      label: 'Foto + GPS',
                                                    ),
                                                    _WelcomeFeatureChip(
                                                      icon:
                                                          LucideIcons.fileCheck,
                                                      label: 'Protocolo único',
                                                    ),
                                                    _WelcomeFeatureChip(
                                                      icon: LucideIcons.shield,
                                                      label: 'Sem CPF',
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 16),
                                    AnimatedBuilder(
                                      animation: _ctaAnim,
                                      builder: (context, child) {
                                        final v = _ctaAnim.value;
                                        return Opacity(
                                          opacity: 0.20 + 0.80 * v,
                                          child: Transform.translate(
                                            offset: Offset(0, 14 * (1 - v)),
                                            child: child,
                                          ),
                                        );
                                      },
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          DecoratedBox(
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                              boxShadow: isDark
                                                  ? null
                                                  : [
                                                      BoxShadow(
                                                        color: primary
                                                            .withValues(
                                                          alpha: 0.28,
                                                        ),
                                                        blurRadius: 16,
                                                        offset:
                                                            const Offset(0, 6),
                                                      ),
                                                    ],
                                            ),
                                            child: FilledButton(
                                              style: FilledButton.styleFrom(
                                                backgroundColor: primary,
                                                foregroundColor: onPrimary,
                                                minimumSize: const Size(
                                                  double.infinity,
                                                  54,
                                                ),
                                                shape: const StadiumBorder(),
                                                elevation: 0,
                                              ),
                                              onPressed: () {
                                                HapticFeedback.mediumImpact();
                                                context.go('/home');
                                              },
                                              child: const Row(
                                                mainAxisSize: MainAxisSize.min,
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      'Começar agora',
                                                      textAlign: TextAlign.center,
                                                    ),
                                                  ),
                                                  SizedBox(width: 8),
                                                  Icon(
                                                    LucideIcons.arrowRight,
                                                    size: 18,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          OutlinedButton(
                                            style: OutlinedButton.styleFrom(
                                              backgroundColor:
                                                  tokens.surfaceElevated,
                                              foregroundColor:
                                                  tokens.textPrimary,
                                              minimumSize: const Size(
                                                double.infinity,
                                                52,
                                              ),
                                              side: BorderSide(
                                                color: tokens.borderSubtle,
                                                width: 1.2,
                                              ),
                                              shape: const StadiumBorder(),
                                            ),
                                            onPressed: () {
                                              HapticFeedback.lightImpact();
                                              context.push(
                                                '/auth?mode=login&from=/home',
                                              );
                                            },
                                            child: const Text(
                                              'Entrar na minha conta',
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          Center(
                                            child: TextButton.icon(
                                              onPressed: () =>
                                                  _openCityAndGovernanceSheet(
                                                context,
                                              ),
                                              style: TextButton.styleFrom(
                                                backgroundColor:
                                                    tokens.civicTint,
                                                foregroundColor:
                                                    tokens.textPrimary,
                                                minimumSize:
                                                    const Size(168, 48),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 18,
                                                  vertical: 10,
                                                ),
                                                shape: const StadiumBorder(),
                                              ),
                                              icon: Icon(
                                                LucideIcons.mapPin,
                                                size: 16,
                                                color: primary,
                                              ),
                                              label: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      muni.displayCity,
                                                      textAlign: TextAlign.center,
                                                      style: TextStyle(
                                                        color:
                                                            tokens.textPrimary,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Icon(
                                                    LucideIcons.chevronDown,
                                                    size: 15,
                                                    color: tokens.textSecondary,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WelcomeBottomWavesPainter extends CustomPainter {
  const _WelcomeBottomWavesPainter({
    required this.blue,
    required this.yellow,
  });

  final Color blue;
  final Color yellow;

  @override
  void paint(Canvas canvas, Size size) {
    final leftWave = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, 14)
      ..quadraticBezierTo(
        size.width * 0.14,
        size.height * 0.56,
        size.width * 0.28,
        size.height,
      )
      ..close();
    canvas.drawPath(leftWave, Paint()..color = yellow);

    final rightWave = Path()
      ..moveTo(size.width, size.height)
      ..lineTo(size.width, 10)
      ..quadraticBezierTo(
        size.width * 0.84,
        size.height * 0.56,
        size.width * 0.66,
        size.height,
      )
      ..close();
    canvas.drawPath(rightWave, Paint()..color = blue);
  }

  @override
  bool shouldRepaint(covariant _WelcomeBottomWavesPainter oldDelegate) =>
      oldDelegate.blue != blue || oldDelegate.yellow != yellow;
}

class _WelcomeFeatureChip extends StatelessWidget {
  const _WelcomeFeatureChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: tokens.civicTint,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.civicBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(icon, size: 13, color: primary),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
