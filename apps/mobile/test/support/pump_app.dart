import 'package:alpaso/app/app.dart';
import 'package:alpaso/app/env/app_config.dart';
import 'package:alpaso/app/providers.dart';
import 'package:alpaso/features/app_status/data/app_status_repository.dart';
import 'package:alpaso/features/auth/data/auth_providers.dart';
import 'package:alpaso/features/connection/data/connection_monitor.dart';
import 'package:alpaso/features/booking/data/booking_providers.dart';
import 'package:alpaso/features/business/data/business_providers.dart';
import 'package:alpaso/features/explore/data/explore_providers.dart';
import 'package:alpaso/features/business/data/qr_scanner.dart';
import 'package:alpaso/features/notifications/data/notifications_providers.dart';
import 'package:alpaso/core/links/external_links.dart';
import 'package:alpaso/features/welcome/data/age_gate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_account.dart';
import 'fake_booking.dart';
import 'fake_earnings.dart';
import 'fake_business.dart';
import 'fake_explore.dart';
import 'fake_reception.dart';
import 'fake_notifications.dart';

const demoConfig = AppConfig(env: AppEnv.demo);

/// Demo con servidor. En las pruebas de pantalla el servidor es falso.
const demoServerConfig = AppConfig(
  env: AppEnv.demo,
  supabaseUrl: 'http://127.0.0.1:54321',
  supabasePublishableKey: 'llave-local',
);

const prodConfig = AppConfig(
  env: AppEnv.prod,
  supabaseUrl: 'https://ejemplo.supabase.co',
  supabasePublishableKey: 'llave',
  siteUrl: 'https://alpaso.example/',
);

/// Demo con servidor y con las páginas legales publicadas.
const demoSiteConfig = AppConfig(
  env: AppEnv.demo,
  supabaseUrl: 'http://127.0.0.1:54321',
  supabasePublishableKey: 'llave-local',
  siteUrl: 'http://127.0.0.1:8790/',
);

extension PumpApp on WidgetTester {
  /// Abre la app completa con la configuración indicada.
  ///
  /// Ninguna prueba de pantalla habla con un servidor real: si la
  /// configuración tiene servidor y no se pasa [server], se usa uno falso
  /// vacío.
  Future<void> pumpAlPaso({
    AppConfig config = demoConfig,
    FakeAccountServer? server,
    FakeBusinessServer? business,
    FakePhotoPicker? picker,
    FakeExploreServer? explore,
    FakeBookingServer? booking,
    FakeReceptionServer? reception,
    FakeEarningsServer? earnings,
    FakeLocationService? location,
    QrScanner? scanner,
    FakeNotificationsServer? notifications,
    List<Uri>? openedLinks,
    FakeAgeGate? ageGate,
    AppStatusRepository? appStatus,
    ConnectionProbe? probe,
    String? initialLocation,
  }) async {
    if (config.hasServer) server ??= FakeAccountServer();
    if (server != null) business ??= FakeBusinessServer(server);
    await pumpWidget(
      ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          appConfigProvider.overrideWithValue(config),
          // La bienvenida ya se aceptó, salvo en las pruebas de bienvenida.
          ageGateStoreProvider.overrideWithValue(ageGate ?? FakeAgeGate(true)),
          if (server != null) ...[
            authRepositoryProvider.overrideWithValue(server.auth),
            profileRepositoryProvider.overrideWithValue(
              server.profileRepository,
            ),
            businessRepositoryProvider.overrideWithValue(business),
            exploreRepositoryProvider.overrideWithValue(
              explore ?? FakeExploreServer(),
            ),
            bookingRepositoryProvider.overrideWithValue(
              booking ?? FakeBookingServer(),
            ),
            receptionRepositoryProvider.overrideWithValue(
              reception ?? FakeReceptionServer(),
            ),
            earningsRepositoryProvider.overrideWithValue(
              earnings ?? FakeEarningsServer(),
            ),
            notificationsRepositoryProvider.overrideWithValue(
              notifications ?? FakeNotificationsServer(),
            ),
          ],
          locationServiceProvider.overrideWithValue(
            location ?? FakeLocationService(),
          ),
          // Martes 19 de noviembre de 2026, 20:00 en Lima.
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 19, 20)),
          mapTilesEnabledProvider.overrideWithValue(false),
          // Sin versión mínima que cumplir, salvo en sus pruebas (parte 9E).
          appStatusRepositoryProvider.overrideWithValue(appStatus),
          // El servidor falso siempre responde, salvo que la prueba diga otra
          // cosa.
          connectionProbeProvider.overrideWithValue(probe ?? () async => true),
          photoPickerProvider.overrideWithValue(picker ?? FakePhotoPicker()),
          qrScannerProvider.overrideWithValue(scanner ?? FakeQrScanner()),
          // Ninguna prueba abre el navegador: se anota qué se habría abierto.
          linkOpenerProvider.overrideWithValue((uri) async {
            openedLinks?.add(uri);
            return true;
          }),
        ],
        child: const AlPasoApp(),
      ),
    );
    await pumpAndSettle();
    if (initialLocation != null) {
      ProviderScope.containerOf(element(find.byType(AlPasoApp)))
          .read(routerProvider)
          .go(initialLocation);
      await pumpAndSettle();
    }
  }
}

/// Cámara falsa: devuelve [next] como si hubiera leído ese QR.
class FakeQrScanner implements QrScanner {
  FakeQrScanner({this.next, this.isSupported = true});

  String? next;

  @override
  final bool isSupported;

  @override
  Future<String?> scan(BuildContext context) async => next;
}

/// Bienvenida en memoria.
class FakeAgeGate implements AgeGateStore {
  FakeAgeGate([this.accepted = false]);

  @override
  bool accepted;

  @override
  Future<void> accept() async => accepted = true;
}
