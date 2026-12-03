import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/domain_models.dart';

@JS('Blob')
extension type _JsVideoBlob._(JSObject _) implements JSObject {
  external factory _JsVideoBlob(
    JSArray<JSAny> parts,
    _VideoBlobOptions options,
  );
}

extension type _VideoBlobOptions._(JSObject _) implements JSObject {
  external factory _VideoBlobOptions({String type});
}

@JS('URL.createObjectURL')
external String _createObjectUrl(_JsVideoBlob blob);

@JS('URL.revokeObjectURL')
external void _revokeObjectUrl(String url);

@JS('document.createElement')
external _HtmlVideoElement _createVideoElement(String tagName);

extension type _HtmlVideoStyle._(JSObject _) implements JSObject {
  external set width(String value);
  external set height(String value);
  external set objectFit(String value);
  external set backgroundColor(String value);
}

extension type _HtmlVideoElement._(JSObject _) implements JSObject {
  external set src(String value);
  external set controls(bool value);
  external set playsInline(bool value);
  external set preload(String value);
  external _HtmlVideoStyle get style;
}

Widget buildVideoPreviewPlayerImpl(
  BuildContext context,
  MediaAttachment attachment,
) {
  final hasBytes = attachment.bytes != null && attachment.bytes!.isNotEmpty;
  final hasUrl =
      attachment.networkUrl != null && attachment.networkUrl!.startsWith('http');

  if (!hasBytes && !hasUrl) {
    final sizeLabel = attachment.formattedSize;
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        color: const Color(0xFF0F172A),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(LucideIcons.video, size: 32, color: Colors.white),
            const SizedBox(height: 12),
            Text(
              attachment.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (sizeLabel != null) ...[
              const SizedBox(height: 6),
              Text(
                sizeLabel,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.78)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  return _WebHtmlVideoView(attachment: attachment);
}

class _WebHtmlVideoView extends StatefulWidget {
  const _WebHtmlVideoView({required this.attachment});

  final MediaAttachment attachment;

  @override
  State<_WebHtmlVideoView> createState() => _WebHtmlVideoViewState();
}

class _WebHtmlVideoViewState extends State<_WebHtmlVideoView> {
  static int _viewCounter = 0;
  late final String _viewType;
  String? _objectUrl;

  @override
  void initState() {
    super.initState();
    _viewCounter++;
    _viewType = 'zela-video-${widget.attachment.id}-$_viewCounter';

    String resolvedSrc;
    final bytes = widget.attachment.bytes;
    if (bytes != null && bytes.isNotEmpty) {
      final mime = widget.attachment.mimeType?.isNotEmpty == true
          ? widget.attachment.mimeType!
          : 'video/mp4';
      final blob = _JsVideoBlob(
        <JSAny>[bytes.toJS].toJS,
        _VideoBlobOptions(type: mime),
      );
      _objectUrl = _createObjectUrl(blob);
      resolvedSrc = _objectUrl!;
    } else {
      resolvedSrc = widget.attachment.networkUrl!;
    }

    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int _) {
      final el = _createVideoElement('video')
        ..src = resolvedSrc
        ..controls = true
        ..playsInline = true
        ..preload = 'metadata';
      el.style
        ..width = '100%'
        ..height = '100%'
        ..objectFit = 'contain'
        ..backgroundColor = '#0B0F17';
      return el;
    });
  }

  @override
  void dispose() {
    if (_objectUrl != null) {
      _revokeObjectUrl(_objectUrl!);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ColoredBox(
        color: const Color(0xFF0B0F17),
        child: HtmlElementView(viewType: _viewType),
      ),
    );
  }
}
