import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Evita exibir `"null"` ou strings vazias na interface do usuário.
extension SafeDisplayStringX on String? {
  String orPlaceholder([String fallback = '—']) {
    final trimmed = this?.trim();
    if (trimmed == null ||
        trimmed.isEmpty ||
        trimmed.toLowerCase() == 'null') {
      return fallback;
    }
    return trimmed;
  }
}

/// Formatadores centralizados em PT-BR para números, datas, telefones e distâncias.
abstract final class AppFormatters {
  static final NumberFormat _intPtBr = NumberFormat.decimalPattern('pt_BR');
  static final NumberFormat _decimalPtBr = NumberFormat('#,##0.0', 'pt_BR');
  static final DateFormat _dateShort = DateFormat('dd/MM/yyyy', 'pt_BR');
  static final DateFormat _dateTimePtBr =
      DateFormat("dd 'de' MMM, HH:mm", 'pt_BR');
  static final DateFormat _fullDateTimePtBr =
      DateFormat('dd/MM/yyyy HH:mm', 'pt_BR');

  static String integer(num value) => _intPtBr.format(value);
  static String decimal(num value) => _decimalPtBr.format(value);
  static String shortDate(DateTime dt) => _dateShort.format(dt.toLocal());
  static String dateTime(DateTime dt) => _dateTimePtBr.format(dt.toLocal());
  static String fullDateTime(DateTime dt) =>
      _fullDateTimePtBr.format(dt.toLocal());

  /// Formato compacto tabular (ex: "01/12/2026 · 09:24").
  static String dotDateTime(DateTime dt) {
    final local = dt.toLocal();
    return '${_dateShort.format(local)} · ${DateFormat('HH:mm', 'pt_BR').format(local)}';
  }

  /// Idade relativa amigável em PT-BR (ex: "há 2h", "há 3d").
  static String relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 2) return 'agora';
    if (diff.inMinutes < 60) return 'há ${diff.inMinutes}min';
    if (diff.inHours < 24) return 'há ${diff.inHours}h';
    if (diff.inDays < 30) return 'há ${diff.inDays}d';
    return _dateShort.format(dt.toLocal());
  }

  /// Atualização amigável para detalhes (ex: "Hoje · 10:15" ou "01/12/2026 · 09:24").
  static String smartUpdatedAt(DateTime dt) {
    final local = dt.toLocal();
    final now = DateTime.now();
    final hm = DateFormat('HH:mm', 'pt_BR').format(local);
    if (local.year == now.year &&
        local.month == now.month &&
        local.day == now.day) {
      return 'Hoje · $hm';
    }
    return '${_dateShort.format(local)} · $hm';
  }

  /// Formata telefone brasileiro para exibição legível `(22) 99999-9999`.
  static String formatPhoneBr(String? raw) {
    final digits = (raw ?? '').replaceAll(RegExp(r'\D'), '');
    final local = digits.startsWith('55') && digits.length >= 12
        ? digits.substring(2)
        : digits;
    if (local.length == 11) {
      return '(${local.substring(0, 2)}) ${local.substring(2, 7)}-${local.substring(7)}';
    }
    if (local.length == 10) {
      return '(${local.substring(0, 2)}) ${local.substring(2, 6)}-${local.substring(6)}';
    }
    return raw.orPlaceholder();
  }

  /// Calcula distância aproximada em metros usando fórmula de Haversine.
  static double distanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadiusMeters = 6371000.0;
    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(lat1)) *
            math.cos(_toRadians(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusMeters * c;
  }

  static String distanceLabel(double meters) {
    if (meters < 1000) {
      return '${integer(meters.round())} m';
    }
    return '${_decimalPtBr.format(meters / 1000)} km';
  }

  /// Anonimiza coordenada para exibição no mapa público (~110m de granularidade).
  static (double lat, double lng) anonymizeCoordinate(double lat, double lng) {
    return (
      double.parse(lat.toStringAsFixed(3)),
      double.parse(lng.toStringAsFixed(3)),
    );
  }

  static double _toRadians(double deg) => deg * (math.pi / 180.0);
}

/// Máscara de telefone brasileiro que também remove automaticamente `+55` colado/autofill.
class PhoneBrInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('55') && digits.length > 11) {
      digits = digits.substring(2);
    }
    if (digits.length > 11) {
      digits = digits.substring(0, 11);
    }

    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i == 0) buffer.write('(');
      if (i == 2) buffer.write(') ');
      if (digits.length > 10 && i == 7) buffer.write('-');
      if (digits.length <= 10 && i == 6) buffer.write('-');
      buffer.write(digits[i]);
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Calcula o padding inferior real para listas deslizarem sob a barra do sistema.
EdgeInsets edgeToEdgeScrollPadding(
  BuildContext context, {
  double horizontal = 16,
  double top = 16,
  double extraBottom = 24,
}) {
  return EdgeInsets.only(
    left: horizontal,
    right: horizontal,
    top: top,
    bottom: MediaQuery.viewPaddingOf(context).bottom + extraBottom,
  );
}

/// Clamp seguro da escala de texto do sistema (suporta até 200% WCAG 1.4.4).
Widget applySafeTextScaler(BuildContext context, Widget? child) {
  final clamped = MediaQuery.textScalerOf(context).clamp(
    minScaleFactor: 0.90,
    maxScaleFactor: 2.0,
  );
  return MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: clamped),
    child: child ?? const SizedBox.shrink(),
  );
}
