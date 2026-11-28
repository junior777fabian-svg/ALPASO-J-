import 'package:alpaso/features/business/presentation/qr_scan_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Lee el QR de una reserva con la cámara. Las pruebas usan una versión
/// falsa.
abstract interface class QrScanner {
  /// Si este teléfono puede leer códigos con la cámara.
  bool get isSupported;

  /// El texto del primer código leído, o nulo si se canceló.
  Future<String?> scan(BuildContext context);
}

class CameraQrScanner implements QrScanner {
  @override
  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<String?> scan(BuildContext context) => Navigator.of(context)
      .push<String>(MaterialPageRoute(builder: (_) => const QrScanScreen()));
}

final qrScannerProvider = Provider<QrScanner>((ref) => CameraQrScanner());

/// El código de reserva dentro de un QR de Al Paso ("ALPASO:K7X9QA"), o
/// nulo si el QR no es de una reserva.
String? bookingCodeFromQr(String raw) {
  final match = RegExp(r'^ALPASO:([A-Z0-9]{4,12})$')
      .firstMatch(raw.trim().toUpperCase());
  return match?.group(1);
}
