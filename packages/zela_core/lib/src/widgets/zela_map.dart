import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/domain_models.dart';
import '../models/enums.dart';
import '../theme/app_brand_tokens.dart';
import 'app_pressable.dart';

/// Controle global para desabilitar carregamento de tiles externos em testes automatizados.
class ZelaMapRuntimeConfig {
  ZelaMapRuntimeConfig._();

  static bool enableNetworkTiles = true;
}

/// Mapa interativo geográfico de Itaperuna-RJ com fallback vetorial cartográfico limpo.
class ZelaMapCanvas extends StatefulWidget {
  const ZelaMapCanvas({
    super.key,
    required this.centerLat,
    required this.centerLng,
    this.zoom = 14.2,
    this.occurrences = const [],
    this.categories = const [],
    this.usePublicCoordinates = true,
    this.selectedPin,
    this.onTapLocation,
    this.onSelectOccurrence,
    this.onRecenter,
    this.height = 280,
    this.interactive = true,
    this.showPrivacyPill = true,
    this.showZoomControls = true,
  });

  final double centerLat;
  final double centerLng;
  final double zoom;
  final List<Occurrence> occurrences;
  final List<OccurrenceCategory> categories;
  final bool usePublicCoordinates;
  final LatLng? selectedPin;
  final ValueChanged<LatLng>? onTapLocation;
  final ValueChanged<Occurrence>? onSelectOccurrence;
  final VoidCallback? onRecenter;
  final double height;
  final bool interactive;
  final bool showPrivacyPill;
  final bool showZoomControls;

  @override
  State<ZelaMapCanvas> createState() => _ZelaMapCanvasState();
}

class _ZelaMapCanvasState extends State<ZelaMapCanvas> {
  final MapController _mapController = MapController();
  late double _currentZoom;
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();
    _currentZoom = widget.zoom;
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ZelaMapCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    final zoomChanged = (widget.zoom - oldWidget.zoom).abs() > 0.01;
    if (zoomChanged) {
      _currentZoom = widget.zoom;
    }
    if (!_mapReady) return;
    final nextCenter =
        widget.selectedPin ?? LatLng(widget.centerLat, widget.centerLng);
    final prevCenter =
        oldWidget.selectedPin ?? LatLng(oldWidget.centerLat, oldWidget.centerLng);
    if (zoomChanged ||
        nextCenter.latitude != prevCenter.latitude ||
        nextCenter.longitude != prevCenter.longitude) {
      _moveSafe(nextCenter, _currentZoom);
    }
  }

  void _moveSafe(LatLng target, double zoom) {
    if (!_mapReady) return;
    try {
      _mapController.move(target, zoom);
    } catch (_) {}
  }

  void _stepZoom(double delta) {
    final next = (_currentZoom + delta).clamp(11.0, 18.0);
    setState(() => _currentZoom = next);
    if (_mapReady) {
      try {
        _mapController.move(_mapController.camera.center, next);
      } catch (_) {}
    }
  }

  void _handleRecenter() {
    setState(() => _currentZoom = widget.zoom);
    _moveSafe(
      widget.selectedPin ?? LatLng(widget.centerLat, widget.centerLng),
      widget.zoom,
    );
    widget.onRecenter?.call();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    final primary = colorScheme.primary;
    final onPrimary = colorScheme.onPrimary;
    final isOfflineTest = !ZelaMapRuntimeConfig.enableNetworkTiles;

    return ClipRRect(
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: tokens.civicTint,
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          border: Border.all(color: tokens.borderSubtle),
        ),
        child: FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: Stack(
            children: [
              // Base cartográfica vetorial visível instantaneamente e em modo offline/teste
              Positioned.fill(
                child: ExcludeSemantics(
                  child: CustomPaint(
                    painter: _CartographicGridPainter(
                      isDark: Theme.of(context).brightness == Brightness.dark,
                      bgColor: Theme.of(context).brightness == Brightness.dark
                          ? tokens.civicTint
                          : const Color(0xFFF3F6FA),
                      roadColor: Theme.of(context).brightness == Brightness.dark
                          ? tokens.borderSubtle
                          : Colors.white,
                      secondaryRoadColor:
                          Theme.of(context).brightness == Brightness.dark
                              ? tokens.surfaceMuted
                              : const Color(0xFFE2E8F0),
                      riverColor: Theme.of(context).brightness == Brightness.dark
                          ? tokens.civicBorder
                          : const Color(0xFFBBDEFB),
                      labelColor: tokens.textSecondary,
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: FocusTraversalOrder(
                  order: const NumericFocusOrder(3),
                  child: Semantics(
                    container: true,
                    label: widget.interactive
                        ? 'Mapa interativo de ocorrências em Itaperuna'
                        : (widget.selectedPin != null
                            ? 'Mapa com localização da ocorrência em ${widget.selectedPin!.latitude.toStringAsFixed(4)}, ${widget.selectedPin!.longitude.toStringAsFixed(4)}'
                            : 'Mapa da localização da ocorrência'),
                    child: ExcludeSemantics(
                      excluding: !widget.interactive,
                      child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: widget.selectedPin ??
                        LatLng(widget.centerLat, widget.centerLng),
                    initialZoom: widget.zoom,
                    backgroundColor: Colors.transparent,
                    onMapReady: () {
                      _mapReady = true;
                    },
                    onPositionChanged: (camera, _) {
                      _currentZoom = camera.zoom;
                    },
                    interactionOptions: InteractionOptions(
                      flags: widget.interactive
                          ? InteractiveFlag.all & ~InteractiveFlag.rotate
                          : InteractiveFlag.none,
                    ),
                    onTap: widget.onTapLocation != null
                        ? (_, latLng) => widget.onTapLocation!(latLng)
                        : null,
                  ),
                  children: [
                    if (!isOfflineTest)
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'br.com.zelacidade.app',
                        errorTileCallback: (_, _, _) {},
                      ),
                    MarkerLayer(
                      markers: [
                        for (final occ in widget.occurrences)
                          _buildOccurrenceMarker(context, occ),
                        if (widget.selectedPin != null)
                          Marker(
                            point: widget.selectedPin!,
                            width: 48,
                            height: 48,
                            child: Semantics(
                              label: widget.interactive
                                  ? 'Local selecionado no mapa'
                                  : 'Mapa com localização da ocorrência em ${widget.selectedPin!.latitude.toStringAsFixed(4)}, ${widget.selectedPin!.longitude.toStringAsFixed(4)}',
                              child: ExcludeSemantics(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: primary,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: onPrimary,
                                          width: 2.5,
                                        ),
                                      ),
                                      child: Icon(
                                        LucideIcons.mapPin,
                                        size: 18,
                                        color: onPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
            if (widget.interactive && widget.showZoomControls)
              Positioned(
                top: 10,
                right: 10,
                child: FocusTraversalOrder(
                  order: const NumericFocusOrder(1),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _MapControlCircleButton(
                        icon: LucideIcons.plus,
                        tooltip: 'Aproximar mapa',
                        onTap: () => _stepZoom(0.8),
                      ),
                      const SizedBox(height: 6),
                      _MapControlCircleButton(
                        icon: LucideIcons.minus,
                        tooltip: 'Afastar mapa',
                        onTap: () => _stepZoom(-0.8),
                      ),
                    ],
                  ),
                ),
              ),
            if (widget.showPrivacyPill)
              Positioned(
                left: 12,
                right: widget.onRecenter != null ? 72 : 12,
                bottom: 12,
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surfaceElevated.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: tokens.borderSubtle),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          widget.usePublicCoordinates
                              ? LucideIcons.shieldCheck
                              : LucideIcons.mapPin,
                          size: 13,
                          color: primary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            widget.usePublicCoordinates
                                ? 'Localização aproximada (Privacidade ativa)'
                                : 'Coordenada operacional precisa',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style:
                                Theme.of(context).textTheme.labelSmall?.copyWith(
                                      color: tokens.textPrimary,
                                    ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (widget.onRecenter != null)
              Positioned(
                right: 12,
                bottom: 12,
                child: FocusTraversalOrder(
                  order: const NumericFocusOrder(2),
                  child: Semantics(
                    button: true,
                    label: 'Centralizar mapa em Itaperuna',
                    child: Tooltip(
                      message: 'Centralizar mapa',
                      excludeFromSemantics: true,
                      child: Material(
                        color: tokens.surfaceElevated,
                        shape: CircleBorder(
                          side: BorderSide(color: tokens.borderSubtle),
                        ),
                        elevation: 3,
                        shadowColor: Colors.black.withValues(alpha: 0.14),
                        child: InkWell(
                          onTap: _handleRecenter,
                          customBorder: const CircleBorder(),
                          focusColor: primary.withValues(alpha: 0.18),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Icon(
                              LucideIcons.navigation,
                              size: 20,
                              color: primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
    );
  }

  Marker _buildOccurrenceMarker(BuildContext context, Occurrence occ) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final onPrimary = theme.colorScheme.onPrimary;
    final lat =
        widget.usePublicCoordinates ? occ.publicLatitude : occ.exactLatitude;
    final lng =
        widget.usePublicCoordinates ? occ.publicLongitude : occ.exactLongitude;

    final (Color pinBg, Color glyphColor, _PinGlyph glyph) = switch (occ.status) {
      OccurrenceStatus.resolved =>
        (const Color(0xFF16A34A), Colors.white, _PinGlyph.check),
      OccurrenceStatus.forwarded ||
      OccurrenceStatus.scheduled ||
      OccurrenceStatus.inExecution ||
      OccurrenceStatus.awaitingInfo ||
      OccurrenceStatus.reopened =>
        (tokens.accentYellow, AppColors.onAccentYellow, _PinGlyph.progress),
      OccurrenceStatus.closedWithoutExecution ||
      OccurrenceStatus.suspended =>
        (const Color(0xFF475569), Colors.white, _PinGlyph.closed),
      _ => (primary, onPrimary, _PinGlyph.open),
    };

    final pinVisual = Center(
      child: CustomPaint(
        size: const Size(34, 42),
        painter: _TeardropMarkerPainter(
          fillColor: pinBg,
          glyphColor: glyphColor,
          glyph: glyph,
        ),
      ),
    );

    final markerLabel =
        'Ocorrência ${occ.protocol}: ${occ.title}, ${occ.status.label}';

    return Marker(
      point: LatLng(lat, lng),
      width: 48,
      height: 48,
      child: widget.onSelectOccurrence != null
          ? Tooltip(
              message: occ.title,
              excludeFromSemantics: true,
              child: AppPressable(
                borderRadius: 24,
                minSize: 48,
                semanticLabel: markerLabel,
                onTap: () => widget.onSelectOccurrence!(occ),
                child: pinVisual,
              ),
            )
          : Semantics(
              label: markerLabel,
              child: ExcludeSemantics(child: pinVisual),
            ),
    );
  }
}

class _MapControlCircleButton extends StatelessWidget {
  const _MapControlCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        excludeFromSemantics: true,
        child: Material(
          color: tokens.surfaceElevated.withValues(alpha: 0.96),
          shape: CircleBorder(
            side: BorderSide(color: tokens.borderSubtle),
          ),
          elevation: 2,
          shadowColor: Colors.black.withValues(alpha: 0.14),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            focusColor: primary.withValues(alpha: 0.18),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(icon, size: 18, color: tokens.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}

enum _PinGlyph { open, progress, check, closed }

class _TeardropMarkerPainter extends CustomPainter {
  const _TeardropMarkerPainter({
    required this.fillColor,
    required this.glyphColor,
    required this.glyph,
  });

  final Color fillColor;
  final Color glyphColor;
  final _PinGlyph glyph;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.36;
    final r = size.width * 0.40;

    // Sombra sutil sob a gota
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, size.height * 0.90), width: 14, height: 5),
      Paint()..color = Colors.black.withValues(alpha: 0.18),
    );

    final path = ui.Path()
      ..moveTo(cx, size.height * 0.88)
      ..cubicTo(
        cx - r * 0.65,
        size.height * 0.62,
        cx - r,
        cy + r * 0.32,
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
        cy + r * 0.32,
        cx + r * 0.65,
        size.height * 0.62,
        cx,
        size.height * 0.88,
      )
      ..close();

    canvas.drawPath(path, Paint()..color = fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    final glyphPaint = Paint()
      ..color = glyphColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (glyph) {
      case _PinGlyph.check:
        final check = ui.Path()
          ..moveTo(cx - 5, cy + 0.5)
          ..lineTo(cx - 1.2, cy + 4.2)
          ..lineTo(cx + 5.5, cy - 3.8);
        canvas.drawPath(check, glyphPaint);
      case _PinGlyph.progress:
        // Três pontos horizontais para indicar andamento sem depender apenas da cor
        for (final dx in const [-4.5, 0.0, 4.5]) {
          canvas.drawCircle(
            Offset(cx + dx, cy + 0.5),
            1.6,
            Paint()..color = glyphColor,
          );
        }
      case _PinGlyph.closed:
        // Traço horizontal para encerrado/suspenso
        canvas.drawLine(
          Offset(cx - 4.8, cy + 0.5),
          Offset(cx + 4.8, cy + 0.5),
          glyphPaint,
        );
      case _PinGlyph.open:
        canvas.drawLine(
          Offset(cx, cy - 5.2),
          Offset(cx, cy + 0.8),
          glyphPaint,
        );
        canvas.drawCircle(
          Offset(cx, cy + 4.8),
          1.35,
          Paint()..color = glyphColor,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _TeardropMarkerPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.glyphColor != glyphColor ||
      oldDelegate.glyph != glyph;
}

class _CartographicGridPainter extends CustomPainter {
  const _CartographicGridPainter({
    required this.isDark,
    required this.bgColor,
    required this.roadColor,
    required this.secondaryRoadColor,
    required this.riverColor,
    required this.labelColor,
  });

  final bool isDark;
  final Color bgColor;
  final Color roadColor;
  final Color secondaryRoadColor;
  final Color riverColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = bgColor);

    // Áreas verdes sutis (parques / morros ao redor)
    final parkPaint = Paint()
      ..color = isDark
          ? const Color(0xFF064E3B).withValues(alpha: 0.25)
          : const Color(0xFFDCFCE7).withValues(alpha: 0.72);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.84, size.height * 0.22),
        width: size.width * 0.28,
        height: size.height * 0.28,
      ),
      parkPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.14, size.height * 0.82),
        width: size.width * 0.26,
        height: size.height * 0.24,
      ),
      parkPaint,
    );

    // Malha urbana limpa (ruas locais)
    final localStreet = Paint()
      ..color = secondaryRoadColor.withValues(alpha: 0.7)
      ..strokeWidth = 1.6;
    const step = 38.0;
    for (double x = 18; x < size.width; x += step) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.width * 0.08, size.height),
        localStreet,
      );
    }
    for (double y = 20; y < size.height; y += step) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y - size.height * 0.06),
        localStreet,
      );
    }

    // Rio Muriaé cruzando a cidade com Azul Claro (#BBDEFB)
    final riverPath = ui.Path()
      ..moveTo(0, size.height * 0.64)
      ..cubicTo(
        size.width * 0.34,
        size.height * 0.48,
        size.width * 0.62,
        size.height * 0.62,
        size.width,
        size.height * 0.44,
      );
    canvas.drawPath(
      riverPath,
      Paint()
        ..color = riverColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round,
    );

    // Principais avenidas brancas de Itaperuna (Av. Cardoso Moreira & BR-356)
    final mainAve = Paint()
      ..color = roadColor
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.06, size.height * 0.30),
      Offset(size.width * 0.96, size.height * 0.74),
      mainAve,
    );
    canvas.drawLine(
      Offset(size.width * 0.32, 0),
      Offset(size.width * 0.66, size.height),
      mainAve,
    );

    // Rótulo central discreto "Itaperuna"
    final textPainter = TextPainter(
      text: TextSpan(
        text: 'Itaperuna',
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: labelColor.withValues(alpha: 0.82),
          letterSpacing: -0.2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      Offset(
        size.width * 0.5 - textPainter.width * 0.5,
        size.height * 0.42 - textPainter.height * 0.5,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _CartographicGridPainter oldDelegate) =>
      oldDelegate.isDark != isDark ||
      oldDelegate.bgColor != bgColor ||
      oldDelegate.roadColor != roadColor;
}
