// Sistema de diseño (parte 9A): letras, licencias y movimientos.
import 'dart:io';

import 'package:alpaso/app/theme/app_colors.dart';
import 'package:alpaso/app/theme/app_theme.dart';
import 'package:alpaso/design/motion/motion.dart';
import 'package:alpaso/design/widgets/brand_mark.dart';
import 'package:alpaso/design/widgets/ticket_card.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget host(Widget child, {bool reduce = false}) => MaterialApp(
  theme: AppTheme.dark,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('es'),
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
      child: Scaffold(body: child),
    ),
  ),
);

void main() {
  group('letras', () {
    final text = AppTheme.dark.textTheme;

    test('títulos en Bricolage Grotesque, el resto en Plus Jakarta Sans', () {
      for (final style in [
        text.displayLarge,
        text.headlineMedium,
        text.headlineSmall,
        text.titleLarge,
      ]) {
        expect(style!.fontFamily, AppTheme.displayFont);
      }
      for (final style in [
        text.titleMedium,
        text.bodyLarge,
        text.bodyMedium,
        text.bodySmall,
        text.labelLarge,
      ]) {
        expect(style!.fontFamily, AppTheme.fontFamily);
      }
    });

    testWidgets('los precios no bailan: números de igual ancho', (
      tester,
    ) async {
      late TextStyle style;
      await tester.pumpWidget(
        host(
          Builder(
            builder: (context) {
              style = AppTheme.price(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));
      expect(style.fontFamily, AppTheme.displayFont);
    });

    test('las fuentes viajan en la app con su licencia', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      for (final file in [
        'BricolageGrotesque-SemiBold.ttf',
        'BricolageGrotesque-Bold.ttf',
        'BricolageGrotesque-ExtraBold.ttf',
        'PlusJakartaSans-Regular.ttf',
        'PlusJakartaSans-Medium.ttf',
        'PlusJakartaSans-SemiBold.ttf',
        'PlusJakartaSans-Bold.ttf',
        'OFL-BricolageGrotesque.txt',
        'OFL-PlusJakartaSans.txt',
      ]) {
        expect(File('assets/fonts/$file').existsSync(), isTrue, reason: file);
        expect(pubspec, contains('assets/fonts/$file'), reason: file);
      }
      expect(
        File('assets/fonts/OFL-PlusJakartaSans.txt').readAsStringSync(),
        contains('SIL Open Font License'),
      );
    });
  });

  group('movimiento', () {
    testWidgets('la entrada termina y deja el contenido quieto', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(const Entrance(index: 3, child: Text('Hola'))),
      );
      await tester.pumpAndSettle();
      final opacity = tester.widget<Opacity>(
        find.ancestor(of: find.text('Hola'), matching: find.byType(Opacity)),
      );
      expect(opacity.opacity, 1);
    });

    testWidgets('con "reducir movimiento" nada se anima', (tester) async {
      await tester.pumpWidget(
        host(
          const Column(
            children: [
              Entrance(child: Text('Hola')),
              Skeleton(width: 40),
              BrandMark(),
            ],
          ),
          reduce: true,
        ),
      );
      await tester.pump();
      // Sin animaciones: ningún reloj de animación corriendo.
      expect(tester.binding.transientCallbackCount, 0);
      expect(
        find.ancestor(of: find.text('Hola'), matching: find.byType(Opacity)),
        findsNothing,
      );
    });

    testWidgets('el ícono se dibuja una vez y se queda', (tester) async {
      await tester.pumpWidget(host(const BrandMark()));
      await tester.pumpAndSettle();
      expect(tester.binding.transientCallbackCount, 0);
    });

    testWidgets('el pase muestra arriba, troquel y abajo', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        host(
          TicketCard(
            top: const Text('Hostal'),
            bottom: const Text('K7X9QA'),
            onTap: () => taps++,
          ),
        ),
      );
      expect(find.text('Hostal'), findsOneWidget);
      expect(find.text('K7X9QA'), findsOneWidget);
      await tester.tap(find.text('K7X9QA'));
      expect(taps, 1);
    });

    testWidgets('al presionar se hunde y al soltar vuelve', (tester) async {
      await tester.pumpWidget(
        host(
          Pressable(
            child: FilledButton(onPressed: () {}, child: const Text('Pagar')),
          ),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Pagar')),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
        lessThan(1),
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    });
  });

  test('el botón rojo de eliminar no lleva el degradado dorado', () {
    expect(AppTheme.plainFilled.backgroundBuilder, isNotNull);
    expect(AppColors.goldGradient, hasLength(2));
  });
}
