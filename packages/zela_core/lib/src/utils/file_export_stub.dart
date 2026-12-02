import 'package:flutter/services.dart';

Future<bool> downloadTextFileImpl({
  required String filename,
  required String content,
  required String mimeType,
}) async {
  await Clipboard.setData(ClipboardData(text: content));
  return false;
}
