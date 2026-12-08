import 'dart:ui';

/// Colores de marca de Al Paso: oro, carbón y perla.
///
/// La app es de noche: un fondo casi negro, superficies que suben de tono
/// por capas y el oro solo para lo que importa (acciones, precios, estado).
abstract final class AppColors {
  static const gold = Color(0xFFC9A84C);
  static const goldLight = Color(0xFFE8C96B);

  /// Oro oscuro, para el final de los degradados y los bordes dorados suaves.
  static const goldDeep = Color(0xFFA9883A);

  static const pearl = Color(0xFFF5F0E8);

  /// Fondo de las pantallas.
  static const charcoal = Color(0xFF111111);

  /// Tarjetas y paneles: un escalón sobre el fondo.
  static const charcoalLight = Color(0xFF1A1A1A);

  /// Lo que va sobre una tarjeta: campos, chips, hojas.
  static const charcoalMid = Color(0xFF242424);

  /// Bordes finos.
  static const border = Color(0xFF2E2E2E);

  /// Texto secundario. Contraste de 7:1 sobre carbón.
  static const muted = Color(0xFFA09F92);

  static const danger = Color(0xFFEF4444);

  /// Estado "listo" o "en curso" (verde menta, legible sobre carbón).
  static const success = Color(0xFF5FD4A4);

  /// Fondo del rótulo DEMO. No se usa para nada más.
  static const demo = Color(0xFFD9480F);

  /// Degradado de las acciones principales y del ícono.
  static const goldGradient = [goldLight, gold];
}
