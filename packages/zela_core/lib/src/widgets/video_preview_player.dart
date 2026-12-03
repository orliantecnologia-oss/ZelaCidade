import 'package:flutter/widgets.dart';

import '../models/domain_models.dart';
import 'video_preview_player_stub.dart'
    if (dart.library.js_interop) 'video_preview_player_web.dart' as impl;

/// Player/visualizador responsivo para anexos de vídeo (`MediaAttachmentType.video`).
/// Usa `<video controls playsinline>` nativo na Web e card informativo em plataformas sem player nativo.
class ZelaVideoPreviewPlayer extends StatelessWidget {
  const ZelaVideoPreviewPlayer({
    super.key,
    required this.attachment,
  });

  final MediaAttachment attachment;

  @override
  Widget build(BuildContext context) {
    return impl.buildVideoPreviewPlayerImpl(context, attachment);
  }
}
