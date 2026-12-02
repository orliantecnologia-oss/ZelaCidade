import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_brand_tokens.dart';

/// Marca oficial ZelaCidade: pino com skyline urbano, ondas Azul Itaperuna + Amarelo Cidade
/// e tipografia `Montserrat` + assinatura `ITAPERUNA • RJ`.
class ZelaLogoMark extends StatelessWidget {
  const ZelaLogoMark({
    super.key,
    this.compact = false,
    this.inverted = false,
    this.centered = false,
  });

  final bool compact;
  final bool inverted;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primaryColor =
        inverted ? Colors.white : Theme.of(context).colorScheme.primary;
    final accentYellow = tokens.accentYellow;
    final subtitleColor =
        inverted ? Colors.white.withValues(alpha: 0.88) : tokens.textSecondary;

    final iconSize = compact ? 38.0 : 54.0;
    final titleSize = compact ? 22.0 : 28.0;

    final iconWidget = ExcludeSemantics(
      child: CustomPaint(
        size: Size(iconSize, iconSize),
        painter: _ZelaLogoPainter(
          primary: primaryColor,
          yellow: accentYellow,
        ),
      ),
    );

    final textBlock = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Text(
          'ZelaCidade',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontSize: titleSize,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
                height: 1.05,
                color: primaryColor,
              ),
        ),
        SizedBox(height: compact ? 2 : 3),
        Text(
          'ITAPERUNA • RJ',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: compact ? 9.5 : 11,
                fontWeight: FontWeight.w700,
                letterSpacing: compact ? 2.0 : 2.8,
                color: subtitleColor,
              ),
        ),
      ],
    );

    if (centered) {
      return Semantics(
        label: 'ZelaCidade Itaperuna RJ',
        child: ExcludeSemantics(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              iconWidget,
              const SizedBox(height: 6),
              textBlock,
            ],
          ),
        ),
      );
    }

    return Semantics(
      label: 'ZelaCidade Itaperuna RJ',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            iconWidget,
            const SizedBox(width: 10),
            Flexible(child: textBlock),
          ],
        ),
      ),
    );
  }
}

class _ZelaLogoPainter extends CustomPainter {
  const _ZelaLogoPainter({required this.primary, required this.yellow});

  final Color primary;
  final Color yellow;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final cy = h * 0.38;
    final r = w * 0.30;

    // Pino de localização envolvente
    final pinPath = Path()
      ..moveTo(cx, h * 0.72)
      ..cubicTo(
        cx - r * 0.65,
        h * 0.56,
        cx - r,
        cy + r * 0.25,
        cx - r,
        cy,
      )
      ..arcToPoint(
        Offset(cx + r, cy),
        radius: Radius.circular(r),
        clockwise: true,
      )
      ..cubicTo(
        cx + r,
        cy + r * 0.25,
        cx + r * 0.65,
        h * 0.56,
        cx,
        h * 0.72,
      )
      ..close();

    final pinOutline = Paint()
      ..color = primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.065
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(pinPath, pinOutline);

    // Skyline urbano dentro do pino
    final buildingPaint = Paint()..color = primary;
    final baseBottom = cy + r * 0.62;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(cx - r * 0.62, cy - r * 0.05, cx - r * 0.32, baseBottom),
        const Radius.circular(1.2),
      ),
      buildingPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(cx - r * 0.26, cy - r * 0.34, cx - r * 0.02, baseBottom),
        const Radius.circular(1.2),
      ),
      buildingPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(cx + r * 0.04, cy - r * 0.54, cx + r * 0.30, baseBottom),
        const Radius.circular(1.2),
      ),
      buildingPaint,
    );
    // Antena / pináculo central
    canvas.drawRect(
      Rect.fromLTRB(cx + r * 0.14, cy - r * 0.72, cx + r * 0.20, cy - r * 0.52),
      buildingPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(cx + r * 0.36, cy - r * 0.16, cx + r * 0.64, baseBottom),
        const Radius.circular(1.2),
      ),
      buildingPaint,
    );

    // Duas ondas dinâmicas na base (Azul Itaperuna + Amarelo Cidade)
    final upperWave = Path()
      ..moveTo(w * 0.08, h * 0.80)
      ..quadraticBezierTo(w * 0.52, h * 0.64, w * 0.92, h * 0.78);
    canvas.drawPath(
      upperWave,
      Paint()
        ..color = primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.062
        ..strokeCap = StrokeCap.round,
    );

    final lowerWave = Path()
      ..moveTo(w * 0.12, h * 0.90)
      ..quadraticBezierTo(w * 0.54, h * 0.74, w * 0.90, h * 0.88);
    canvas.drawPath(
      lowerWave,
      Paint()
        ..color = yellow
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.058
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _ZelaLogoPainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.yellow != yellow;
}

/// Pincelada amarela curva sob palavra de destaque (ex: "toque.").
class YellowBrushUnderline extends StatelessWidget {
  const YellowBrushUnderline({
    super.key,
    required this.word,
    required this.style,
    this.drawProgress = 1.0,
  });

  final String word;
  final TextStyle? style;
  final double drawProgress;

  @override
  Widget build(BuildContext context) {
    final yellow = context.tokens.accentYellow;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(word, style: style),
        const SizedBox(height: 1),
        CustomPaint(
          size: const Size(86, 8),
          painter: _YellowBrushPainter(
            color: yellow,
            progress: drawProgress,
          ),
        ),
      ],
    );
  }
}

class _YellowBrushPainter extends CustomPainter {
  const _YellowBrushPainter({
    required this.color,
    this.progress = 1.0,
  });

  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0) return;

    final fullPath = Path()
      ..moveTo(2, size.height * 0.75)
      ..quadraticBezierTo(
        size.width * 0.5,
        0,
        size.width - 2,
        size.height * 0.68,
      );

    final drawnPath = p >= 1.0
        ? fullPath
        : (() {
            final extracted = Path();
            for (final metric in fullPath.computeMetrics()) {
              extracted.addPath(
                metric.extractPath(0, metric.length * p),
                Offset.zero,
              );
            }
            return extracted;
          })();

    canvas.drawPath(
      drawnPath,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _YellowBrushPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.progress != progress;
}

/// Cena panorâmica oficial com a fotografia aérea real do Cristo Redentor de Itaperuna
/// combinada a atmosfera ambiente sutil:
/// - Nuvens translúcidas deslizando suavemente na linha do céu
/// - Respiração solar discreta no horizonte
/// - Partículas solares quase imperceptíveis
/// - Fotografia real do Cristo Redentor e da cidade 100% nítida e estável
class CristoItaperunaHero extends StatefulWidget {
  const CristoItaperunaHero({
    super.key,
    required this.child,
    this.minHeight = 252,
    this.borderRadius = 26,
    this.imageAlignment = const Alignment(0.0, -0.22),
    this.showBottomScrim = true,
  });

  /// Pré-carrega a fotografia oficial em memória evitando qualquer flash branco inicial.
  static Future<void> precacheHero(BuildContext context) async {
    try {
      await precacheImage(
        const AssetImage(
          'assets/photos/cristo_itaperuna_real.jpg',
          package: 'zela_core',
        ),
        context,
      );
    } catch (_) {}
  }

  final Widget child;
  final double minHeight;
  final double borderRadius;
  final AlignmentGeometry imageAlignment;
  final bool showBottomScrim;

  @override
  State<CristoItaperunaHero> createState() => _CristoItaperunaHeroState();
}

class _CristoItaperunaHeroState extends State<CristoItaperunaHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientController;
  bool _entered = false;

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 26),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _entered = true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _ambientController.stop();
      _ambientController.value = 0.15;
    } else if (!_ambientController.isAnimating) {
      _ambientController.repeat();
    }
  }

  @override
  void dispose() {
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: widget.minHeight),
        child: Stack(
          alignment: Alignment.bottomLeft,
          children: [
            // 1. Fotografia aérea real do Cristo Redentor e do vale de Itaperuna
            Positioned.fill(
              child: ExcludeSemantics(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF9AC9F5),
                        Color(0xFFCDE7FE),
                        Color(0xFF4F7A4A),
                      ],
                    ),
                  ),
                  child: Image.asset(
                    'assets/photos/cristo_itaperuna_real.jpg',
                    package: 'zela_core',
                    fit: BoxFit.cover,
                    alignment: widget.imageAlignment,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
            ),

            // 2. Atmosfera sutil animada sobre o céu (sem cobrir o monumento)
            Positioned.fill(
              child: RepaintBoundary(
                child: ExcludeSemantics(
                  child: CustomPaint(
                    painter: _CristoScenePainter(
                      animation: _ambientController,
                    ),
                  ),
                ),
              ),
            ),

            // 3. Gradiente inferior elegante preservando os 52% superiores nítidos
            if (widget.showBottomScrim)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.0, 0.45, 0.66, 0.86, 1.0],
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.06),
                          Colors.black.withValues(alpha: 0.56),
                          Colors.black.withValues(alpha: 0.78),
                          const Color(0xFF061224).withValues(alpha: 0.90),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            // 4. Conteúdo com entrada suave fade + slide
            AnimatedOpacity(
              opacity: reduceMotion || _entered ? 1.0 : 0.0,
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 360),
              curve: Curves.easeOutCubic,
              child: AnimatedSlide(
                offset: reduceMotion || _entered
                    ? Offset.zero
                    : const Offset(0, 0.04),
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 380),
                curve: Curves.easeOutCubic,
                child: widget.child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CristoScenePainter extends CustomPainter {
  const _CristoScenePainter({required this.animation})
      : super(repaint: animation);

  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    const twoPi = math.pi * 2;

    // 1. Luz solar discreta no horizonte superior direito
    final glowPulse = 0.5 + 0.5 * math.sin(t * twoPi);
    final sunCenter = Offset(size.width * 0.82, size.height * 0.14);
    final sunPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.09 + 0.06 * glowPulse),
          const Color(0xFFFFF8E1).withValues(alpha: 0.04 + 0.03 * glowPulse),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(center: sunCenter, radius: size.width * 0.36),
      );
    canvas.drawCircle(sunCenter, size.width * 0.36, sunPaint);

    // 2. Nuvens translúcidas altas no céu movimentando lentamente
    _drawCloud(
      canvas,
      size,
      xFrac: (0.14 + t * 0.36) % 1.25 - 0.12,
      yFrac: 0.12,
      scale: 0.92,
      alpha: 0.18,
    );
    _drawCloud(
      canvas,
      size,
      xFrac: (0.68 + t * 0.24) % 1.25 - 0.12,
      yFrac: 0.09,
      scale: 1.08,
      alpha: 0.14,
    );

    // 3. Partículas solares sutis quase imperceptíveis
    final particlePaint = Paint()..color = Colors.white.withValues(alpha: 0.12);
    for (var i = 0; i < 6; i++) {
      final phase = i / 6.0;
      final px =
          size.width * (0.14 + phase * 0.72 + math.sin(t * twoPi + i) * 0.015);
      final py = size.height *
          ((0.12 + phase * 0.32 - ((t + phase) % 1.0) * 0.06).clamp(0.06, 0.48));
      canvas.drawCircle(Offset(px, py), 1.3 + (i % 2) * 0.5, particlePaint);
    }
  }

  void _drawCloud(
    Canvas canvas,
    Size size, {
    required double xFrac,
    required double yFrac,
    required double scale,
    required double alpha,
  }) {
    final cx = size.width * xFrac;
    final cy = size.height * yFrac;
    final w = 64.0 * scale;
    final h = 15.0 * scale;
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: alpha)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy), width: w, height: h),
      paint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - w * 0.20, cy - h * 0.20),
        width: w * 0.54,
        height: h * 0.86,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CristoScenePainter oldDelegate) => false;
}

/// Ilustração vetorial compacta do Cristo Redentor de Itaperuna sobre arco cívico
/// usada exclusivamente em Empty States, Comunicados Institucionais e Telas de Conclusão.
class CristoEmblemIllustration extends StatelessWidget {
  const CristoEmblemIllustration({
    super.key,
    this.size = 136,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;

    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _CristoEmblemPainter(
            primary: primary,
            softBlue: tokens.primarySoft,
            yellow: tokens.accentYellow,
            border: tokens.civicBorder,
          ),
        ),
      ),
    );
  }
}

class _CristoEmblemPainter extends CustomPainter {
  const _CristoEmblemPainter({
    required this.primary,
    required this.softBlue,
    required this.yellow,
    required this.border,
  });

  final Color primary;
  final Color softBlue;
  final Color yellow;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);

    // Fundo circular limpo azul claro + borda fina
    canvas.drawCircle(center, w * 0.47, Paint()..color = softBlue);
    canvas.drawCircle(
      center,
      w * 0.47,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: w * 0.46)),
    );

    // Colinas verdes suaves ao fundo
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.72)
        ..quadraticBezierTo(w * 0.28, h * 0.56, w * 0.56, h * 0.68)
        ..quadraticBezierTo(w * 0.80, h * 0.54, w, h * 0.66)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = const Color(0xFFBBF7D0),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.78)
        ..quadraticBezierTo(w * 0.5, h * 0.62, w, h * 0.76)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = const Color(0xFF15803D).withValues(alpha: 0.22),
    );

    // Pedestal azul e capela do Cristo centralizado
    final cx = w * 0.5;
    final pedestalPaint = Paint()..color = Colors.white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(cx - w * 0.14, h * 0.62, cx + w * 0.14, h * 0.78),
        const Radius.circular(3),
      ),
      pedestalPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(cx - w * 0.12, h * 0.62)
        ..quadraticBezierTo(cx, h * 0.48, cx + w * 0.12, h * 0.62)
        ..close(),
      Paint()..color = primary,
    );

    // Estátua branca estilizada de Cristo
    final statuePaint = Paint()..color = Colors.white;
    final outlinePaint = Paint()
      ..color = primary.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    final statue = Path()
      ..moveTo(cx - w * 0.03, h * 0.52)
      ..lineTo(cx - w * 0.025, h * 0.34)
      ..lineTo(cx - w * 0.20, h * 0.35)
      ..lineTo(cx - w * 0.20, h * 0.31)
      ..lineTo(cx - w * 0.025, h * 0.30)
      ..lineTo(cx + w * 0.025, h * 0.30)
      ..lineTo(cx + w * 0.20, h * 0.31)
      ..lineTo(cx + w * 0.20, h * 0.35)
      ..lineTo(cx + w * 0.025, h * 0.34)
      ..lineTo(cx + w * 0.03, h * 0.52)
      ..close();
    canvas.drawPath(statue, statuePaint);
    canvas.drawPath(statue, outlinePaint);
    canvas.drawCircle(Offset(cx, h * 0.27), w * 0.032, statuePaint);
    canvas.drawCircle(Offset(cx, h * 0.27), w * 0.032, outlinePaint);

    // Ondas cívicas inferiores (Azul + Amarelo)
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.85)
        ..quadraticBezierTo(w * 0.45, h * 0.74, w, h * 0.84)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = primary,
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.91)
        ..quadraticBezierTo(w * 0.52, h * 0.82, w, h * 0.91)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      Paint()..color = yellow,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CristoEmblemPainter oldDelegate) =>
      oldDelegate.primary != primary ||
      oldDelegate.softBlue != softBlue ||
      oldDelegate.yellow != yellow;
}
