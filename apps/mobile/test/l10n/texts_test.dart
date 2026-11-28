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

  test('solo los textos de la versión de prueba hablan de "demo"', () {
    // Se ven solo en el entorno demo o sin servidor; la app de tiendas exige
    // servidor y no muestra conectores demo.
    const demoOnly = {
      'paymentDemoLabel',
      'paymentDemoApprove',
      'paymentDemoReject',
      'phoneDemoCode',
      'profileEnvironmentDemo',
      'exploreNoServerBody',
      'profileNoServerBody',
      'businessNoServerBody',
    };
    final mentions = texts.entries
        .where(
          (e) => RegExp(r'\bdemo\b', caseSensitive: false).hasMatch(e.value),
        )
        .map((e) => e.key)
        .toSet();
    expect(mentions.difference(demoOnly), isEmpty);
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
