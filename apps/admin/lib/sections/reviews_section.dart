import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../admin_repository.dart';
import '../ui.dart';

/// Comentarios de las calificaciones, para ocultar los que insultan o traen
/// datos personales (parte 9G). Son anónimos: el panel tampoco muestra
/// quién escribió. Una calificación oculta deja de contar en el promedio.
class ReviewsSection extends StatelessWidget {
  const ReviewsSection({required this.repository, super.key});

  final AdminRepository repository;

  /// Estrellas con íconos: la fuente del panel no trae el carácter ★.
  static Widget stars(int rating) => Semantics(
    label: '$rating de 5 estrellas',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            i <= rating ? Icons.star : Icons.star_border,
            size: 16,
            color: const Color(0xFFC9A84C),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Loader<List<Json>>(
      load: repository.reviews,
      builder: (context, rows, reload) => ListView(
        children: [
          Text(
            'Comentarios publicados, los más recientes primero',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Text(
            'Son anónimos. Oculta los que insulten o traigan nombres, '
            'teléfonos u otros datos personales: dejan de verse y de contar '
            'en el promedio del hostal.',
          ),
          const SizedBox(height: 8),
          if (rows.isEmpty) const Text('Ninguno.'),
          for (final r in rows)
            Card(
              child: ListTile(
                key: Key('review-${r['id']}'),
                title: Text(r['comment'] as String),
                subtitle: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    stars((r['rating'] as num).toInt()),
                    Text(
                      '${r['lodging_name']} · '
                      '${DateFormat('dd/MM HH:mm').format(limaTime(r['created_at'] as String))}',
                    ),
                  ],
                ),
                trailing: OutlinedButton(
                  onPressed: () async {
                    final reason = await askText(
                      context,
                      title: 'Ocultar comentario',
                      label: 'Motivo (queda en la auditoría)',
                    );
                    if (reason == null || !context.mounted) return;
                    if (await runAction(context, () async {
                      await repository.hideReview(r['id'] as String, reason);
                      return 'Comentario oculto.';
                    })) {
                      reload();
                    }
                  },
                  child: const Text('Ocultar'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
