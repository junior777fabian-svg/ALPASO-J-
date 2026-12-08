import 'package:alpaso/app/theme/app_colors.dart';
import 'package:alpaso/app/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Una reserva como un pase: arriba el hostal, una línea troquelada con dos
/// muescas, y abajo los datos para presentar en recepción (parte 9A).
class TicketCard extends StatelessWidget {
  const TicketCard({
    required this.top,
    required this.bottom,
    this.onTap,
    this.highlight = false,
    super.key,
  });

  final Widget top;
  final Widget bottom;
  final VoidCallback? onTap;

  /// Borde dorado: la reserva que está por usarse.
  final bool highlight;

  static const _notch = 11.0;

  @override
  Widget build(BuildContext context) {
    final background = Theme.of(context).scaffoldBackgroundColor;
    final edge = highlight
        ? AppColors.gold.withValues(alpha: 0.55)
        : AppColors.border;
    return Material(
      color: AppColors.charcoalLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        side: BorderSide(color: edge),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            top,
            SizedBox(
              height: _notch * 2,
              child: CustomPaint(
                painter: _Perforation(
                  background: background,
                  edge: edge,
                  radius: _notch,
                ),
              ),
            ),
            bottom,
          ],
        ),
      ),
    );
  }
}

class _Perforation extends CustomPainter {
  const _Perforation({
    required this.background,
    required this.edge,
    required this.radius,
  });

  final Color background;
  final Color edge;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final fill = Paint()..color = background;
    final stroke = Paint()
      ..color = edge
      ..style = PaintingStyle.stroke;
    for (final x in [0.0, size.width]) {
      canvas
        ..drawCircle(Offset(x, y), radius, fill)
        ..drawCircle(Offset(x, y), radius, stroke);
    }
    final dash = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    const length = 6.0;
    const gap = 6.0;
    for (var x = radius + 8; x < size.width - radius - 8; x += length + gap) {
      canvas.drawLine(Offset(x, y), Offset(x + length, y), dash);
    }
  }

  @override
  bool shouldRepaint(_Perforation old) =>
      old.background != background || old.edge != edge;
}
