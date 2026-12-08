import 'dart:ui' as ui;

import 'package:alpaso/app/theme/app_colors.dart';
import 'package:alpaso/design/motion/motion.dart';
import 'package:material_ui/material_ui.dart';

/// La cama de líneas doradas del ícono (elegida por el dueño, parte 7D).
/// Con [animate], se dibuja trazo a trazo, como un letrero de neón que se
/// enciende.
class BrandMark extends StatefulWidget {
  const BrandMark({this.size = 96, this.animate = true, super.key});

  final double size;
  final bool animate;

  /// Mismos trazos que `docs/marca/icono-completo.svg`, en su escala.
  static final List<ui.Path> strokes = [
    ui.Path()
      ..moveTo(285, 500)
      ..lineTo(285, 385)
      ..quadraticBezierTo(285, 340, 330, 340)
      ..lineTo(700, 340)
      ..quadraticBezierTo(745, 340, 745, 385)
      ..lineTo(745, 500),
    ui.Path()
      ..moveTo(335, 505)
      ..lineTo(335, 448)
      ..quadraticBezierTo(335, 420, 363, 420)
      ..lineTo(462, 420)
      ..quadraticBezierTo(490, 420, 490, 448)
      ..lineTo(490, 505),
    ui.Path()
      ..moveTo(534, 505)
      ..lineTo(534, 448)
      ..quadraticBezierTo(534, 420, 562, 420)
      ..lineTo(661, 420)
      ..quadraticBezierTo(689, 420, 689, 448)
      ..lineTo(689, 505),
    ui.Path()
      ..moveTo(250, 690)
      ..lineTo(250, 560)
      ..quadraticBezierTo(250, 520, 290, 520)
      ..lineTo(734, 520)
      ..quadraticBezierTo(774, 520, 774, 560)
      ..lineTo(774, 690),
    ui.Path()
      ..moveTo(250, 585)
      ..lineTo(774, 585),
    ui.Path()
      ..moveTo(250, 650)
      ..lineTo(774, 650),
  ];

  @override
  State<BrandMark> createState() => _BrandMarkState();
}

class _BrandMarkState extends State<BrandMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.animate || reduceMotion(context)) {
      _controller.value = 1;
    } else if (_controller.value == 0 && !_controller.isAnimating) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _BedPainter(
              Curves.easeInOutCubic.transform(_controller.value),
            ),
          ),
        ),
      ),
    );
  }
}

class _BedPainter extends CustomPainter {
  const _BedPainter(this.progress);

  final double progress;

  // Caja de los trazos en el dibujo original, con el grosor del trazo.
  static const _box = Rect.fromLTRB(232, 322, 792, 708);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / _box.width;
    canvas
      ..save()
      ..translate(0, (size.height - _box.height * scale) / 2)
      ..scale(scale)
      ..translate(-_box.left, -_box.top);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = ui.Gradient.linear(
        const Offset(240, 330),
        const Offset(790, 700),
        AppColors.goldGradient,
      );

    // Cada trazo empieza un poco después del anterior.
    final strokes = BrandMark.strokes;
    const overlap = 0.55;
    final slot = 1 / (strokes.length * (1 - overlap) + overlap);
    for (var i = 0; i < strokes.length; i++) {
      final start = i * slot * (1 - overlap);
      final local = ((progress - start) / slot).clamp(0.0, 1.0);
      if (local == 0) continue;
      for (final metric in strokes[i].computeMetrics()) {
        canvas.drawPath(metric.extractPath(0, metric.length * local), paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BedPainter old) => old.progress != progress;
}
