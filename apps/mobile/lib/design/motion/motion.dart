import 'package:alpaso/app/theme/app_colors.dart';
import 'package:alpaso/app/theme/app_theme.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Movimientos de la app (parte 9A). Todos son cortos, terminan solos y se
/// apagan cuando el teléfono pide "reducir movimiento".
bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Aparece subiendo un poco y aclarándose. Con [index], cada elemento de una
/// lista llega un instante después del anterior.
class Entrance extends StatefulWidget {
  const Entrance({
    required this.child,
    this.index = 0,
    this.offset = 18,
    super.key,
  });

  final Widget child;
  final int index;

  /// Cuánto sube, en píxeles.
  final double offset;

  /// Pausa entre un elemento y el siguiente.
  static const step = Duration(milliseconds: 55);

  /// A partir de este elemento ya no se espera más (la lista larga no tarda).
  static const maxSteps = 6;

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _t;

  @override
  void initState() {
    super.initState();
    final delay = Entrance.step * widget.index.clamp(0, Entrance.maxSteps);
    final total = delay + AppTheme.slow;
    _controller = AnimationController(vsync: this, duration: total);
    _t = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        delay.inMicroseconds / total.inMicroseconds,
        1,
        curve: AppTheme.easeOut,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _controller.value = 1;
    } else if (_controller.isDismissed) {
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
    if (reduceMotion(context)) return widget.child;
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _t.value,
        child: Transform.translate(
          offset: Offset(0, widget.offset * (1 - _t.value)),
          child: child,
        ),
      ),
    );
  }
}

/// Se hunde un poco al tocarlo, como un botón físico. No cambia qué pasa al
/// tocar: eso lo decide el hijo.
class Pressable extends StatefulWidget {
  const Pressable({required this.child, this.scale = 0.97, super.key});

  final Widget child;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return widget.child;
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: AppTheme.quick,
        curve: AppTheme.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Lugar de un contenido que está cargando: un bloque con un brillo que lo
/// recorre. Más claro que un círculo girando: dice qué forma va a llegar.
class Skeleton extends StatefulWidget {
  const Skeleton({
    this.width,
    this.height = 16,
    this.radius = AppTheme.radiusSm,
    super.key,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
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
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final x = -1.5 + 3 * _controller.value;
          return Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              gradient: LinearGradient(
                begin: Alignment(x - 1, 0),
                end: Alignment(x + 1, 0),
                colors: const [
                  AppColors.charcoalMid,
                  Color(0xFF2F2C25),
                  AppColors.charcoalMid,
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Tarjetas vacías con brillo mientras llega una lista.
class SkeletonList extends StatelessWidget {
  const SkeletonList({
    this.count = 3,
    this.semanticsLabel,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final int count;
  final String? semanticsLabel;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticsLabel ?? AppLocalizations.of(context).loadingLabel,
      liveRegion: true,
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < count; i++)
              Container(
                margin: const EdgeInsets.symmetric(vertical: 6),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.charcoalLight,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Row(
                  children: [
                    Skeleton(width: 84, height: 84, radius: AppTheme.radiusMd),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Skeleton(width: 160, height: 16),
                          SizedBox(height: 10),
                          Skeleton(width: 110, height: 12),
                          SizedBox(height: 14),
                          Skeleton(width: 130, height: 14),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Cambia un texto (un número, un estado) deslizándolo hacia arriba.
class SwapText extends StatelessWidget {
  const SwapText(this.text, {this.style, super.key});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppTheme.medium,
      switchInCurve: AppTheme.easeOut,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.4),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: Text(text, key: ValueKey(text), style: style),
    );
  }
}

/// Un resplandor dorado suave detrás de una sección, como la luz de un
/// letrero de noche. Solo decora.
class GoldGlow extends StatelessWidget {
  const GoldGlow({
    required this.child,
    this.alignment = const Alignment(-0.8, -1),
    this.strength = 0.16,
    super.key,
  });

  final Widget child;
  final Alignment alignment;
  final double strength;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: alignment,
          radius: 1.1,
          colors: [
            AppColors.gold.withValues(alpha: strength),
            AppColors.gold.withValues(alpha: 0),
          ],
        ),
      ),
      child: child,
    );
  }
}
