import 'package:alpaso/app/theme/app_colors.dart';
import 'package:alpaso/app/theme/app_theme.dart';
import 'package:alpaso/design/motion/motion.dart';
import 'package:alpaso/design/widgets/brand_mark.dart';
import 'package:alpaso/design/widgets/sized_network_image.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Fotos que se pasan con el dedo, con un indicador "2 de 5".
class PhotoGallery extends StatefulWidget {
  const PhotoGallery({
    required this.urls,
    this.labels = const [],
    this.height = 280,
    super.key,
  });

  final List<String> urls;

  /// Etiqueta de cada foto ("Baño"…), si la tiene.
  final List<String> labels;
  final double height;

  @override
  State<PhotoGallery> createState() => _PhotoGalleryState();
}

class _PhotoGalleryState extends State<PhotoGallery> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (widget.urls.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: const GoldGlow(
          alignment: Alignment.center,
          strength: 0.12,
          child: Center(child: BrandMark(size: 96, animate: false)),
        ),
      );
    }
    return SizedBox(
      height: widget.height,
      child: Stack(
        children: [
          PageView.builder(
            itemCount: widget.urls.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (context, i) => Image.network(
              widget.urls[i],
              fit: BoxFit.cover,
              width: double.infinity,
              cacheWidth: decodeWidth(
                context,
                MediaQuery.sizeOf(context).width,
              ),
              semanticLabel: i < widget.labels.length ? widget.labels[i] : null,
              errorBuilder: (context, error, stack) => ColoredBox(
                color: theme.colorScheme.surfaceContainerHighest,
                child: const Center(
                  child: Icon(Icons.image_not_supported_outlined),
                ),
              ),
            ),
          ),
          // Abajo, la foto se funde con el fondo de la pantalla.
          const Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.55, 1],
                    colors: [Color(0x00111111), AppColors.charcoal],
                  ),
                ),
              ),
            ),
          ),
          if (widget.urls.length > 1)
            Positioned(
              left: 16,
              bottom: 18,
              child: Row(
                children: [
                  for (var i = 0; i < widget.urls.length; i++)
                    AnimatedContainer(
                      duration: AppTheme.medium,
                      curve: AppTheme.easeOut,
                      margin: const EdgeInsets.only(right: 5),
                      width: i == _page ? 20 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == _page ? AppColors.gold : Colors.white54,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ],
              ),
            ),
          Positioned(
            right: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                [
                  if (_page < widget.labels.length) widget.labels[_page],
                  l10n.photoCounter(_page + 1, widget.urls.length),
                ].join(' · '),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
