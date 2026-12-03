import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/domain_models.dart';
import '../theme/app_brand_tokens.dart';

/// Imagem com proporção reservada (`AspectRatio`), descrição semântica,
/// fallback limpo e visualização opcional ampliada (`InteractiveViewer`).
class AppAttachmentPreview extends StatelessWidget {
  const AppAttachmentPreview({
    super.key,
    required this.attachment,
    this.aspectRatio = 16 / 10,
    this.borderRadius = 12,
    this.expandable = false,
  });

  final MediaAttachment attachment;
  final double aspectRatio;
  final double borderRadius;
  final bool expandable;

  String _semanticDescription() {
    final stageLabel = switch (attachment.stage) {
      'before' => 'Foto antes do serviço',
      'after' => 'Foto depois do serviço',
      'during' => 'Foto durante o serviço',
      'impediment' => 'Foto de impedimento',
      _ => 'Fotografia anexada',
    };
    return '$stageLabel: ${attachment.label}';
  }

  Future<void> _openLightbox(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.84),
      builder: (ctx) {
        final stageText = switch (attachment.stage) {
          'before' => 'Antes do serviço',
          'after' => 'Depois do serviço',
          'during' => 'Durante o serviço',
          'impediment' => 'Impedimento',
          _ => 'Evidência anexada',
        };
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880, maxHeight: 720),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Material(
                color: const Color(0xFF0B0F17),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              stageText,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              attachment.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Fechar visualização',
                            onPressed: () => Navigator.of(ctx).pop(),
                            icon: const Icon(
                              LucideIcons.x,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: InteractiveViewer(
                        minScale: 1.0,
                        maxScale: 4.0,
                        child: Center(
                          child: _buildRawImageOrCard(
                            ctx,
                            AppBrandTokens.dark(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    final visual = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: Container(
          decoration: BoxDecoration(
            color: tokens.surfaceMuted,
            border: Border.all(color: tokens.borderSubtle),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildContent(context, tokens),
              if (expandable)
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xCC0B0F17),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.maximize2,
                            size: 13,
                            color: Colors.white,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Ampliar',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (!expandable) {
      return Semantics(
        image: true,
        label: _semanticDescription(),
        child: ExcludeSemantics(child: visual),
      );
    }

    return Semantics(
      button: true,
      image: true,
      label: '${_semanticDescription()}. Toque para ampliar imagem.',
      child: InkWell(
        borderRadius: BorderRadius.circular(borderRadius),
        onTap: () => _openLightbox(context),
        child: ExcludeSemantics(child: visual),
      ),
    );
  }

  Widget _buildRawImageOrCard(BuildContext context, AppBrandTokens tokens) =>
      _buildContent(context, tokens, fit: BoxFit.contain);

  Widget _buildContent(
    BuildContext context,
    AppBrandTokens tokens, {
    BoxFit fit = BoxFit.cover,
  }) {
    final bytes = attachment.bytes;
    if (bytes != null) {
      return Image.memory(
        bytes,
        fit: fit,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => _fallbackTile(context, tokens),
      );
    }

    final assetPath = attachment.assetPath;
    if (assetPath != null && assetPath.isNotEmpty) {
      return Image.asset(
        assetPath,
        package: 'zela_core',
        fit: fit,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => _fallbackTile(context, tokens),
      );
    }

    final url = attachment.networkUrl;
    if (url != null && url.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: url,
        fit: fit,
        fadeInDuration: const Duration(milliseconds: 240),
        placeholder: (_, _) => Container(color: tokens.surfaceMuted),
        errorWidget: (_, _, _) => _fallbackTile(context, tokens),
      );
    }

    return _seededEvidenceCard(context, tokens);
  }

  Widget _seededEvidenceCard(BuildContext context, AppBrandTokens tokens) {
    final isAfter = attachment.stage == 'after';
    final tint = isAfter ? tokens.successBg : tokens.civicTint;
    final accent =
        isAfter ? tokens.success : Theme.of(context).colorScheme.primary;
    return Container(
      color: tint,
      padding: EdgeInsets.fromLTRB(12, 10, 12, expandable ? 34 : 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isAfter ? LucideIcons.circleCheck : LucideIcons.camera,
            size: expandable ? 22 : 26,
            color: accent,
          ),
          const SizedBox(height: 5),
          Flexible(
            child: Text(
              attachment.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallbackTile(BuildContext context, AppBrandTokens tokens) {
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 10, 12, expandable ? 34 : 12),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.imagePlus, size: 22, color: tokens.textMuted),
            const SizedBox(height: 5),
            Flexible(
              child: Text(
                attachment.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
