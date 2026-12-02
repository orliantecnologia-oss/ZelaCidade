import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Gera fotografias procedurais realistas offline em PNG (640x360 / 960x540)
/// para o pacote `packages/zela_core/assets/photos/`, usando apenas dart:io.
void main(List<String> args) {
  final root = args.isNotEmpty
      ? args.first
      : r'C:\Users\SnyX\Desktop\ZelaCidade';
  final outDir = '$root\\packages\\zela_core\\assets\\photos';
  Directory(outDir).createSync(recursive: true);

  _savePng('$outDir\\cristo_itaperuna_hero.png', 960, 540, _renderCristoLandscape(960, 540));
  _savePng('$outDir\\pothole_centro.png', 640, 360, _renderPotholeStreet(640, 360));
  _savePng('$outDir\\streetlight_rui_barbosa.png', 640, 360, _renderStreetlight(640, 360));
  _savePng('$outDir\\drain_vinhosa.png', 640, 360, _renderDrainPuddle(640, 360));
  _savePng('$outDir\\traffic_light_br356.png', 640, 360, _renderTrafficSignal(640, 360));
  _savePng('$outDir\\tree_branch_surubi.png', 640, 360, _renderTreeBranch(640, 360));
  _savePng('$outDir\\plaza_bench_lions.png', 640, 360, _renderPlaza(640, 360));
  _savePng('$outDir\\bueiro_guarita.png', 640, 360, _renderManholeGuarita(640, 360));

  stdout.writeln('8 fotografias raster procedurais geradas em $outDir');
}

/// Paisagem panorâmica de Itaperuna ao redor do Morro do Cristo Redentor:
/// céu claro, serra distante azulada, cidade no vale e morro verde em primeiro plano.
Uint8List _renderCristoLandscape(int w, int h) {
  final px = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    final ny = y / (h - 1);
    for (var x = 0; x < w; x++) {
      final nx = x / (w - 1);
      final n1 = _fbm(nx * 6.0, ny * 6.0, 11);
      final n2 = _fbm(nx * 14.0, ny * 14.0, 29);

      // Céu diurno luminoso de Itaperuna + luz solar à esquerda-centro
      var r = _lerp(36, 178, math.pow(ny.clamp(0.0, 0.72) / 0.72, 0.85).toDouble());
      var g = _lerp(116, 224, math.pow(ny.clamp(0.0, 0.72) / 0.72, 0.85).toDouble());
      var b = _lerp(209, 250, math.pow(ny.clamp(0.0, 0.72) / 0.72, 0.85).toDouble());

      // Brilho solar quente na direção do Cristo (nx ~ 0.68, ny ~ 0.28)
      final sunDist = math.sqrt(math.pow((nx - 0.66) * 1.4, 2) + math.pow(ny - 0.22, 2));
      if (sunDist < 0.45) {
        final sunAmt = (1.0 - sunDist / 0.45) * 0.35;
        r = _mix(r, 255, sunAmt);
        g = _mix(g, 248, sunAmt);
        b = _mix(b, 220, sunAmt);
      }

      // Nuvens suaves atmosféricas no fundo
      final cloudNoise = _fbm(nx * 4.5 + 1.3, ny * 7.0 + 0.5, 7);
      if (ny < 0.52 && cloudNoise > 0.56) {
        final cAlpha = ((cloudNoise - 0.56) * 2.4 * (1.0 - ny / 0.52)).clamp(0.0, 0.82);
        r = _mix(r, 250, cAlpha);
        g = _mix(g, 252, cAlpha);
        b = _mix(b, 255, cAlpha);
      }

      // Serra distante (horizonte entre ny 0.42 e 0.55)
      final ridgeFar = 0.46 +
          0.035 * math.sin(nx * 5.2 + 0.4) +
          0.020 * math.cos(nx * 12.4) +
          (n1 - 0.5) * 0.035;
      if (ny >= ridgeFar) {
        final shade = 0.85 + 0.15 * n2;
        r = (86 * shade).round().clamp(0, 255);
        g = (128 * shade).round().clamp(0, 255);
        b = (164 * shade).round().clamp(0, 255);
      }

      // Cadeia média de morros verdes
      final ridgeMid = 0.51 +
          0.04 * math.sin(nx * 4.1 - 0.9) +
          0.025 * math.sin(nx * 9.3) +
          (n1 - 0.5) * 0.04;
      if (ny >= ridgeMid) {
        final tHill = ((ny - ridgeMid) / 0.25).clamp(0.0, 1.0);
        r = _mix(58, 84, tHill);
        g = _mix(112, 138, tHill);
        b = _mix(86, 82, tHill);
        r = _mix(r, (r * (0.82 + 0.36 * n2)).round(), 0.7);
        g = _mix(g, (g * (0.82 + 0.36 * n2)).round(), 0.7);
      }

      // Cidade de Itaperuna no vale (micro-aglomerado orgânico com bruma atmosférica)
      final valleyTop = 0.56 + 0.02 * math.sin(nx * 8.0);
      if (ny >= valleyTop && ny < 0.74) {
        final townMask = _fbm(nx * 14.0 + 3.1, ny * 18.0 + 1.2, 47);
        final rooftopNoise = _fbm(nx * 82.0, ny * 68.0, 91);
        final detailNoise = _fbm(nx * 145.0, ny * 110.0, 113);
        if (townMask > 0.44) {
          var tr = r;
          var tg = g;
          var tb = b;
          if (rooftopNoise > 0.62) {
            // Telhados cerâmicos cálidos misturados com fachadas claras
            tr = 196 + ((detailNoise - 0.5) * 40).round();
            tg = 136 + ((detailNoise - 0.5) * 32).round();
            tb = 112 + ((detailNoise - 0.5) * 26).round();
          } else if (rooftopNoise > 0.42) {
            tr = 216 + ((detailNoise - 0.5) * 28).round();
            tg = 218 + ((detailNoise - 0.5) * 26).round();
            tb = 224 + ((detailNoise - 0.5) * 24).round();
          } else {
            tr = 62 + ((detailNoise - 0.5) * 28).round();
            tg = 104 + ((detailNoise - 0.5) * 34).round();
            tb = 72 + ((detailNoise - 0.5) * 20).round();
          }
          // Névoa azulada da distância suavizando a cidade no vale
          final valleyBlend = ((townMask - 0.44) * 2.2).clamp(0.0, 0.78);
          r = _mix(r, _mix(tr, 178, 0.24), valleyBlend);
          g = _mix(g, _mix(tg, 198, 0.24), valleyBlend);
          b = _mix(b, _mix(tb, 224, 0.24), valleyBlend);
        }
      }

      // Morro verde próximo (lado direito-centro onde o Cristo se ergue + encosta esquerda)
      final hillCurve = 0.74 -
          0.16 * math.exp(-math.pow((nx - 0.67) / 0.28, 2)) +
          0.03 * math.sin(nx * 11.0) +
          (n1 - 0.5) * 0.045;
      if (ny >= hillCurve) {
        final leaf = _fbm(nx * 36.0, ny * 36.0, 53);
        final depth = ((ny - hillCurve) / 0.35).clamp(0.0, 1.0);
        r = _mix(32, 22, depth) + ((leaf - 0.5) * 34).round();
        g = _mix(116, 74, depth) + ((leaf - 0.5) * 48).round();
        b = _mix(44, 30, depth) + ((leaf - 0.5) * 20).round();
        r = r.clamp(8, 240);
        g = g.clamp(24, 240);
        b = b.clamp(10, 200);
      }

      // Escurecimento suave na base para legibilidade extrema dos botões/textos brancos
      if (ny > 0.68) {
        final darkVignette = ((ny - 0.68) / 0.32) * 0.32;
        r = _mix(r, 8, darkVignette);
        g = _mix(g, 18, darkVignette);
        b = _mix(b, 32, darkVignette);
      }

      _setPx(px, w, x, y, r, g, b, 255);
    }
  }
  return px;
}

/// Rua em perspectiva com buraco fundo no asfalto (Centro / Av. Cardoso Moreira).
Uint8List _renderPotholeStreet(int w, int h) {
  final px = Uint8List(w * h * 4);
  const vpX = 0.5;
  const horizon = 0.28;

  for (var y = 0; y < h; y++) {
    final ny = y / (h - 1);
    for (var x = 0; x < w; x++) {
      final nx = x / (w - 1);
      final n = _fbm(nx * 18.0, ny * 18.0, 17);
      final grain = _fbm(nx * 55.0, ny * 55.0, 83);

      var r = 135;
      var g = 185;
      var b = 235;

      if (ny < horizon) {
        // Céu claro + árvores/prédios ao fundo
        r = _lerp(130, 215, ny / horizon);
        g = _lerp(186, 232, ny / horizon);
        b = _lerp(242, 250, ny / horizon);
        // Copa de árvores laterais no horizonte
        final treeEdge = horizon - 0.08 * math.sin(nx * 12.0).abs() - 0.05 * n;
        if (ny > treeEdge && (nx < 0.32 || nx > 0.68)) {
          r = 44 + (grain * 30).round();
          g = 112 + (grain * 45).round();
          b = 52 + (grain * 20).round();
        } else if (ny > horizon - 0.14 && nx >= 0.25 && nx <= 0.75) {
          // Prédios sutis no fundo da avenida
          final bHash = _hash((nx * 18).floor(), 1, 5);
          if (ny > horizon - 0.05 - bHash * 0.09) {
            r = 212;
            g = 216;
            b = 224;
          }
        }
      } else {
        // Perspectiva da pista e calçadas
        final t = ((ny - horizon) / (1.0 - horizon)).clamp(0.01, 1.0);
        final halfRoad = 0.08 + 0.44 * t;
        final dx = (nx - vpX).abs();

        if (dx > halfRoad + 0.03) {
          // Calçada clara ao sol
          r = 198 + ((grain - 0.5) * 24).round();
          g = 195 + ((grain - 0.5) * 22).round();
          b = 188 + ((grain - 0.5) * 20).round();
        } else if (dx > halfRoad) {
          // Meio-fio sombreado
          r = 152;
          g = 150;
          b = 148;
        } else {
          // Asfalto texturizado
          final base = 88 + ((grain - 0.5) * 32).round() + ((n - 0.5) * 18).round();
          r = base;
          g = base + 2;
          b = base + 7;

          // Faixa pontilhada central à direita do buraco (interrompida realisticamente na cratera)
          if ((nx - 0.48).abs() < 0.011 && ((t * 5.0) % 1.0) > 0.38) {
            r = 236;
            g = 194;
            b = 64;
          }

          // Sombra suave orgânica de árvore projetada pela esquerda
          final shadowNoise = _fbm(nx * 9.0, ny * 8.0, 33);
          final shadowFalloff = (1.0 - ((nx - 0.15) / 0.42)).clamp(0.0, 1.0);
          final shadowAmt = (shadowFalloff * (shadowNoise - 0.25) * 0.55).clamp(0.0, 0.34);
          if (shadowAmt > 0.02) {
            r = (r * (1.0 - shadowAmt)).round();
            g = (g * (1.0 - shadowAmt * 0.96)).round();
            b = (b * (1.0 - shadowAmt * 0.86)).round();
          }

          // Buraco principal realista (nx ~ 0.54, ny ~ 0.67) + buraco secundário (nx ~ 0.34, ny ~ 0.50)
          for (final hole in const [
            (cx: 0.54, cy: 0.67, rx: 0.16, ry: 0.095, depth: 1.0),
            (cx: 0.33, cy: 0.48, rx: 0.085, ry: 0.048, depth: 0.78),
          ]) {
            final hdx = (nx - hole.cx) / hole.rx;
            final hdy = (ny - hole.cy) / hole.ry;
            final jag = 0.84 + 0.34 * _fbm(nx * 26.0, ny * 26.0, 99);
            final dist = math.sqrt(hdx * hdx + hdy * hdy) / jag;
            if (dist < 1.12) {
              if (dist > 0.90) {
                // Borda quebrada de asfalto e brita clara
                r = 144 + (grain * 32).round();
                g = 138 + (grain * 28).round();
                b = 130 + (grain * 22).round();
              } else {
                // Cavidade profunda com terra/brita úmida e sombra da borda superior
                final cavityShade = (dist / 0.90);
                final shadowLip = hdy < -0.15 ? 0.52 : 0.85;
                final gravel = 62 + (grain * 48).round();
                r = _mix((52 * shadowLip).round(), (gravel + 26), cavityShade * hole.depth);
                g = _mix((45 * shadowLip).round(), (gravel + 16), cavityShade * hole.depth);
                b = _mix((38 * shadowLip).round(), gravel, cavityShade * hole.depth);
              }
            }
          }
        }
      }

      _setPx(px, w, x, y, r.clamp(0, 255), g.clamp(0, 255), b.clamp(0, 255), 255);
    }
  }
  return px;
}

/// Rua à noite com poste apagado (Cidade Nova / Rua Rui Barbosa).
Uint8List _renderStreetlight(int w, int h) {
  final px = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    final ny = y / (h - 1);
    for (var x = 0; x < w; x++) {
      final nx = x / (w - 1);
      final grain = _fbm(nx * 40.0, ny * 40.0, 41);

      var r = _lerp(14, 34, ny);
      var g = _lerp(24, 52, ny);
      var b = _lerp(56, 92, ny);

      // Fachadas escuras + janela de padaria à distância (nx ~ 0.16, ny ~ 0.58)
      if (ny > 0.42 && ny < 0.72 && nx < 0.28) {
        r = 28;
        g = 34;
        b = 48;
        if (nx > 0.08 && nx < 0.22 && ny > 0.52 && ny < 0.68) {
          r = 248;
          g = 194;
          b = 98;
        }
      }

      // Asfalto noturno com reflexo quente distante
      if (ny >= 0.70) {
        final dark = 28 + (grain * 18).round();
        r = dark;
        g = dark + 3;
        b = dark + 10;
        final dShop = (nx - 0.15).abs();
        if (dShop < 0.14) {
          final warm = (1.0 - dShop / 0.14) * 0.28;
          r = _mix(r, 232, warm);
          g = _mix(g, 168, warm);
        }
      }

      // Poste metálico à direita apagado (sem halo!)
      if ((nx - 0.68).abs() < 0.012 && ny > 0.14 && ny < 0.78) {
        r = 88;
        g = 98;
        b = 114;
      }
      // Braço da luminária
      if (ny > 0.14 && ny < 0.165 && nx >= 0.52 && nx <= 0.68) {
        r = 96;
        g = 106;
        b = 122;
      }
      // Cabeça da luminária LED apagada (cinza escuro)
      if (nx >= 0.47 && nx <= 0.55 && ny >= 0.145 && ny <= 0.185) {
        r = 74;
        g = 82;
        b = 96;
      }

      _setPx(px, w, x, y, r.clamp(0, 255), g.clamp(0, 255), b.clamp(0, 255), 255);
    }
  }
  return px;
}

/// Bueiro obstruído com poça d'água e folhas na guia da calçada (Vinhosa).
Uint8List _renderDrainPuddle(int w, int h) {
  final px = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    final ny = y / (h - 1);
    for (var x = 0; x < w; x++) {
      final nx = x / (w - 1);
      final n = _fbm(nx * 14.0, ny * 14.0, 23);
      final grain = _fbm(nx * 50.0, ny * 50.0, 61);

      // Calçada superior
      var r = 98 + (grain * 26).round();
      var g = 102 + (grain * 26).round();
      var b = 108 + (grain * 28).round();

      if (ny < 0.32) {
        r = 186 + (grain * 20).round();
        g = 182 + (grain * 18).round();
        b = 176 + (grain * 16).round();
      } else if (ny < 0.39) {
        // Meio-fio
        r = 148;
        g = 148;
        b = 146;
        // Boca de lobo embutida no meio-fio
        if (nx > 0.34 && nx < 0.66) {
          r = 38;
          g = 42;
          b = 46;
        }
      } else {
        // Poça d'água acumulando na sarjeta refletindo o céu azul
        final puddleDist = math.sqrt(math.pow((nx - 0.50) / 0.42, 2) + math.pow((ny - 0.66) / 0.28, 2));
        if (puddleDist + (n - 0.5) * 0.25 < 0.92) {
          final ripple = math.sin(puddleDist * 28.0 + n * 4.0) * 10;
          r = (118 + ripple).round();
          g = (156 + ripple).round();
          b = (192 + ripple).round();
        }
        // Grelha metálica obstruída com folhas marrons/verdes
        if (nx > 0.35 && nx < 0.65 && ny > 0.40 && ny < 0.58) {
          final bar = ((nx * 24) % 1.0) < 0.35 || ((ny * 12) % 1.0) < 0.30;
          if (bar) {
            r = 56;
            g = 62;
            b = 68;
          }
          if (n > 0.48) {
            r = 128;
            g = 96;
            b = 54;
          }
        }
      }

      _setPx(px, w, x, y, r.clamp(0, 255), g.clamp(0, 255), b.clamp(0, 255), 255);
    }
  }
  return px;
}

/// Semáforo em amarelo intermitente sobre cruzamento urbano (BR-356).
Uint8List _renderTrafficSignal(int w, int h) {
  final px = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    final ny = y / (h - 1);
    for (var x = 0; x < w; x++) {
      final nx = x / (w - 1);
      final grain = _fbm(nx * 40.0, ny * 40.0, 19);

      var r = _lerp(96, 186, ny.clamp(0.0, 0.65) / 0.65);
      var g = _lerp(156, 214, ny.clamp(0.0, 0.65) / 0.65);
      var b = _lerp(222, 242, ny.clamp(0.0, 0.65) / 0.65);

      if (ny > 0.65) {
        r = 78 + (grain * 24).round();
        g = 82 + (grain * 24).round();
        b = 88 + (grain * 24).round();
        // Faixa de pedestre branca
        if (ny > 0.80 && ((nx * 10) % 1.0) < 0.48) {
          r = 238;
          g = 240;
          b = 244;
        }
      }

      // Pórtico metálico
      if ((nx > 0.16 && nx < 0.21 && ny > 0.12) || (ny > 0.16 && ny < 0.21 && nx > 0.16 && nx < 0.68)) {
        r = 112;
        g = 122;
        b = 134;
      }

      // Caixa do semáforo (nx 0.46..0.55, ny 0.15..0.52)
      if (nx >= 0.46 && nx <= 0.55 && ny >= 0.15 && ny <= 0.52) {
        r = 26;
        g = 30;
        b = 36;
        // Três lentes
        for (final idx in [0, 1, 2]) {
          final ly = 0.22 + idx * 0.11;
          final d = math.sqrt(math.pow((nx - 0.505) * 1.4, 2) + math.pow(ny - ly, 2));
          if (d < 0.042) {
            if (idx == 1) {
              // Âmbar aceso brilhante!
              r = 255;
              g = 196;
              b = 16;
            } else {
              r = 46;
              g = 48;
              b = 54;
            }
          }
        }
      } else {
        // Halo suave ao redor da lente amarela
        final dGlow = math.sqrt(math.pow((nx - 0.505) * 1.1, 2) + math.pow(ny - 0.33, 2));
        if (dGlow < 0.18) {
          final a = (1.0 - dGlow / 0.18) * 0.36;
          r = _mix(r, 255, a);
          g = _mix(g, 212, a);
          b = _mix(b, 64, a);
        }
      }

      _setPx(px, w, x, y, r.clamp(0, 255), g.clamp(0, 255), b.clamp(0, 255), 255);
    }
  }
  return px;
}

/// Galho caído sobre calçada arborizada próxima a muro escolar (Surubi).
Uint8List _renderTreeBranch(int w, int h) {
  final px = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    final ny = y / (h - 1);
    for (var x = 0; x < w; x++) {
      final nx = x / (w - 1);
      final n = _fbm(nx * 18.0, ny * 18.0, 51);
      var r = 164;
      var g = 204;
      var b = 238;

      if (ny > 0.32 && ny < 0.66) {
        // Muro escolar creme claro
        r = 232 + (n * 14).round();
        g = 226 + (n * 14).round();
        b = 212 + (n * 12).round();
      } else if (ny >= 0.66) {
        // Calçada
        r = 176 + (n * 24).round();
        g = 174 + (n * 22).round();
        b = 170 + (n * 20).round();
      }

      // Tronco & galho inclinado
      final branchY = 0.18 + 0.56 * math.pow(nx, 1.15);
      if ((ny - branchY).abs() < 0.032 && nx > 0.12 && nx < 0.78) {
        r = 92;
        g = 66;
        b = 44;
      }

      // Folhagem densa sobre o galho
      final leafDist = math.sqrt(math.pow((nx - 0.54) / 0.32, 2) + math.pow((ny - 0.48) / 0.28, 2));
      if (leafDist + (n - 0.5) * 0.35 < 0.90) {
        r = 34 + (n * 44).round();
        g = 104 + (n * 62).round();
        b = 42 + (n * 24).round();
      }

      _setPx(px, w, x, y, r.clamp(0, 255), g.clamp(0, 255), b.clamp(0, 255), 255);
    }
  }
  return px;
}

/// Praça arborizada com banco e equipamento infantil (Lions).
Uint8List _renderPlaza(int w, int h) {
  final px = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    final ny = y / (h - 1);
    for (var x = 0; x < w; x++) {
      final nx = x / (w - 1);
      final n = _fbm(nx * 16.0, ny * 16.0, 67);
      var r = _lerp(116, 198, ny);
      var g = _lerp(178, 224, ny);
      var b = _lerp(236, 245, ny);

      if (ny > 0.54) {
        // Piso da praça com grama e passeio claro
        if (nx > 0.24 && nx < 0.78) {
          r = 212 + (n * 18).round();
          g = 204 + (n * 16).round();
          b = 192 + (n * 14).round();
        } else {
          r = 64 + (n * 32).round();
          g = 138 + (n * 42).round();
          b = 58 + (n * 20).round();
        }
      }
      // Copa das árvores
      if (ny < 0.56 && _fbm(nx * 8.0, ny * 8.0, 15) > 0.45 && (nx < 0.40 || nx > 0.62)) {
        r = 38 + (n * 30).round();
        g = 118 + (n * 48).round();
        b = 48 + (n * 20).round();
      }
      // Estrutura vermelha/azul do balanço
      if (ny >= 0.34 && ny <= 0.68 && (nx - 0.38).abs() < 0.015) {
        r = 13;
        g = 71;
        b = 161;
      }
      if (ny >= 0.34 && ny <= 0.68 && (nx - 0.62).abs() < 0.015) {
        r = 13;
        g = 71;
        b = 161;
      }
      if (ny >= 0.33 && ny <= 0.36 && nx >= 0.36 && nx <= 0.64) {
        r = 13;
        g = 71;
        b = 161;
      }

      _setPx(px, w, x, y, r.clamp(0, 255), g.clamp(0, 255), b.clamp(0, 255), 255);
    }
  }
  return px;
}

/// Tampa de bueiro quebrada próxima à ponte (Guaritá).
Uint8List _renderManholeGuarita(int w, int h) {
  final px = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    final ny = y / (h - 1);
    for (var x = 0; x < w; x++) {
      final nx = x / (w - 1);
      final grain = _fbm(nx * 50.0, ny * 50.0, 71);

      var r = 92 + (grain * 28).round();
      var g = 96 + (grain * 28).round();
      var b = 102 + (grain * 28).round();

      if (ny < 0.25) {
        // Guarda-corpo ao fundo
        r = 186;
        g = 206;
        b = 226;
      }

      final md = math.sqrt(math.pow((nx - 0.50) / 0.19, 2) + math.pow((ny - 0.60) / 0.22, 2));
      if (md < 1.12) {
        if (md > 0.94) {
          r = 158;
          g = 156;
          b = 152;
        } else if ((nx - 0.50 + (ny - 0.60) * 0.2).abs() < 0.025) {
          // Rachadura escura no tampão
          r = 28;
          g = 24;
          b = 22;
        } else {
          r = 72 + (grain * 22).round();
          g = 64 + (grain * 20).round();
          b = 60 + (grain * 18).round();
        }
      }

      _setPx(px, w, x, y, r.clamp(0, 255), g.clamp(0, 255), b.clamp(0, 255), 255);
    }
  }
  return px;
}

double _hash(int x, int y, int seed) {
  var h = x * 374761393 + y * 668265263 + seed * 1442695041;
  h = (h ^ (h >> 13)) * 1274126177;
  return ((h ^ (h >> 16)) & 0x7FFFFFFF) / 0x7FFFFFFF;
}

double _valueNoise(double x, double y, int seed) {
  final ix = x.floor();
  final iy = y.floor();
  final fx = x - ix;
  final fy = y - iy;
  final ux = fx * fx * (3 - 2 * fx);
  final uy = fy * fy * (3 - 2 * fy);
  final a = _hash(ix, iy, seed);
  final b = _hash(ix + 1, iy, seed);
  final c = _hash(ix, iy + 1, seed);
  final d = _hash(ix + 1, iy + 1, seed);
  return a + (b - a) * ux + (c - a) * uy + (a - b - c + d) * ux * uy;
}

double _fbm(double x, double y, int seed) {
  var sum = 0.0;
  var amp = 0.5;
  var freq = 1.0;
  for (var i = 0; i < 4; i++) {
    sum += amp * _valueNoise(x * freq, y * freq, seed + i * 17);
    freq *= 2.02;
    amp *= 0.5;
  }
  return sum;
}

int _lerp(int a, int b, double t) => (a + (b - a) * t).round().clamp(0, 255);
int _mix(int a, int b, double t) => _lerp(a, b, t.clamp(0.0, 1.0));

void _setPx(Uint8List px, int w, int x, int y, int r, int g, int b, int a) {
  final o = (y * w + x) * 4;
  px[o] = r;
  px[o + 1] = g;
  px[o + 2] = b;
  px[o + 3] = a;
}

void _savePng(String path, int width, int height, Uint8List rgba) {
  File(path).writeAsBytesSync(_encodePng(width, height, rgba));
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
