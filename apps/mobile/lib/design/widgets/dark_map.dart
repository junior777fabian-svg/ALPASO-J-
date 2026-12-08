import 'package:alpaso/app/theme/app_colors.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

/// Fondo del mapa mientras cargan las calles: carbón, no blanco.
const mapBackground = AppColors.charcoal;

/// Calles de OpenStreetMap en modo oscuro, a juego con la app (pedido del
/// dueño). Se invierten los colores de las imágenes del mapa; así no hace
/// falta otro proveedor de mapas.
class DarkTileLayer extends StatelessWidget {
  const DarkTileLayer({super.key});

  @override
  Widget build(BuildContext context) {
    return TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'pe.alpaso.app',
      tileBuilder: darkModeTileBuilder,
    );
  }
}

/// Crédito obligatorio de OpenStreetMap, legible sobre el mapa oscuro.
class DarkMapAttribution extends StatelessWidget {
  const DarkMapAttribution({super.key});

  @override
  Widget build(BuildContext context) {
    return const SimpleAttributionWidget(
      backgroundColor: AppColors.charcoalLight,
      source: Text(
        'OpenStreetMap',
        style: TextStyle(color: AppColors.muted, fontSize: 11),
      ),
    );
  }
}
