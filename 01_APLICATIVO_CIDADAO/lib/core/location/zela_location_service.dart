import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:zela_core/zela_core.dart';

/// Resultado estruturado da captura de geolocalização em tempo real.
enum ZelaLocationErrorCode {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  unavailable,
  timeout,
}

class CapturedLocation {
  const CapturedLocation({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.timestamp,
    required this.formattedAddress,
    this.resolvedNeighborhoodId,
    this.resolvedNeighborhoodName,
    this.isApproximate = false,
    this.isCachedFallback = false,
    this.fromLiveGeocoding = false,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final DateTime timestamp;
  final String formattedAddress;
  final String? resolvedNeighborhoodId;
  final String? resolvedNeighborhoodName;
  final bool isApproximate;
  final bool isCachedFallback;
  final bool fromLiveGeocoding;

  String get coordinatesLabel =>
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';

  String get accuracyLabel {
    final meters = accuracyMeters.isFinite && accuracyMeters > 0
        ? accuracyMeters.round()
        : 0;
    if (meters == 0) return 'GPS ativo';
    return '±$meters m';
  }
}

sealed class ZelaLocationOutcome {
  const ZelaLocationOutcome();
}

final class ZelaLocationSuccess extends ZelaLocationOutcome {
  const ZelaLocationSuccess(this.location);
  final CapturedLocation location;
}

final class ZelaLocationFailure extends ZelaLocationOutcome {
  const ZelaLocationFailure({
    required this.code,
    required this.message,
  });

  final ZelaLocationErrorCode code;
  final String message;
}

/// Serviço injetável de geolocalização precisa (Web + Android + iOS) e
/// geocodificação reversa em tempo real para preencher rua, bairro e coordenadas.
abstract interface class ZelaLocationService {
  Future<ZelaLocationOutcome> captureCurrentLocation({
    required List<Neighborhood> neighborhoods,
  });

  Future<bool> openDeviceLocationSettings();
  Future<bool> openDeviceAppSettings();
}

final zelaLocationServiceProvider = Provider<ZelaLocationService>((ref) {
  return LiveZelaLocationService();
});

class LiveZelaLocationService implements ZelaLocationService {
  LiveZelaLocationService({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;

  @override
  Future<bool> openDeviceLocationSettings() async {
    if (kIsWeb) return false;
    try {
      return await Geolocator.openLocationSettings();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> openDeviceAppSettings() async {
    if (kIsWeb) return false;
    try {
      return await Geolocator.openAppSettings();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<ZelaLocationOutcome> captureCurrentLocation({
    required List<Neighborhood> neighborhoods,
  }) async {
    final acquisition = kIsWeb
        ? await _acquireWebPosition()
        : await _acquireMobilePosition();

    switch (acquisition) {
      case _RawPositionFailure(:final failure):
        return failure;
      case _RawPositionSuccess(
          :final position,
          :final isNetworkFallback,
          :final isCachedFallback,
        ):
        final geocoded = await resolveAddressAndNeighborhood(
          latitude: position.latitude,
          longitude: position.longitude,
          neighborhoods: neighborhoods,
          httpClient: _httpClient,
        );
        final isApprox = isNetworkFallback || position.accuracy > 80;
        return ZelaLocationSuccess(
          CapturedLocation(
            latitude: position.latitude,
            longitude: position.longitude,
            accuracyMeters: position.accuracy,
            timestamp: position.timestamp,
            formattedAddress: geocoded.formattedAddress,
            resolvedNeighborhoodId: geocoded.neighborhoodId,
            resolvedNeighborhoodName: geocoded.neighborhoodName,
            isApproximate: isApprox,
            isCachedFallback: isCachedFallback,
            fromLiveGeocoding: geocoded.fromLiveGeocoding,
          ),
        );
    }
  }

  Future<_RawPositionResult> _acquireWebPosition() async {
    LocationPermission initialPermission;
    try {
      initialPermission = await Geolocator.checkPermission();
    } catch (_) {
      initialPermission = LocationPermission.unableToDetermine;
    }

    // No navegador, chamamos getCurrentPosition diretamente com maximumAge = 0:
    // isso dispara o prompt nativo do browser na hora (sem o bug do
    // geolocator_web.requestPermission que converte erros de sinal em
    // deniedForever) e preserva a exceção real retornada pelo navegador.
    final awaitingPrompt = initialPermission == LocationPermission.denied ||
        initialPermission == LocationPermission.unableToDetermine;
    final firstTimeout =
        awaitingPrompt ? const Duration(seconds: 22) : const Duration(seconds: 10);

    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: WebSettings(
          accuracy: LocationAccuracy.best,
          maximumAge: Duration.zero,
        ),
      ).timeout(firstTimeout);
      return _RawPositionSuccess(pos);
    } on PermissionDeniedException {
      final permanentlyBlocked =
          initialPermission == LocationPermission.deniedForever;
      return _RawPositionFailure(
        ZelaLocationFailure(
          code: permanentlyBlocked
              ? ZelaLocationErrorCode.permissionDeniedForever
              : ZelaLocationErrorCode.permissionDenied,
          message: permanentlyBlocked
              ? 'O acesso à localização está bloqueado no navegador. Toque no ícone ao lado do endereço do site e habilite Localização.'
              : 'Permissão de localização recusada. Aceite a solicitação do navegador para registrar exatamente onde você está.',
        ),
      );
    } on LocationServiceDisabledException {
      return const _RawPositionFailure(
        ZelaLocationFailure(
          code: ZelaLocationErrorCode.serviceDisabled,
          message:
              'A localização do dispositivo está desativada. Ative o GPS do aparelho/navegador e tente novamente.',
        ),
      );
    } on TimeoutException {
      return _acquireWebBalancedFallback(
        initialPermission: initialPermission,
        timedOut: true,
      );
    } on PositionUpdateException {
      return _acquireWebBalancedFallback(
        initialPermission: initialPermission,
        timedOut: false,
      );
    } catch (_) {
      return _acquireWebBalancedFallback(
        initialPermission: initialPermission,
        timedOut: false,
      );
    }
  }

  Future<_RawPositionResult> _acquireWebBalancedFallback({
    required LocationPermission initialPermission,
    required bool timedOut,
  }) async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: WebSettings(
          accuracy: LocationAccuracy.medium,
          maximumAge: const Duration(seconds: 20),
        ),
      ).timeout(const Duration(seconds: 8));
      return _RawPositionSuccess(pos, isNetworkFallback: true);
    } on PermissionDeniedException {
      final permanentlyBlocked =
          initialPermission == LocationPermission.deniedForever;
      return _RawPositionFailure(
        ZelaLocationFailure(
          code: permanentlyBlocked
              ? ZelaLocationErrorCode.permissionDeniedForever
              : ZelaLocationErrorCode.permissionDenied,
          message:
              'Permissão de localização bloqueada no navegador. Libere nas configurações do site e tente novamente.',
        ),
      );
    } catch (_) {
      return _RawPositionFailure(
        ZelaLocationFailure(
          code: timedOut
              ? ZelaLocationErrorCode.timeout
              : ZelaLocationErrorCode.unavailable,
          message: timedOut
              ? 'O sinal de localização demorou para responder neste navegador. Verifique o GPS e tente novamente.'
              : 'Este navegador ou dispositivo não forneceu coordenadas agora. Você pode tocar no mapa para marcar o local exato.',
        ),
      );
    }
  }

  Future<_RawPositionResult> _acquireMobilePosition() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const _RawPositionFailure(
          ZelaLocationFailure(
            code: ZelaLocationErrorCode.serviceDisabled,
            message:
                'O GPS do aparelho está desativado. Ative a localização para marcar exatamente onde você está.',
          ),
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return const _RawPositionFailure(
          ZelaLocationFailure(
            code: ZelaLocationErrorCode.permissionDenied,
            message:
                'Permissão de localização recusada. Autorize o acesso para preencher sua localização exata.',
          ),
        );
      }
      if (permission == LocationPermission.deniedForever) {
        return const _RawPositionFailure(
          ZelaLocationFailure(
            code: ZelaLocationErrorCode.permissionDeniedForever,
            message:
                'O acesso à localização foi bloqueado nas configurações do aparelho. Libere a permissão para usar o GPS automático.',
          ),
        );
      }

      final LocationSettings highSettings =
          defaultTargetPlatform == TargetPlatform.android
              ? AndroidSettings(
                  accuracy: LocationAccuracy.bestForNavigation,
                  timeLimit: const Duration(seconds: 12),
                )
              : AppleSettings(
                  accuracy: LocationAccuracy.bestForNavigation,
                  timeLimit: const Duration(seconds: 12),
                );

      try {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: highSettings,
        );
        return _RawPositionSuccess(pos);
      } catch (_) {
        try {
          final balancedPos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 8),
            ),
          );
          return _RawPositionSuccess(balancedPos, isNetworkFallback: true);
        } catch (_) {
          final lastKnown = await Geolocator.getLastKnownPosition();
          if (lastKnown != null) {
            return _RawPositionSuccess(
              lastKnown,
              isNetworkFallback: true,
              isCachedFallback: true,
            );
          }
          return const _RawPositionFailure(
            ZelaLocationFailure(
              code: ZelaLocationErrorCode.unavailable,
              message:
                  'Não foi possível captar sinal GPS agora. Confira se está em área aberta ou marque diretamente no mapa.',
            ),
          );
        }
      }
    } on PermissionDeniedException {
      return const _RawPositionFailure(
        ZelaLocationFailure(
          code: ZelaLocationErrorCode.permissionDenied,
          message:
              'Permissão de localização recusada. Autorize o acesso para obter o ponto exato.',
        ),
      );
    } on LocationServiceDisabledException {
      return const _RawPositionFailure(
        ZelaLocationFailure(
          code: ZelaLocationErrorCode.serviceDisabled,
          message:
              'O GPS do aparelho está desativado. Ative a localização e tente novamente.',
        ),
      );
    } catch (_) {
      return const _RawPositionFailure(
        ZelaLocationFailure(
          code: ZelaLocationErrorCode.unavailable,
          message:
              'Não foi possível obter a localização agora; ajuste o pino manualmente no mapa.',
        ),
      );
    }
  }
}

sealed class _RawPositionResult {
  const _RawPositionResult();
}

final class _RawPositionSuccess extends _RawPositionResult {
  const _RawPositionSuccess(
    this.position, {
    this.isNetworkFallback = false,
    this.isCachedFallback = false,
  });

  final Position position;
  final bool isNetworkFallback;
  final bool isCachedFallback;
}

final class _RawPositionFailure extends _RawPositionResult {
  const _RawPositionFailure(this.failure);
  final ZelaLocationFailure failure;
}

class ReverseGeocodedPlace {
  const ReverseGeocodedPlace({
    required this.formattedAddress,
    this.neighborhoodId,
    this.neighborhoodName,
    this.fromLiveGeocoding = false,
  });

  final String formattedAddress;
  final String? neighborhoodId;
  final String? neighborhoodName;
  final bool fromLiveGeocoding;
}

/// Resolve endereço real (rua, número, bairro, município) via geocodificação
/// reversa e identifica o bairro mais próximo na base do município.
Future<ReverseGeocodedPlace> resolveAddressAndNeighborhood({
  required double latitude,
  required double longitude,
  required List<Neighborhood> neighborhoods,
  http.Client? httpClient,
}) async {
  const distanceCalc = Distance();
  Neighborhood? nearestNb;
  var nearestDistMeters = double.infinity;
  for (final nb in neighborhoods) {
    final dist = distanceCalc.as(
      LengthUnit.Meter,
      LatLng(latitude, longitude),
      LatLng(nb.lat, nb.lng),
    );
    if (dist < nearestDistMeters) {
      nearestDistMeters = dist;
      nearestNb = nb;
    }
  }

  if (ZelaMapRuntimeConfig.enableNetworkTiles) {
    final client = httpClient ?? http.Client();
    final shouldCloseClient = httpClient == null;
    try {
      final nominatim = await _queryNominatim(
        client: client,
        latitude: latitude,
        longitude: longitude,
        neighborhoods: neighborhoods,
        nearestNb: nearestNb,
      );
      if (nominatim != null) return nominatim;

      final bigDataCloud = await _queryBigDataCloud(
        client: client,
        latitude: latitude,
        longitude: longitude,
        neighborhoods: neighborhoods,
        nearestNb: nearestNb,
      );
      if (bigDataCloud != null) return bigDataCloud;
    } finally {
      if (shouldCloseClient) {
        client.close();
      }
    }
  }

  final fallbackNb = nearestNb;
  final fallbackAddress = fallbackNb != null && nearestDistMeters <= 25000
      ? 'Ponto GPS (${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}) — ${fallbackNb.name}'
      : 'Localização GPS: ${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';

  return ReverseGeocodedPlace(
    formattedAddress: fallbackAddress,
    neighborhoodId: fallbackNb?.id,
    neighborhoodName: fallbackNb?.name,
    fromLiveGeocoding: false,
  );
}

Future<ReverseGeocodedPlace?> _queryNominatim({
  required http.Client client,
  required double latitude,
  required double longitude,
  required List<Neighborhood> neighborhoods,
  required Neighborhood? nearestNb,
}) async {
  try {
    final uri = Uri.https(
      'nominatim.openstreetmap.org',
      '/reverse',
      <String, String>{
        'format': 'jsonv2',
        'lat': latitude.toStringAsFixed(6),
        'lon': longitude.toStringAsFixed(6),
        'zoom': '18',
        'addressdetails': '1',
        'accept-language': 'pt-BR',
      },
    );
    final headers = <String, String>{
      'Accept': 'application/json',
      if (!kIsWeb) 'User-Agent': 'ZelaCidadeApp/1.0',
    };
    final resp =
        await client.get(uri, headers: headers).timeout(const Duration(seconds: 5));
    if (resp.statusCode != 200) return null;

    final body = jsonDecode(resp.body);
    if (body is! Map<String, dynamic>) return null;

    final addr = body['address'];
    String? road;
    String? houseNumber;
    String? suburb;
    String? city;

    if (addr is Map<String, dynamic>) {
      road = _firstNonEmpty(addr, const [
        'road',
        'pedestrian',
        'residential',
        'footway',
        'cycleway',
        'path',
        'square',
      ]);
      houseNumber = _firstNonEmpty(addr, const ['house_number']);
      suburb = _firstNonEmpty(addr, const [
        'suburb',
        'neighbourhood',
        'quarter',
        'city_district',
        'village',
      ]);
      city = _firstNonEmpty(addr, const [
        'city',
        'town',
        'municipality',
        'county',
      ]);
    }

    final displayName = body['display_name']?.toString().trim();
    final streetPart = [
      if (road != null)
        houseNumber != null ? '$road, nº $houseNumber' : road,
      ?suburb,
      if (city != null && road == null) city,
      if (city != null && road != null && suburb == null) city,
    ].join(' — ');

    final formatted = streetPart.isNotEmpty
        ? streetPart
        : (displayName != null && displayName.isNotEmpty)
            ? displayName.split(',').take(3).map((e) => e.trim()).join(', ')
            : '';

    if (formatted.isEmpty) return null;

    final matchedNb = _matchNeighborhoodByName(suburb, neighborhoods) ?? nearestNb;
    return ReverseGeocodedPlace(
      formattedAddress: formatted,
      neighborhoodId: matchedNb?.id,
      neighborhoodName: suburb ?? matchedNb?.name,
      fromLiveGeocoding: true,
    );
  } catch (_) {
    return null;
  }
}

Future<ReverseGeocodedPlace?> _queryBigDataCloud({
  required http.Client client,
  required double latitude,
  required double longitude,
  required List<Neighborhood> neighborhoods,
  required Neighborhood? nearestNb,
}) async {
  try {
    final uri = Uri.https(
      'api.bigdatacloud.net',
      '/data/reverse-geocode-client',
      <String, String>{
        'latitude': latitude.toStringAsFixed(6),
        'longitude': longitude.toStringAsFixed(6),
        'localityLanguage': 'pt',
      },
    );
    final resp = await client.get(uri).timeout(const Duration(seconds: 4));
    if (resp.statusCode != 200) return null;

    final body = jsonDecode(resp.body);
    if (body is! Map<String, dynamic>) return null;

    final locality = body['locality']?.toString().trim();
    final city = body['city']?.toString().trim();
    final state = body['principalSubdivision']?.toString().trim();

    final parts = <String>[
      if (locality != null && locality.isNotEmpty) locality,
      if (city != null && city.isNotEmpty && city != locality) city,
      if (state != null && state.isNotEmpty && (city == null || city.isEmpty))
        state,
    ];
    if (parts.isEmpty) return null;

    final matchedNb =
        _matchNeighborhoodByName(locality, neighborhoods) ?? nearestNb;
    return ReverseGeocodedPlace(
      formattedAddress:
          '${parts.join(', ')} (${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)})',
      neighborhoodId: matchedNb?.id,
      neighborhoodName: locality ?? matchedNb?.name,
      fromLiveGeocoding: true,
    );
  } catch (_) {
    return null;
  }
}

String? _firstNonEmpty(Map<String, dynamic> map, List<String> keys) {
  for (final k in keys) {
    final v = map[k]?.toString().trim();
    if (v != null && v.isNotEmpty) return v;
  }
  return null;
}

Neighborhood? _matchNeighborhoodByName(
  String? suburb,
  List<Neighborhood> neighborhoods,
) {
  if (suburb == null || suburb.trim().isEmpty) return null;
  final foldedTarget = _foldPtBr(suburb);
  for (final nb in neighborhoods) {
    final foldedNb = _foldPtBr(nb.name);
    if (foldedNb == foldedTarget ||
        foldedTarget.contains(foldedNb) ||
        foldedNb.contains(foldedTarget)) {
      return nb;
    }
  }
  return null;
}

String _foldPtBr(String input) {
  const from = 'áàâãäéèêëíìîïóòôõöúùûüç';
  const to = 'aaaaaeeeeiiiiooooouuuuc';
  final lower = input.toLowerCase().trim();
  final buffer = StringBuffer();
  for (var i = 0; i < lower.length; i++) {
    final ch = lower[i];
    final idx = from.indexOf(ch);
    buffer.write(idx >= 0 ? to[idx] : ch);
  }
  return buffer.toString();
}
