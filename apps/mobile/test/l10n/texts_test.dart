// Revisión de los textos de la app (parte 7F).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final arb = (jsonDecode(
    File('lib/l10n/app_es.arb').readAsStringSync(),
  ) as Map).cast<String, Object?>();
  final texts = {
    for (final e in arb.entries)
      if (!e.key.startsWith('@') && e.value is String)
        e.key: e.value! as String,
  };

  test('ningún texto dice "demo"', () {
    // Pedido del dueño (9 de diciembre de 2026): la app no muestra la palabra
    // "demo" en ninguna versión. Lo simulado se aclara sin ella ("No se cobra
    // dinero real").
    final mentions = texts.entries
        .where(
          (e) => RegExp(r'\bdemo\b', caseSensitive: false).hasMatch(e.value),
        )
        .map((e) => e.key);
    expect(mentions, isEmpty);
  });

  test('sin espacios dobles ni espacios al borde', () {
    for (final e in texts.entries) {
      expect(e.value.contains('  '), isFalse, reason: e.key);
      expect(e.value, e.value.trim(), reason: e.key);
    }
  });

  test('preguntas y exclamaciones con su signo de apertura', () {
    for (final e in texts.entries) {
      if (e.value.contains('?')) {
        expect(e.value, contains('¿'), reason: e.key);
      }
      if (e.value.contains('!')) {
        expect(e.value, contains('¡'), reason: e.key);
      }
    }
  });
}
