import 'dart:js_interop';

import 'package:flutter/services.dart';

@JS('Blob')
extension type _JsBlob._(JSObject _) implements JSObject {
  external factory _JsBlob(JSArray<JSString> parts, _BlobPropertyBag options);
}

extension type _BlobPropertyBag._(JSObject _) implements JSObject {
  external factory _BlobPropertyBag({String type});
}

@JS('URL.createObjectURL')
external String _createObjectUrl(_JsBlob blob);

@JS('URL.revokeObjectURL')
external void _revokeObjectUrl(String url);

@JS('document.createElement')
external _AnchorElement _createAnchorElement(String tagName);

extension type _AnchorElement._(JSObject _) implements JSObject {
  external set href(String value);
  external set download(String value);
  external void click();
}

Future<bool> downloadTextFileImpl({
  required String filename,
  required String content,
  required String mimeType,
}) async {
  await Clipboard.setData(ClipboardData(text: content));
  try {
    final blob = _JsBlob(
      <JSString>[content.toJS].toJS,
      _BlobPropertyBag(type: '$mimeType;charset=utf-8'),
    );
    final url = _createObjectUrl(blob);
    final anchor = _createAnchorElement('a')
      ..href = url
      ..download = filename;
    anchor.click();
    _revokeObjectUrl(url);
    return true;
  } catch (_) {
    return false;
  }
}
