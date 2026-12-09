import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../admin_repository.dart';
import '../ui.dart';

/// Errores de la app que llegaron de los teléfonos, sin datos personales
/// (parte 9E). Los iguales se juntan en una fila con su cuenta.
class ErrorsSection extends StatelessWidget {
  const ErrorsSection({required this.repository, super.key});

  final AdminRepository repository;

  static String _platform(Object? value) => switch (value) {
    'android' => 'Android',
    'ios' => 'iPhone',
    'web' => 'Navegador',
    _ => 'Otro',
  };

  @override
  Widget build(BuildContext context) {
    return Loader<List<Json>>(
      load: repository.clientErrors,
      builder: (context, rows, reload) => ListView(
        children: [
          Text(
            'Errores sin resolver, los más recientes primero',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Text(
            'Llegan de la app sin datos personales. Marca uno como resuelto '
            'cuando salga la versión que lo corrige: si vuelve a pasar en una '
            'versión más nueva, aparece otra vez.',
          ),
          const SizedBox(height: 8),
          if (rows.isEmpty) const Text('Ninguno.'),
          for (final e in rows)
            Card(
              child: ListTile(
                key: Key('client-error-${e['fingerprint']}'),
                title: Text(e['message'] as String),
                subtitle: Text(
                  '${e['occurrences']} veces · ${_platform(e['platform'])} · '
                  'compilación ${e['app_build']} · última vez '
                  '${DateFormat('dd/MM HH:mm').format(limaTime(e['last_seen_at'] as String))}'
                  '${(e['stack'] as String).isEmpty ? '' : '\n${(e['stack'] as String).split('\n').take(4).join('\n')}'}',
                ),
                isThreeLine: true,
                trailing: OutlinedButton(
                  onPressed: () async {
                    if (await runAction(context, () async {
                      await repository.resolveClientError(
                        e['fingerprint'] as String,
                      );
                      return 'Error marcado como resuelto.';
                    })) {
                      reload();
                    }
                  },
                  child: const Text('Resuelto'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
