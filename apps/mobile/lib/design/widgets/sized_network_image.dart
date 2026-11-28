import 'package:material_ui/material_ui.dart';

/// Píxeles a los que conviene guardar en memoria una foto que se muestra a
/// [logicalWidth] de ancho en esta pantalla.
///
/// Las fotos se suben de hasta 1600 px. Sin esto, cada miniatura de 110
/// ocupaba en memoria la foto completa (unos 7 MB); una lista de 20
/// hostales pasaba de 100 MB en un teléfono económico (parte 7E).
int decodeWidth(BuildContext context, double logicalWidth) =>
    (logicalWidth * MediaQuery.devicePixelRatioOf(context)).ceil();
