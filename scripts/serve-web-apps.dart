import 'dart:async';
import 'dart:io';

Future<void> main(List<String> args) async {
  final root = Directory.fromUri(Platform.script.resolve('..')).path;
  final mounts = <({String name, int port, String dir})>[
    (
      name: 'App do Cidadão',
      port: 8081,
      dir: '$root${Platform.pathSeparator}01_APLICATIVO_CIDADAO${Platform.pathSeparator}build${Platform.pathSeparator}web',
    ),
    (
      name: 'Ambiente Operacional de Equipes',
      port: 8082,
      dir: '$root${Platform.pathSeparator}02_AMBIENTE_OPERACIONAL_EQUIPES${Platform.pathSeparator}build${Platform.pathSeparator}web',
    ),
    (
      name: 'Painel Administrativo',
      port: 8083,
      dir: '$root${Platform.pathSeparator}03_PAINEL_ADMINISTRATIVO${Platform.pathSeparator}build${Platform.pathSeparator}web',
    ),
  ];

  for (final mount in mounts) {
    final dir = Directory(mount.dir);
    if (!dir.existsSync()) {
      stderr.writeln('Pasta web ausente para ${mount.name}: ${mount.dir}');
      continue;
    }
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, mount.port);
    stdout.writeln('[ATIVO] ${mount.name}: http://localhost:${mount.port}');
    unawaited(_serveMount(server, dir));
  }

  stdout.writeln('\nServidores Web ZelaCidade em execução. Pressione Ctrl+C para encerrar.');
}

Future<void> _serveMount(HttpServer server, Directory webRoot) async {
  final canonicalRoot = webRoot.resolveSymbolicLinksSync();
  await for (final request in server) {
    try {
      var relPath = Uri.decodeComponent(request.uri.path);
      if (relPath == '/' || relPath.isEmpty) {
        relPath = '/index.html';
      }
      final cleanSegments = relPath
          .split('/')
          .where((s) => s.isNotEmpty && s != '.' && s != '..')
          .toList(growable: false);

      var target = File(
        '$canonicalRoot${Platform.pathSeparator}${cleanSegments.join(Platform.pathSeparator)}',
      );

      if (!target.existsSync() ||
          FileSystemEntity.isDirectorySync(target.path)) {
        final hasExtension =
            cleanSegments.isNotEmpty && cleanSegments.last.contains('.');
        if (hasExtension) {
          request.response.statusCode = HttpStatus.notFound;
          await request.response.close();
          continue;
        }
        target = File('$canonicalRoot${Platform.pathSeparator}index.html');
      }

      if (!target.existsSync()) {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
        continue;
      }

      request.response.headers.set('Cache-Control', 'no-cache');
      request.response.headers.contentType = _mimeFor(target.path);
      await target.openRead().pipe(request.response);
    } catch (_) {
      request.response.statusCode = HttpStatus.internalServerError;
      await request.response.close();
    }
  }
}

ContentType _mimeFor(String path) {
  final lower = path.toLowerCase();
  if (lower.endsWith('.html')) return ContentType.html;
  if (lower.endsWith('.js') || lower.endsWith('.mjs')) {
    return ContentType('application', 'javascript', charset: 'utf-8');
  }
  if (lower.endsWith('.css')) {
    return ContentType('text', 'css', charset: 'utf-8');
  }
  if (lower.endsWith('.json')) return ContentType.json;
  if (lower.endsWith('.wasm')) return ContentType('application', 'wasm');
  if (lower.endsWith('.png')) return ContentType('image', 'png');
  if (lower.endsWith('.svg')) return ContentType('image', 'svg+xml');
  if (lower.endsWith('.ico')) return ContentType('image', 'x-icon');
  if (lower.endsWith('.ttf')) return ContentType('font', 'ttf');
  if (lower.endsWith('.otf')) return ContentType('font', 'otf');
  if (lower.endsWith('.woff2')) return ContentType('font', 'woff2');
  return ContentType.binary;
}
