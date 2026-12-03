import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';
import 'package:zela_core/zela_core.dart';

import '../../../core/location/zela_location_service.dart';

/// Assistente de Registro de Ocorrência em 3 etapas fluidas (Seção 4.5 / A12–A23)
/// preservando todos os campos, idempotência RN019 e radar anti-duplicidade.
class ReportOccurrenceScreen extends ConsumerStatefulWidget {
  const ReportOccurrenceScreen({super.key});

  @override
  ConsumerState<ReportOccurrenceScreen> createState() =>
      _ReportOccurrenceScreenState();
}

class _ReportOccurrenceScreenState
    extends ConsumerState<ReportOccurrenceScreen> {
  final _step2FormKey = GlobalKey<FormState>();
  final _addressFocusNode = FocusNode();
  final _titleCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _referenceCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();

  final String _clientRequestId = const Uuid().v4();
  final ImagePicker _picker = ImagePicker();

  static const int _maxPhotos = 4;
  static const int _maxVideos = 1;
  static const int _maxVideoBytes = 25 * 1024 * 1024;

  int _step = 0; // 0: Categoria | 1: Mídias | 2: Localização | 3: Detalhes | 4: Confirmação
  bool _navigatingForward = true;
  String? _selectedCategoryId;
  String? _selectedSubcategoryId;
  String _selectedNeighborhoodId = ItaperunaSeed.neighborhoods.first.id;
  LatLng _selectedPoint = const LatLng(-21.2047, -41.8886);
  final List<MediaAttachment> _attachments = [];
  List<Occurrence> _nearbyMatches = [];

  int get _photoCount => _attachments.where((a) => a.isPhoto).length;
  int get _videoCount => _attachments.where((a) => a.isVideo).length;

  String _attachmentsSummary() {
    if (_attachments.isEmpty) return 'Nenhuma mídia enviada';
    final parts = <String>[
      if (_photoCount > 0) '$_photoCount foto(s)',
      if (_videoCount > 0) '$_videoCount vídeo',
    ];
    return '${parts.join(' · ')} pronta(s)';
  }

  bool _locating = false;
  bool _submitting = false;
  bool _appliedPreferredNb = false;
  bool _manualPinAdjusted = false;
  double _mapZoom = 14.2;
  CapturedLocation? _capturedLocation;
  Occurrence? _createdOccurrence;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_appliedPreferredNb) {
      _appliedPreferredNb = true;
      final prefNbId = ref.read(preferredNeighborhoodProvider);
      if (prefNbId != null) {
        final match = ItaperunaSeed.neighborhoods
            .cast<Neighborhood?>()
            .firstWhere((n) => n?.id == prefNbId, orElse: () => null);
        if (match != null) {
          _selectedNeighborhoodId = match.id;
          _selectedPoint = LatLng(match.lat, match.lng);
        }
      }
    }
  }

  List<String> _quickHintsForCategory(String categoryId) {
    return switch (categoryId) {
      'cat-vias' => const [
          'Buraco fundo na pista',
          'Risco para motos e bicicletas',
          'Afundamento perto da calçada',
        ],
      'cat-iluminacao' => const [
          'Poste completamente apagado',
          'Lâmpada piscando à noite',
          'Trecho muito escuro e inseguro',
        ],
      'cat-limpeza' => const [
          'Acúmulo de lixo na calçada',
          'Entulho bloqueando passagem',
          'Descarte irregular no terreno',
        ],
      'cat-drenagem' => const [
          'Bueiro entupido acumulando água',
          'Alagamento quando chove',
          'Mau cheiro na rede pluvial',
        ],
      'cat-arvores' => const [
          'Galho pesado risco de queda',
          'Árvore bloqueando parte da via',
          'Raiz quebrando a calçada',
        ],
      'cat-sinalizacao' => const [
          'Semáforo apagado / piscando',
          'Placa caída ou ilegível',
          'Faixa de pedestres apagada',
        ],
      _ => const [
          'Problema recorrente no local',
          'Atrapalha passagem de pedestres',
          'Exige atenção da equipe técnica',
        ],
    };
  }

  void _appendQuickHint(String hint) {
    HapticFeedback.selectionClick();
    final current = _descriptionCtrl.text.trim();
    if (current.isEmpty) {
      setState(() => _descriptionCtrl.text = '$hint.');
    } else if (!current.toLowerCase().contains(hint.toLowerCase())) {
      setState(() => _descriptionCtrl.text = '$current $hint.');
    }
  }

  bool get _hasDraftData =>
      _createdOccurrence == null &&
      (_step > 0 ||
          _attachments.isNotEmpty ||
          _titleCtrl.text.trim().isNotEmpty ||
          _addressCtrl.text.trim().isNotEmpty ||
          _referenceCtrl.text.trim().isNotEmpty ||
          _descriptionCtrl.text.trim().isNotEmpty);

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = ItaperunaSeed.categories.first.id;
    _selectedSubcategoryId =
        ItaperunaSeed.categories.first.subcategories.first.id;
  }

  @override
  void dispose() {
    _addressFocusNode.dispose();
    _titleCtrl.dispose();
    _addressCtrl.dispose();
    _referenceCtrl.dispose();
    _descriptionCtrl.dispose();
    super.dispose();
  }

  OccurrenceCategory get _activeCategory {
    final cats =
        ref.read(categoriesProvider).asData?.value ?? ItaperunaSeed.categories;
    return cats.firstWhere(
      (c) => c.id == _selectedCategoryId,
      orElse: () => cats.first,
    );
  }

  Future<void> _pickPhoto(ImageSource source) async {
    if (_photoCount >= _maxPhotos) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.fromLTRB(16, 0, 16, 84),
            content: Text('Limite máximo de $_maxPhotos fotografias por relato.'),
          ),
        );
      return;
    }

    try {
      if (!kIsWeb && source == ImageSource.camera) {
        final status = await Permission.camera.request();
        if (status.isPermanentlyDenied && mounted) {
          await _showPermissionDialog(
            'Acesso à câmera',
            'Para fotografar o problema agora, habilite a câmera nas configurações ou escolha uma imagem da galeria.',
          );
          return;
        }
      }

      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 82,
      );
      if (file == null) return;
      final Uint8List bytes = await file.readAsBytes();
      final lowerName = file.name.toLowerCase();
      final mime = (file.mimeType != null && file.mimeType!.isNotEmpty)
          ? file.mimeType!
          : lowerName.endsWith('.png')
              ? 'image/png'
              : lowerName.endsWith('.webp')
                  ? 'image/webp'
                  : 'image/jpeg';
      if (!mounted) return;
      unawaited(HapticFeedback.lightImpact());
      setState(() {
        _attachments.add(
          MediaAttachment(
            id: const Uuid().v4(),
            label: file.name,
            mediaType: MediaAttachmentType.photo,
            mimeType: mime,
            sizeBytes: bytes.length,
            bytes: bytes,
            createdAt: DateTime.now(),
          ),
        );
      });
    } catch (_) {
      // Fallback elegante caso emulador/desktop não tenha câmera disponível
      if (!mounted) return;
      unawaited(HapticFeedback.lightImpact());
      setState(() {
        _attachments.add(
          MediaAttachment(
            id: const Uuid().v4(),
            label:
                'Foto de registro ${_photoCount + 1} (${_activeCategory.name})',
            mediaType: MediaAttachmentType.photo,
            mimeType: 'image/jpeg',
            createdAt: DateTime.now(),
          ),
        );
      });
    }
  }

  Future<void> _pickVideo(ImageSource source) async {
    try {
      if (!kIsWeb && source == ImageSource.camera) {
        final status = await Permission.camera.request();
        if (status.isPermanentlyDenied && mounted) {
          await _showPermissionDialog(
            'Acesso à câmera',
            'Para gravar o vídeo agora, habilite a câmera nas configurações ou escolha um vídeo da galeria.',
          );
          return;
        }
      }

      final file = await _picker.pickVideo(
        source: source,
        maxDuration: const Duration(seconds: 30),
      );
      if (file == null) return;

      final Uint8List bytes = await file.readAsBytes();
      if (bytes.length > _maxVideoBytes) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: EdgeInsets.fromLTRB(16, 0, 16, 84),
              content: Text(
                'O vídeo selecionado passa de 25 MB. Escolha um vídeo curto de até 30s.',
              ),
            ),
          );
        return;
      }

      final lowerName = file.name.toLowerCase();
      final mime = (file.mimeType != null && file.mimeType!.isNotEmpty)
          ? file.mimeType!
          : lowerName.endsWith('.webm')
              ? 'video/webm'
              : lowerName.endsWith('.mov')
                  ? 'video/quicktime'
                  : 'video/mp4';

      final attachment = MediaAttachment(
        id: const Uuid().v4(),
        label: file.name,
        mediaType: MediaAttachmentType.video,
        mimeType: mime,
        sizeBytes: bytes.length,
        bytes: bytes,
        createdAt: DateTime.now(),
      );

      if (!mounted) return;
      unawaited(HapticFeedback.lightImpact());
      final existingIdx = _attachments.indexWhere((a) => a.isVideo);
      setState(() {
        if (existingIdx >= 0) {
          _attachments[existingIdx] = attachment;
        } else {
          _attachments.add(attachment);
        }
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 84),
            content: Text(
              existingIdx >= 0
                  ? 'Vídeo atualizado na solicitação (${attachment.formattedSize ?? ''}).'
                  : 'Vídeo anexado com sucesso (${attachment.formattedSize ?? ''}).',
            ),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      unawaited(HapticFeedback.lightImpact());
      final fallback = MediaAttachment(
        id: const Uuid().v4(),
        label: 'Vídeo de registro (${_activeCategory.name})',
        mediaType: MediaAttachmentType.video,
        mimeType: 'video/mp4',
        createdAt: DateTime.now(),
      );
      final existingIdx = _attachments.indexWhere((a) => a.isVideo);
      setState(() {
        if (existingIdx >= 0) {
          _attachments[existingIdx] = fallback;
        } else {
          _attachments.add(fallback);
        }
      });
    }
  }

  Future<void> _captureGps() async {
    if (_locating) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _locating = true);
    try {
      final neighborhoods =
          ref.read(neighborhoodsProvider).asData?.value ??
              ItaperunaSeed.neighborhoods;
      final outcome = await ref
          .read(zelaLocationServiceProvider)
          .captureCurrentLocation(neighborhoods: neighborhoods);
      if (!mounted) return;

      switch (outcome) {
        case ZelaLocationSuccess(:final location):
          unawaited(HapticFeedback.lightImpact());
          setState(() {
            _selectedPoint = LatLng(location.latitude, location.longitude);
            _mapZoom = 16.8;
            _capturedLocation = location;
            _manualPinAdjusted = false;
            if (location.resolvedNeighborhoodId != null) {
              _selectedNeighborhoodId = location.resolvedNeighborhoodId!;
            }
            _addressCtrl.text = location.formattedAddress;
          });
          await _checkNearbyDuplicates();
          if (!mounted) return;
          _showLocationSnackBar(
            'Localização exata preenchida (${location.accuracyLabel}): ${location.formattedAddress}',
          );
        case ZelaLocationFailure(:final code, :final message):
          unawaited(HapticFeedback.mediumImpact());
          if (code == ZelaLocationErrorCode.permissionDeniedForever) {
            await _showPermissionDialog(
              'Permissão de localização necessária',
              message,
            );
          } else {
            _showLocationSnackBar(
              message,
              action: code == ZelaLocationErrorCode.serviceDisabled && !kIsWeb
                  ? SnackBarAction(
                      label: 'Ativar GPS',
                      onPressed: () {
                        ref
                            .read(zelaLocationServiceProvider)
                            .openDeviceLocationSettings();
                      },
                    )
                  : SnackBarAction(
                      label: 'Tentar novamente',
                      onPressed: _captureGps,
                    ),
            );
          }
      }
    } catch (_) {
      if (mounted) {
        _showLocationSnackBar(
          'Não foi possível obter sua localização agora. Você também pode tocar no mapa para marcar manualmente.',
          action: SnackBarAction(
            label: 'Tentar novamente',
            onPressed: _captureGps,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _showLocationSnackBar(String text, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 84),
          duration: const Duration(seconds: 3),
          content: Text(text),
          action: action,
        ),
      );
  }

  Future<void> _showPermissionDialog(String title, String message) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Continuar manual'),
          ),
          if (kIsWeb)
            FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                _captureGps();
              },
              child: const Text('Tentar novamente'),
            )
          else
            FilledButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                await ref
                    .read(zelaLocationServiceProvider)
                    .openDeviceAppSettings();
              },
              child: const Text('Abrir configurações'),
            ),
        ],
      ),
    );
  }

  Future<void> _checkNearbyDuplicates() async {
    final muni = ref.read(activeMunicipalityProvider).asData?.value ??
        ItaperunaSeed.itaperuna;
    final matches = await ref.read(zelaRepositoryProvider).findNearbyDuplicates(
          municipalityId: muni.id,
          categoryId: _activeCategory.id,
          latitude: _selectedPoint.latitude,
          longitude: _selectedPoint.longitude,
        );
    if (mounted) {
      setState(() => _nearbyMatches = matches);
    }
  }

  Future<void> _submitOccurrence() async {
    if (_submitting) return;
    setState(() => _submitting = true);

    final cat = _activeCategory;
    final subName = cat.subcategories
        .cast<OccurrenceSubcategory?>()
        .firstWhere(
          (s) => s?.id == _selectedSubcategoryId,
          orElse: () => null,
        )
        ?.name;

    final resolvedTitle = _titleCtrl.text.trim().isNotEmpty
        ? _titleCtrl.text.trim()
        : (subName ?? cat.name);
    final resolvedDescription = _descriptionCtrl.text.trim().isNotEmpty
        ? _descriptionCtrl.text.trim()
        : '$resolvedTitle registrado na via indicada.';

    final res = await ref.read(zelaRepositoryProvider).createOccurrence(
          CreateOccurrenceDraft(
            clientRequestId: _clientRequestId,
            categoryId: cat.id,
            subcategoryId: _selectedSubcategoryId,
            neighborhoodId: _selectedNeighborhoodId,
            title: resolvedTitle,
            description: resolvedDescription,
            normalizedAddress: _addressCtrl.text.trim(),
            referencePoint: _referenceCtrl.text.trim(),
            latitude: _selectedPoint.latitude,
            longitude: _selectedPoint.longitude,
            attachments: _attachments.isEmpty
                ? [
                    MediaAttachment(
                      id: const Uuid().v4(),
                      label: 'Registro urbano ($resolvedTitle)',
                      createdAt: DateTime.now(),
                    ),
                  ]
                : _attachments,
          ),
        );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (res is AppSuccess<Occurrence>) {
      await HapticFeedback.mediumImpact();
      ref.read(dataRevisionProvider.notifier).bump();
      setState(() => _createdOccurrence = res.value);
    } else if (res is AppError<Occurrence>) {
      await HapticFeedback.heavyImpact();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.failure.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_createdOccurrence != null) {
      return _buildSuccessScreen(context, _createdOccurrence!);
    }

    final tokens = context.tokens;
    final categories =
        ref.watch(categoriesProvider).asData?.value ?? ItaperunaSeed.categories;
    final neighborhoods = ref.watch(neighborhoodsProvider).asData?.value ??
        ItaperunaSeed.neighborhoods;

    return PopScope(
      canPop: !_hasDraftData,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        FocusManager.instance.primaryFocus?.unfocus();
        final discard = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Descartar relato em andamento?'),
            content: const Text(
              'As fotos e informações preenchidas nesta solicitação serão perdidas.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Continuar editando'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Descartar'),
              ),
            ],
          ),
        );
        if (discard == true && context.mounted) {
          context.pop();
        }
      },
      child: Title(
        title: 'Nova solicitação • ZelaCidade',
        color: Theme.of(context).colorScheme.primary,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Nova solicitação'),
          ),
        body: Column(
          children: [
            _TourStepperBar(
              currentStep: _step,
              onSelectCompletedStep: (target) {
                unawaited(HapticFeedback.selectionClick());
                setState(() {
                  _navigatingForward = target > _step;
                  _step = target;
                });
              },
            ),
            Expanded(
              child: Scrollbar(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    16,
                    10,
                    16,
                    MediaQuery.viewInsetsOf(context).bottom > 0 ? 16 : 12,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: AnimatedSwitcher(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, anim) {
                          final beginOffset = _navigatingForward
                              ? const Offset(0.05, 0)
                              : const Offset(-0.05, 0);
                          return FadeTransition(
                            opacity: anim,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: beginOffset,
                                end: Offset.zero,
                              ).animate(anim),
                              child: child,
                            ),
                          );
                        },
                        child: KeyedSubtree(
                          key: ValueKey(_step),
                          child: switch (_step) {
                            0 => _buildStepCategory(
                                context,
                                tokens,
                                categories,
                              ),
                            1 => _buildStepMedia(context, tokens),
                            2 => _buildStepLocation(
                                context,
                                tokens,
                                neighborhoods,
                              ),
                            3 => _buildStepDetails(context, tokens),
                            _ => _buildStepReview(
                                context,
                                tokens,
                                neighborhoods,
                              ),
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(
                16,
                10,
                16,
                MediaQuery.viewPaddingOf(context).bottom + 12,
              ),
              decoration: BoxDecoration(
                color: tokens.surfaceElevated,
                border: Border(top: BorderSide(color: tokens.borderSubtle)),
              ),
              child: Row(
                children: [
                  if (_step > 0) ...[
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(88, 50),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: _submitting
                          ? null
                          : () {
                              unawaited(HapticFeedback.lightImpact());
                              setState(() {
                                _navigatingForward = false;
                                _step -= 1;
                              });
                            },
                      icon: const Icon(LucideIcons.arrowLeft, size: 17),
                      label: const Text('Voltar'),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: _submitting
                          ? null
                          : () async {
                              FocusManager.instance.primaryFocus?.unfocus();
                              unawaited(HapticFeedback.lightImpact());
                              if (_step == 0) {
                                setState(() {
                                  _navigatingForward = true;
                                  _step = 1;
                                });
                              } else if (_step == 1) {
                                setState(() {
                                  _navigatingForward = true;
                                  _step = 2;
                                });
                                await _checkNearbyDuplicates();
                              } else if (_step == 2) {
                                final valid =
                                    _step2FormKey.currentState?.validate() ??
                                        false;
                                if (!valid) {
                                  _addressFocusNode.requestFocus();
                                  unawaited(HapticFeedback.heavyImpact());
                                  return;
                                }
                                setState(() {
                                  _navigatingForward = true;
                                  _step = 3;
                                });
                              } else if (_step == 3) {
                                setState(() {
                                  _navigatingForward = true;
                                  _step = 4;
                                });
                              } else {
                                await _submitOccurrence();
                              }
                            },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              _step < 4
                                  ? 'Continuar'
                                  : (_submitting
                                      ? 'Enviando...'
                                      : 'Enviar solicitação'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (!_submitting) ...[
                            const SizedBox(width: 8),
                            const Icon(LucideIcons.arrowRight, size: 18),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Future<void> _openPhotoPickerSheet(BuildContext context) async {
    if (_photoCount >= _maxPhotos) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.fromLTRB(16, 0, 16, 84),
            content: Text(
              'Você já atingiu o limite de $_maxPhotos fotografias. Remova uma para trocar.',
            ),
          ),
        );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.viewPaddingOf(ctx).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Adicionar foto',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Você pode anexar até $_maxPhotos imagens ($_photoCount/$_maxPhotos).',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                _pickPhoto(ImageSource.camera);
              },
              icon: const Icon(LucideIcons.camera, size: 18),
              label: const Text('Tirar foto agora'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                _pickPhoto(ImageSource.gallery);
              },
              icon: const Icon(LucideIcons.imagePlus, size: 18),
              label: const Text('Escolher da galeria'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openVideoPickerSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.viewPaddingOf(ctx).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                _videoCount > 0 ? 'Trocar vídeo anexado' : 'Adicionar vídeo',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Vídeos curtos (até 30 segundos e 25 MB) mostram o problema com mais clareza.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                _pickVideo(ImageSource.camera);
              },
              icon: const Icon(LucideIcons.video, size: 18),
              label: const Text('Gravar vídeo agora'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                _pickVideo(ImageSource.gallery);
              },
              icon: const Icon(LucideIcons.film, size: 18),
              label: const Text('Escolher vídeo da galeria'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCategoryTipSheet(
    BuildContext context,
    OccurrenceCategory cat,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final tokens = ctx.tokens;
        final primary = Theme.of(ctx).colorScheme.primary;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.viewPaddingOf(ctx).bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: tokens.civicTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(cat.iconData, size: 20, color: primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      cat.name,
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                cat.citizenGuidance,
                style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                      color: tokens.textPrimary,
                      height: 1.45,
                    ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStepCategory(
    BuildContext context,
    AppBrandTokens tokens,
    List<OccurrenceCategory> categories,
  ) {
    final activeCat = _activeCategory;
    final primary = Theme.of(context).colorScheme.primary;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final cols = textScale >= 1.55 ? 2 : 3;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'O que aconteceu?',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Escolha a categoria e o detalhe abaixo.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Dica sobre ${activeCat.name}',
              onPressed: () => _showCategoryTipSheet(context, activeCat),
              icon: Icon(LucideIcons.info, size: 20, color: primary),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Column(
          children: [
            for (var i = 0; i < categories.length; i += cols) ...[
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var c = 0; c < cols; c++) ...[
                      if (i + c < categories.length)
                        Expanded(
                          child: Builder(
                            builder: (context) {
                              final cat = categories[i + c];
                              final selected = cat.id == activeCat.id;
                              return AppPressable(
                                key: ValueKey(cat.id),
                                borderRadius: 14,
                                selected: selected,
                                semanticLabel: 'Categoria ${cat.name}',
                                onTap: () {
                                  unawaited(HapticFeedback.selectionClick());
                                  setState(() {
                                    _selectedCategoryId = cat.id;
                                    _selectedSubcategoryId =
                                        cat.subcategories.isEmpty
                                            ? null
                                            : cat.subcategories.first.id;
                                  });
                                },
                                child: AnimatedContainer(
                                  duration:
                                      MediaQuery.disableAnimationsOf(context)
                                          ? Duration.zero
                                          : const Duration(milliseconds: 180),
                                  curve: Curves.easeOutCubic,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? tokens.primarySoft
                                        : tokens.civicTint,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: selected
                                          ? primary
                                          : tokens.civicBorder
                                              .withValues(alpha: 0.5),
                                      width: selected ? 2.0 : 1.0,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: selected
                                              ? tokens.surfaceElevated
                                              : tokens.surfaceElevated
                                                  .withValues(alpha: 0.72),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Icon(
                                          cat.iconData,
                                          size: 18,
                                          color: primary,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        cat.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              fontSize: 11.0,
                                              height: 1.15,
                                              color: selected
                                                  ? primary
                                                  : tokens.textPrimary,
                                              fontWeight: selected
                                                  ? FontWeight.w700
                                                  : FontWeight.w600,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        )
                      else
                        const Expanded(child: SizedBox.shrink()),
                      if (c < cols - 1) const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              if (i + cols < categories.length) const SizedBox(height: 8),
            ],
          ],
        ),
        if (activeCat.subcategories.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'Detalhe específico',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 6),
          AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 180),
            child: Align(
              key: ValueKey('sub-${activeCat.id}'),
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final sub in activeCat.subcategories)
                    ChoiceChip(
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      label: Text(sub.name),
                      selected: _selectedSubcategoryId == sub.id,
                      onSelected: (_) {
                        unawaited(HapticFeedback.selectionClick());
                        setState(() {
                          _selectedSubcategoryId = sub.id;
                          if (_titleCtrl.text.trim().isEmpty ||
                              _titleCtrl.text.startsWith('${activeCat.name}: ')) {
                            _titleCtrl.text = '${activeCat.name}: ${sub.name}';
                          }
                        });
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStepMedia(
    BuildContext context,
    AppBrandTokens tokens,
  ) {
    final primary = Theme.of(context).colorScheme.primary;
    final hasAttachments = _attachments.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  'Fotos ou vídeo',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
            ),
            if (hasAttachments)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: tokens.primarySoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '$_photoCount/$_maxPhotos foto(s)${_videoCount > 0 ? ' · $_videoCount vídeo' : ''}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Registros visuais aceleram a triagem da equipe (etapa opcional).',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (hasAttachments) ...[
          const SizedBox(height: 14),
          SizedBox(
            height: 108,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _attachments.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => SizedBox(
                width: 132,
                child: Stack(
                  children: [
                    AppAttachmentPreview(
                      attachment: _attachments[i],
                      aspectRatio: 1.25,
                      borderRadius: 14,
                      expandable: true,
                    ),
                    Positioned(
                      right: 2,
                      top: 2,
                      child: IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black54,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.all(6),
                        ),
                        tooltip: _attachments[i].isVideo
                            ? 'Remover vídeo'
                            : 'Remover foto ${i + 1}',
                        icon: const Icon(LucideIcons.x, size: 15),
                        onPressed: () {
                          unawaited(HapticFeedback.selectionClick());
                          setState(() => _attachments.removeAt(i));
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _MediaCaptureQuadrant(
                  icon: LucideIcons.camera,
                  title: 'Adicionar foto',
                  subtitle: _photoCount >= _maxPhotos
                      ? 'Limite $_maxPhotos/$_maxPhotos'
                      : (_photoCount == 0
                          ? 'Até $_maxPhotos fotos'
                          : '$_photoCount/$_maxPhotos · + foto'),
                  isCompleted: _photoCount > 0,
                  accentColor: primary,
                  minHeight: hasAttachments ? 116 : 156,
                  badgeText: _photoCount > 0 ? '$_photoCount anexada(s)' : null,
                  semanticLabel:
                      'Adicionar foto da ocorrência. $_photoCount de $_maxPhotos anexadas.',
                  onTap: () => _openPhotoPickerSheet(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MediaCaptureQuadrant(
                  icon: LucideIcons.video,
                  title: 'Adicionar vídeo',
                  subtitle: _videoCount > 0
                      ? '1 vídeo · Trocar'
                      : 'Até 30s (25 MB)',
                  isCompleted: _videoCount > 0,
                  accentColor: _videoCount > 0 ? tokens.success : primary,
                  minHeight: hasAttachments ? 116 : 156,
                  badgeText: _videoCount > 0 ? 'Anexado' : null,
                  semanticLabel:
                      'Adicionar vídeo da ocorrência. $_videoCount de $_maxVideos anexado.',
                  onTap: () => _openVideoPickerSheet(context),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          backgroundColor: tokens.civicTint,
          borderColor: tokens.civicBorder,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(LucideIcons.shieldCheck, size: 16, color: primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hasAttachments
                      ? 'Toque na miniatura acima para ampliar ou reproduzir antes de enviar.'
                      : 'Se preferir, você pode avançar sem fotos tocando em Continuar.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: tokens.textPrimary,
                      ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepLocation(
    BuildContext context,
    AppBrandTokens tokens,
    List<Neighborhood> neighborhoods,
  ) {
    final primary = Theme.of(context).colorScheme.primary;
    final hasLiveFix = _capturedLocation != null && !_manualPinAdjusted;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Onde está o problema?',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          style: FilledButton.styleFrom(
            minimumSize: const Size(double.infinity, 48),
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
          onPressed: _locating ? null : _captureGps,
          icon: _locating
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(LucideIcons.locateFixed, size: 18),
          label: Text(
            _locating
                ? 'Obtendo localização exata...'
                : hasLiveFix
                    ? 'Atualizar minha localização'
                    : 'Usar minha localização',
          ),
        ),
        const SizedBox(height: 10),
        ZelaMapCanvas(
          centerLat: _selectedPoint.latitude,
          centerLng: _selectedPoint.longitude,
          zoom: _mapZoom,
          selectedPin: _selectedPoint,
          usePublicCoordinates: false,
          height: _nearbyMatches.isNotEmpty ? 148 : 176,
          onTapLocation: (latLng) async {
            unawaited(HapticFeedback.selectionClick());
            setState(() {
              _selectedPoint = latLng;
              _manualPinAdjusted = true;
            });
            await _checkNearbyDuplicates();
          },
        ),
        if (hasLiveFix || _manualPinAdjusted) ...[
          const SizedBox(height: 8),
          MergeSemantics(
            child: AppCard(
              backgroundColor:
                  hasLiveFix ? tokens.successBg : tokens.civicTint,
              borderColor: hasLiveFix
                  ? tokens.success.withValues(alpha: 0.35)
                  : tokens.civicBorder,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        hasLiveFix
                            ? LucideIcons.circleCheck
                            : LucideIcons.mapPin,
                        size: 16,
                        color: hasLiveFix ? tokens.success : primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hasLiveFix
                              ? (_capturedLocation!.isApproximate
                                  ? 'Localização capturada (${_capturedLocation!.accuracyLabel})'
                                  : 'Localização em tempo real confirmada (${_capturedLocation!.accuracyLabel})')
                              : 'Marcador ajustado manualmente no mapa',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(
                                color: hasLiveFix ? tokens.success : primary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        Text(
                          'Coordenadas: ${_selectedPoint.latitude.toStringAsFixed(6)}, ${_selectedPoint.longitude.toStringAsFixed(6)}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.tabular
                              .copyWith(color: tokens.textPrimary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (_nearbyMatches.isNotEmpty) ...[
          const SizedBox(height: 8),
          AppCard(
            backgroundColor: tokens.warningBg,
            borderColor: tokens.warning.withValues(alpha: 0.35),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Icon(LucideIcons.layers, size: 16, color: tokens.warning),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Já existe parecido aqui: ${_nearbyMatches.first.protocol}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: tokens.warning,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(64, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onPressed: () async {
                    final match = _nearbyMatches.first;
                    await ref
                        .read(zelaRepositoryProvider)
                        .toggleSupport(match.id);
                    if (!context.mounted) return;
                    ref.read(dataRevisionProvider.notifier).bump();
                    unawaited(HapticFeedback.mediumImpact());
                    context.go('/occurrences/${match.id}');
                  },
                  child: const Text('Apoiar'),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
        Form(
          key: _step2FormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                key: ValueKey('nb-$_selectedNeighborhoodId'),
                initialValue: _selectedNeighborhoodId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Bairro',
                  prefixIcon: Icon(LucideIcons.mapPin, size: 18),
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                items: neighborhoods
                    .map(
                      (nb) => DropdownMenuItem(
                        value: nb.id,
                        child: Text(
                          '${nb.name} (${nb.zone})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (v) async {
                  if (v == null) return;
                  final nb = neighborhoods.firstWhere((n) => n.id == v);
                  setState(() {
                    _selectedNeighborhoodId = v;
                    _selectedPoint = LatLng(nb.lat, nb.lng);
                    _capturedLocation = null;
                    _manualPinAdjusted = false;
                    _mapZoom = 14.2;
                  });
                  await _checkNearbyDuplicates();
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _addressCtrl,
                focusNode: _addressFocusNode,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Endereço ou rua aproximada *',
                  hintText: 'Ex.: Av. Cardoso Moreira, próximo ao nº 310',
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                validator: (v) {
                  if (v == null || v.trim().length < 5) {
                    return 'Informe o endereço ou ponto de referência para localizar o local.';
                  }
                  return null;
                },
              ),
              if (_addressCtrl.text.trim().isEmpty) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ActionChip(
                    avatar: Icon(
                      LucideIcons.mapPin,
                      size: 14,
                      color: primary,
                    ),
                    label: Text(
                      'Preencher com bairro ${neighborhoods.firstWhere((n) => n.id == _selectedNeighborhoodId, orElse: () => neighborhoods.first).name}',
                    ),
                    onPressed: () {
                      unawaited(HapticFeedback.selectionClick());
                      final nb = neighborhoods.firstWhere(
                        (n) => n.id == _selectedNeighborhoodId,
                        orElse: () => neighborhoods.first,
                      );
                      setState(() {
                        _addressCtrl.text =
                            'Região do bairro ${nb.name}, Itaperuna';
                      });
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStepDetails(
    BuildContext context,
    AppBrandTokens tokens,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Quer acrescentar detalhes?',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Opcional — toque nas sugestões rápidas ou escreva livremente.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        Text(
          'Sugestões rápidas:',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final hint in _quickHintsForCategory(_activeCategory.id))
              ActionChip(
                label: Text(hint),
                onPressed: () => _appendQuickHint(hint),
              ),
          ],
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _descriptionCtrl,
          maxLines: 3,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Descrição do problema',
            hintText:
                'Toque nas sugestões acima ou descreva o que está acontecendo.',
          ),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: _referenceCtrl,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Ponto de referência (opcional)',
            hintText: 'Ex.: Em frente à escola municipal',
            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: _titleCtrl,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'Título resumido (opcional)',
            hintText: 'Ex.: Buraco próximo ao cruzamento',
            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildStepReview(
    BuildContext context,
    AppBrandTokens tokens,
    List<Neighborhood> neighborhoods,
  ) {
    final cat = _activeCategory;
    final nb = neighborhoods.firstWhere(
      (n) => n.id == _selectedNeighborhoodId,
      orElse: () => neighborhoods.first,
    );
    final sub = cat.subcategories.cast<OccurrenceSubcategory?>().firstWhere(
          (s) => s?.id == _selectedSubcategoryId,
          orElse: () => null,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Revise antes de enviar',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Seu nome e telefone nunca são exibidos no mapa público.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        AppCard(
          elevated: true,
          radius: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: tokens.civicTint,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      cat.iconData,
                      size: 20,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cat.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (sub != null)
                          Text(
                            sub.name,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (_attachments.isNotEmpty) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 78,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _attachments.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) => SizedBox(
                      width: 108,
                      child: AppAttachmentPreview(
                        attachment: _attachments[idx],
                        aspectRatio: 1.35,
                        borderRadius: 12,
                        expandable: true,
                      ),
                    ),
                  ),
                ),
              ],
              const Divider(height: 20),
              _ReviewRow(label: 'Bairro', value: nb.name),
              _ReviewRow(
                label: 'Endereço',
                value: _addressCtrl.text.orPlaceholder(),
              ),
              _ReviewRow(
                label: 'Coordenadas',
                value:
                    '${_selectedPoint.latitude.toStringAsFixed(6)}, ${_selectedPoint.longitude.toStringAsFixed(6)}${_capturedLocation != null && !_manualPinAdjusted ? ' (${_capturedLocation!.accuracyLabel})' : ''}',
              ),
              if (_referenceCtrl.text.trim().isNotEmpty)
                _ReviewRow(label: 'Referência', value: _referenceCtrl.text.trim()),
              _ReviewRow(
                label: 'Evidências',
                value: _attachmentsSummary(),
              ),
              if (_descriptionCtrl.text.trim().isNotEmpty)
                _ReviewRow(
                  label: 'Descrição',
                  value: _descriptionCtrl.text.trim(),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        muniDisclaimerBanner(context, tokens),
      ],
    );
  }

  Widget muniDisclaimerBanner(BuildContext context, AppBrandTokens tokens) {
    final muni = ref.watch(activeMunicipalityProvider).asData?.value;
    if (muni == null) return const SizedBox.shrink();
    return InstitutionalBanner(municipality: muni);
  }

  Widget _buildSuccessScreen(BuildContext context, Occurrence created) {
    final tokens = context.tokens;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AppCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CristoEmblemIllustration(size: 112),
                    const SizedBox(height: 14),
                    Text(
                      created.pendingSync
                          ? 'Registro salvo na fila offline'
                          : 'Ocorrência registrada!',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      created.pendingSync
                          ? 'Sem conexão no momento. Assim que a internet retornar, o envio será confirmado automaticamente.'
                          : 'Guarde o protocolo abaixo para acompanhar cada atualização.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.civicTint,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: tokens.civicBorder),
                      ),
                      child: SelectableText(
                        created.protocol,
                        style: Theme.of(context).textTheme.headlineMedium?.tabular.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: created.protocol),
                        );
                        if (!context.mounted) return;
                        await HapticFeedback.lightImpact();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Protocolo ${created.protocol} copiado!',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(LucideIcons.copy, size: 15),
                      label: const Text('Copiar protocolo'),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () =>
                            context.go('/occurrences/${created.id}'),
                        child: const Text('Acompanhar protocolo'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () => context.go('/home'),
                        child: const Text('Voltar para o início'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TourStepperBar extends StatelessWidget {
  const _TourStepperBar({
    required this.currentStep,
    required this.onSelectCompletedStep,
  });

  final int currentStep;
  final ValueChanged<int> onSelectCompletedStep;

  static const List<String> _stepTitles = [
    'Categoria',
    'Fotos e vídeo',
    'Localização',
    'Detalhes',
    'Confirmação',
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    final currentTitle = _stepTitles[currentStep.clamp(0, _stepTitles.length - 1)];

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        border: Border(bottom: BorderSide(color: tokens.borderSubtle)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              for (var i = 0; i < _stepTitles.length; i++)
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final reached = i <= currentStep;
                      final completed = i < currentStep;
                      final isCurrent = i == currentStep;
                      final node = SizedBox(
                        height: 48,
                        child: Row(
                          children: [
                            Expanded(
                              child: i > 0
                                  ? AnimatedContainer(
                                      duration: MediaQuery.disableAnimationsOf(
                                              context)
                                          ? Duration.zero
                                          : const Duration(milliseconds: 200),
                                      height: 2.5,
                                      color: reached
                                          ? primary
                                          : tokens.borderSubtle,
                                    )
                                  : const SizedBox.shrink(),
                            ),
                            AnimatedContainer(
                              duration:
                                  MediaQuery.disableAnimationsOf(context)
                                      ? Duration.zero
                                      : const Duration(milliseconds: 200),
                              width: isCurrent ? 28 : 24,
                              height: isCurrent ? 28 : 24,
                              decoration: BoxDecoration(
                                color: reached ? primary : tokens.surfaceMuted,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: reached
                                      ? primary
                                      : tokens.borderSubtle,
                                  width: isCurrent ? 2.0 : 1.3,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: completed
                                  ? Icon(
                                      LucideIcons.check,
                                      size: 13,
                                      color: onPrimary,
                                    )
                                  : Text(
                                      '${i + 1}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            color: reached
                                                ? onPrimary
                                                : tokens.textSecondary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                            ),
                            Expanded(
                              child: i < _stepTitles.length - 1
                                  ? AnimatedContainer(
                                      duration: MediaQuery.disableAnimationsOf(
                                              context)
                                          ? Duration.zero
                                          : const Duration(milliseconds: 200),
                                      height: 2.5,
                                      color: i < currentStep
                                          ? primary
                                          : tokens.borderSubtle,
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      );

                      if (!completed) {
                        return ExcludeSemantics(child: node);
                      }

                      return Semantics(
                        button: true,
                        label:
                            'Voltar para etapa ${i + 1}: ${_stepTitles[i]}',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => onSelectCompletedStep(i),
                          child: ExcludeSemantics(child: node),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Passo ${currentStep + 1} de ${_stepTitles.length} · $currentTitle',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: tokens.primarySoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${((currentStep + 1) * 20)}%',
                  style: Theme.of(context).textTheme.labelSmall?.tabular.copyWith(
                        color: primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MediaCaptureQuadrant extends StatelessWidget {
  const _MediaCaptureQuadrant({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.semanticLabel,
    required this.onTap,
    this.isCompleted = false,
    this.minHeight = 116,
    this.badgeText,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accentColor;
  final String semanticLabel;
  final VoidCallback onTap;
  final bool isCompleted;
  final double minHeight;
  final String? badgeText;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final bgColor = isCompleted ? tokens.successBg : tokens.civicTint;
    final borderColor = isCompleted
        ? tokens.success.withValues(alpha: 0.45)
        : tokens.civicBorder;

    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: BoxConstraints(minHeight: minHeight),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: borderColor,
                width: isCompleted ? 1.8 : 1.3,
              ),
            ),
            child: ExcludeSemantics(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: tokens.surfaceElevated,
                      shape: BoxShape.circle,
                      border: Border.all(color: tokens.borderSubtle),
                    ),
                    child: Icon(icon, size: 20, color: accentColor),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                  ),
                  if (badgeText != null) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.surfaceElevated,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: borderColor),
                      ),
                      child: Text(
                        badgeText!,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: isCompleted ? tokens.success : accentColor,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.tokens.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
