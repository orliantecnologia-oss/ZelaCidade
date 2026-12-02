import 'file_export_stub.dart'
    if (dart.library.js_interop) 'file_export_web.dart' as impl;

/// Exporta conteúdo textual (CSV / JSON / TXT) baixando o arquivo no navegador (Web)
/// ou copiando para a área de transferência em ambientes não-Web.
/// Retorna `true` se o download direto no navegador foi acionado.
Future<bool> downloadTextFile({
  required String filename,
  required String content,
  required String mimeType,
}) {
  return impl.downloadTextFileImpl(
    filename: filename,
    content: content,
    mimeType: mimeType,
  );
}
