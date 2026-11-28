// El ícono y la pantalla de arranque (parte 7D) se generan con
// `npm run app:icons` a partir de docs/marca/. Esta prueba revisa que estén
// todos los archivos que piden Android e iPhone, con su tamaño.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Ancho, alto y tipo de color de un PNG, leídos de su cabecera.
({int width, int height, int colorType}) pngInfo(String path) {
  final bytes = File(path).readAsBytesSync();
  expect(bytes.sublist(1, 4), ascii.encode('PNG'), reason: path);
  int read(int at) =>
      (bytes[at] << 24) |
      (bytes[at + 1] << 16) |
      (bytes[at + 2] << 8) |
      bytes[at + 3];
  return (width: read(16), height: read(20), colorType: bytes[25]);
}

void main() {
  const res = 'android/app/src/main/res';
  const densities = {
    'mdpi': 1.0,
    'hdpi': 1.5,
    'xhdpi': 2.0,
    'xxhdpi': 3.0,
    'xxxhdpi': 4.0,
  };

  test('Android: ícono, ícono adaptable y logo de arranque', () {
    densities.forEach((density, k) {
      final legacy = pngInfo('$res/mipmap-$density/ic_launcher.png');
      expect(legacy.width, (48 * k).round(), reason: density);
      final foreground = pngInfo(
        '$res/mipmap-$density/ic_launcher_foreground.png',
      );
      expect(foreground.width, (108 * k).round(), reason: density);
      expect(foreground.colorType, 6, reason: 'primer plano transparente');
      final splash = pngInfo('$res/drawable-$density/splash_logo.png');
      expect(splash.width, (160 * k).round(), reason: density);
    });
    final adaptive = File('$res/mipmap-anydpi-v26/ic_launcher.xml')
        .readAsStringSync();
    expect(adaptive, contains('@mipmap/ic_launcher_foreground'));
    expect(adaptive, contains('@color/ic_launcher_background'));
  });

  test('Android: el arranque es carbón, sin destello blanco', () {
    for (final file in [
      '$res/drawable/launch_background.xml',
      '$res/drawable-v21/launch_background.xml',
    ]) {
      final xml = File(file).readAsStringSync();
      expect(xml, contains('@color/splash_background'), reason: file);
      expect(xml, contains('@drawable/splash_logo'), reason: file);
      expect(xml, isNot(contains('white')), reason: file);
    }
    expect(
      File('$res/values/colors.xml').readAsStringSync(),
      contains('<color name="splash_background">#111111</color>'),
    );
  });

  test('iPhone: todos los tamaños, sin transparencia', () {
    const dir = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    final contents = jsonDecode(
      File('$dir/Contents.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    for (final image
        in (contents['images'] as List).cast<Map<String, dynamic>>()) {
      final size = double.parse((image['size'] as String).split('x').first);
      final scale = double.parse(
        (image['scale'] as String).replaceAll('x', ''),
      );
      final file = image['filename'] as String;
      final info = pngInfo('$dir/$file');
      expect(info.width, (size * scale).round(), reason: file);
      // La App Store rechaza íconos con canal alfa (tipo 6).
      expect(info.colorType, 2, reason: '$file sin alfa');
    }
    final storyboard = File('ios/Runner/Base.lproj/LaunchScreen.storyboard')
        .readAsStringSync();
    expect(storyboard, contains('red="0.066666666666666666"'));
  });
}
