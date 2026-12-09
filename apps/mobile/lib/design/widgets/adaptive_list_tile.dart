import 'package:material_ui/material_ui.dart';

/// Una fila de lista con un botón o dato a la derecha que, con letra grande,
/// pasa debajo del texto. Con la letra al 200 % en un teléfono chico, lo de la
/// derecha llegaba a ocupar toda la fila y no se podía dibujar.
class AdaptiveListTile extends StatelessWidget {
  const AdaptiveListTile({
    required this.title,
    this.leading,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.contentPadding,
    this.enabled = true,
    this.dense,
    super.key,
  });

  /// Desde qué tamaño de letra lo de la derecha baja.
  static const double stackedTextScale = 1.3;

  final Widget title;
  final Widget? leading;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? contentPadding;
  final bool enabled;
  final bool? dense;

  @override
  Widget build(BuildContext context) {
    final stacked =
        trailing != null &&
        MediaQuery.textScalerOf(context).scale(10) / 10 >= stackedTextScale;
    if (!stacked) {
      return ListTile(
        leading: leading,
        title: title,
        subtitle: subtitle,
        trailing: trailing,
        onTap: onTap,
        contentPadding: contentPadding,
        enabled: enabled,
        dense: dense,
      );
    }
    return ListTile(
      leading: leading,
      title: title,
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [?subtitle, trailing!],
      ),
      onTap: onTap,
      contentPadding: contentPadding,
      enabled: enabled,
      dense: dense,
    );
  }
}
