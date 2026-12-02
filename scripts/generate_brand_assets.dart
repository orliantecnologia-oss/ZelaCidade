import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Gera ícones PNG 1024x1024 anti-aliased (full, adaptive foreground e monochrome)
/// e splash marks no padrão visual oficial ZelaCidade (Pin com Skyline + Ondas Azul Itaperuna #0D47A1 & Amarelo Cidade #FFC107).
void main(List<String> args) {
  final root = args.isNotEmpty
      ? args.first
      : r'C:\Users\SnyX\Desktop\ZelaCidade';

  // 1. App do Cidadão: Azul Itaperuna (#0D47A1) + Amarelo Cidade (#FFC107)
  final citizenDir = '$root\\01_APLICATIVO_CIDADAO\\assets\\branding';
  Directory(citizenDir).createSync(recursive: true);
  _writeIconSet(
    dir: citizenDir,
    bgTop: const _Rgba(0x0D, 0x47, 0xA1, 255),
    bgBottom: const _Rgba(0x15, 0x65, 0xC0, 255),
    accent: const _Rgba(0xFF, 0xC1, 0x07, 255),
  );

  // 2. App Equipes: Slate Escuro (#0F172A) + Verde Operacional (#059669)
  final fieldDir = '$root\\02_AMBIENTE_OPERACIONAL_EQUIPES\\assets\\branding';
  Directory(fieldDir).createSync(recursive: true);
  _writeIconSet(
    dir: fieldDir,
    bgTop: const _Rgba(0x0F, 0x17, 0x2A, 255),
    bgBottom: const _Rgba(0x1E, 0x29, 0x3B, 255),
    accent: const _Rgba(0x05, 0x96, 0x69, 255),
  );

  stdout.writeln('Assets de marca ZelaCidade (v2 Pin+Skyline+Ondas) gerados em 1024x1024.');
}

void _writeIconSet({
  required String dir,
  required _Rgba bgTop,
  required _Rgba bgBottom,
  required _Rgba accent,
}) {
  const size = 1024;
  File('$dir\\app_icon.png').writeAsBytesSync(
    _encodePng(
      size,
      size,
      _renderBadge(
        size: size,
        transparentBg: false,
        monochrome: false,
        bgTop: bgTop,
        bgBottom: bgBottom,
        accent: accent,
        darkSurfaceMark: true,
      ),
    ),
  );

  File('$dir\\app_icon_foreground.png').writeAsBytesSync(
    _encodePng(
      size,
      size,
      _renderBadge(
        size: size,
        transparentBg: true,
        monochrome: false,
        bgTop: bgTop,
        bgBottom: bgBottom,
        accent: accent,
        darkSurfaceMark: true,
      ),
    ),
  );

  File('$dir\\app_icon_monochrome.png').writeAsBytesSync(
    _encodePng(
      size,
      size,
      _renderBadge(
        size: size,
        transparentBg: true,
        monochrome: true,
        bgTop: bgTop,
        bgBottom: bgBottom,
        accent: accent,
        darkSurfaceMark: true,
      ),
    ),
  );

  File('$dir\\splash_logo.png').writeAsBytesSync(
    _encodePng(
      512,
      512,
      _renderBadge(
        size: 512,
        transparentBg: true,
        monochrome: false,
        bgTop: bgTop,
        bgBottom: bgBottom,
        accent: accent,
        darkSurfaceMark: false,
      ),
    ),
  );
}

Uint8List _renderBadge({
  required int size,
  required bool transparentBg,
  required bool monochrome,
  required _Rgba bgTop,
  required _Rgba bgBottom,
  required _Rgba accent,
  required bool darkSurfaceMark,
}) {
  final px = Uint8List(size * size * 4);
  final cx = size * 0.50;
  final cy = size * 0.42;
  final rOuter = size * 0.19;
  final rInner = size * 0.145;
  final tipY = size * 0.64;

  final pinColor = monochrome
      ? const _Rgba(255, 255, 255, 255)
      : (darkSurfaceMark ? const _Rgba(255, 255, 255, 255) : bgTop);
  final waveUpper = monochrome
      ? const _Rgba(255, 255, 255, 255)
      : (darkSurfaceMark ? const _Rgba(255, 255, 255, 255) : bgTop);
  final waveLower = monochrome ? const _Rgba(255, 255, 255, 220) : accent;

  for (var y = 0; y < size; y++) {
    final ty = y / (size - 1);
    final bgR = _lerp(bgTop.r, bgBottom.r, ty);
    final bgG = _lerp(bgTop.g, bgBottom.g, ty);
    final bgB = _lerp(bgTop.b, bgBottom.b, ty);

    for (var x = 0; x < size; x++) {
      var r = transparentBg ? 0 : bgR;
      var g = transparentBg ? 0 : bgG;
      var b = transparentBg ? 0 : bgB;
      var a = transparentBg ? 0 : 255;

      final pxX = x.toDouble();
      final pxY = y.toDouble();
      final dx = pxX - cx;
      final dy = pxY - cy;
      final dist = math.sqrt(dx * dx + dy * dy);

      // Pino gota suave (tangente real a partir de cy + r * 0.35 até tipY = size * 0.61)
      final pinStartY = cy + rOuter * 0.32;
      final pinEndY = size * 0.615;
      final inTopRing = dist <= rOuter && dist >= rInner && pxY <= pinStartY;
      var inTail = false;
      var inTailVoid = false;
      if (pxY >= pinStartY && pxY <= pinEndY) {
        final p = (pxY - pinStartY) / (pinEndY - pinStartY);
        final halfAtJoin = math.sqrt(math.max(0.0, rOuter * rOuter - (pinStartY - cy) * (pinStartY - cy)));
        final halfOut = halfAtJoin * math.pow(1.0 - p, 0.88);
        final halfInAtJoin = math.sqrt(math.max(0.0, rInner * rInner - (pinStartY - cy) * (pinStartY - cy)));
        final halfIn = math.max(0.0, halfInAtJoin * (1.0 - p * 1.45));
        if (dx.abs() <= halfOut) {
          inTail = dx.abs() >= halfIn;
          inTailVoid = dx.abs() < halfIn;
        }
      }

      if (inTopRing || inTail) {
        r = pinColor.r;
        g = pinColor.g;
        b = pinColor.b;
        a = 255;
      } else if (dist < rInner || inTailVoid) {
        // Interior com Skyline de edifícios
        final nx = (pxX - cx) / rInner;
        final ny = (pxY - cy) / rInner;
        final inSkyline = _isSkyline(nx, ny);
        if (inSkyline) {
          r = pinColor.r;
          g = pinColor.g;
          b = pinColor.b;
          a = 255;
        }
      }

      // Ondas curvas inferiores (#0D47A1 + #FFC107) bem separadas abaixo da ponta
      final wn = (pxX - cx) / (size * 0.27);
      if (wn.abs() <= 1.0) {
        final wave1Y = size * 0.695 -
            size * 0.032 * math.sin((wn + 0.50) * math.pi * 0.85) +
            size * 0.012 * wn * wn;
        final wave2Y = size * 0.745 -
            size * 0.030 * math.sin((wn + 0.42) * math.pi * 0.85) +
            size * 0.014 * wn * wn;
        final taper = 1.0 - wn.abs() * 0.78;
        if ((pxY - wave1Y).abs() <= size * 0.020 * taper) {
          r = waveUpper.r;
          g = waveUpper.g;
          b = waveUpper.b;
          a = 255;
        } else if ((pxY - wave2Y).abs() <= size * 0.019 * taper) {
          r = waveLower.r;
          g = waveLower.g;
          b = waveLower.b;
          a = 255;
        }
      }

      final offset = (y * size + x) * 4;
      px[offset] = r;
      px[offset + 1] = g;
      px[offset + 2] = b;
      px[offset + 3] = a;
    }
  }
  return px;
}

bool _isSkyline(double nx, double ny) {
  if (ny > 0.78) return false;
  // Prédio esquerdo
  if (nx >= -0.68 && nx <= -0.34 && ny >= -0.05 && ny <= 0.78) return true;
  // Torre esquerda-centro
  if (nx >= -0.28 && nx <= -0.04 && ny >= -0.38 && ny <= 0.78) return true;
  // Torre central com antena/pináculo
  if (nx >= 0.02 && nx <= 0.28 && ny >= -0.58 && ny <= 0.78) return true;
  if (nx >= 0.12 && nx <= 0.18 && ny >= -0.78 && ny <= -0.58) return true;
  // Prédio direito
  if (nx >= 0.34 && nx <= 0.68 && ny >= -0.18 && ny <= 0.78) return true;
  return false;
}

int _lerp(int a, int b, double t) => (a + (b - a) * t).round().clamp(0, 255);

class _Rgba {
  const _Rgba(this.r, this.g, this.b, this.a);
  final int r;
  final int g;
  final int b;
  final int a;
}

Uint8List _encodePng(int width, int height, Uint8List rgba) {
  final raw = BytesBuilder();
  for (var y = 0; y < height; y++) {
    raw.addByte(0);
    raw.add(rgba.sublist(y * width * 4, (y + 1) * width * 4));
  }
  final compressed = zlib.encode(raw.toBytes());
  final out = BytesBuilder()..add(const [137, 80, 78, 71, 13, 10, 26, 10]);

  final ihdr = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 8)
    ..setUint8(9, 6)
    ..setUint8(10, 0)
    ..setUint8(11, 0)
    ..setUint8(12, 0);

  _writeChunk(out, 'IHDR', ihdr.buffer.asUint8List());
  _writeChunk(out, 'IDAT', Uint8List.fromList(compressed));
  _writeChunk(out, 'IEND', Uint8List(0));
  return out.toBytes();
}

void _writeChunk(BytesBuilder out, String type, Uint8List data) {
  final lenBytes = ByteData(4)..setUint32(0, data.length);
  out.add(lenBytes.buffer.asUint8List());
  final typeBytes = type.codeUnits;
  out.add(typeBytes);
  out.add(data);
  final crcInput = Uint8List(typeBytes.length + data.length)
    ..setAll(0, typeBytes)
    ..setAll(typeBytes.length, data);
  final crcBytes = ByteData(4)..setUint32(0, _crc32(crcInput));
  out.add(crcBytes.buffer.asUint8List());
}

int _crc32(Uint8List bytes) {
  var crc = 0xFFFFFFFF;
  for (final byte in bytes) {
    crc ^= byte;
    for (var i = 0; i < 8; i++) {
      final mask = -(crc & 1);
      crc = (crc >>> 1) ^ (0xEDB88320 & mask);
    }
  }
  return crc ^ 0xFFFFFFFF;
}
