import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Las fuentes viajan con su licencia (SIL OFL 1.1), que aparece en la
/// pantalla de licencias junto a las de los paquetes.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (family, file) in const [
      ('Bricolage Grotesque', 'OFL-BricolageGrotesque.txt'),
      ('Plus Jakarta Sans', 'OFL-PlusJakartaSans.txt'),
    ]) {
      final text = await rootBundle.loadString('assets/fonts/$file');
      yield LicenseEntryWithLineBreaks([family], text);
    }
  });
}
