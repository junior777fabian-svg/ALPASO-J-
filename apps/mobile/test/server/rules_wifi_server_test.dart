@Tags(['server'])
library;

import 'package:alpaso/core/time/lima_time.dart';
import 'package:alpaso/features/business/data/business_repository.dart';
import 'package:alpaso/features/business/domain/lodging.dart';
import 'package:alpaso/features/explore/data/explore_repository.dart';
import 'package:alpaso/features/explore/domain/search.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'server_support.dart';

void main() {
  final run = DateTime.now().microsecondsSinceEpoch;

  group(
    'reglas y filtro de Wifi contra el servidor (parte 8E)',
    skip: hasAdminServer ? null : 'sin servidor o sin llave',
    () {
      late SupabaseClient owner;
      late SupabaseClient admin;

      setUpAll(() async {
        admin = phone(secretKey);
        owner = await adultAccount('duena.reglas.$run@example.test');
      });

      tearDownAll(() async {
        await owner.dispose();
        await admin.dispose();
      });

      test('las reglas se guardan y el filtro de Wifi las respeta', () async {
        const spot = LatLng(-12.45, -76.95);
        final ids = await publishLodging(
          owner: owner,
          admin: admin,
          name: 'Hostal Reglas $run',
          spot: spot,
        );
        final business = SupabaseBusinessRepository(owner);
        final lodging = await business.lodging(ids.lodgingId);
        expect(lodging.draft.hasWifi, isFalse);

        final anon = phone();
        addTearDown(anon.dispose);
        final explore = SupabaseExploreRepository(anon);
        SearchQuery query({required bool wifi}) =>
            SearchQuery(center: spot, nearMe: true, needsWifi: wifi);
        bool found(List<LodgingResult> r) =>
            r.any((x) => x.lodgingId == ids.lodgingId);

        expect(
          found(await explore.search(query(wifi: false), limaNow())),
          isTrue,
        );
        expect(
          found(await explore.search(query(wifi: true), limaNow())),
          isFalse,
        );

        // La dueña agrega Wifi y reglas: ahora aparece y la ficha las muestra.
        await business.updateLodging(
          ids.lodgingId,
          LodgingDraft(
            name: lodging.draft.name,
            districtId: lodging.draft.districtId,
            address: lodging.draft.address,
            addressReference: lodging.draft.addressReference,
            latitude: lodging.draft.latitude,
            longitude: lodging.draft.longitude,
            description: lodging.draft.description,
            hasParking: lodging.draft.hasParking,
            hasWifi: true,
            cleaningMinutes: lodging.draft.cleaningMinutes,
            houseRules: 'Lleva tu DNI.',
          ),
        );
        expect(
          found(await explore.search(query(wifi: true), limaNow())),
          isTrue,
        );
        final public = await explore.lodging(ids.lodgingId);
        expect(public.houseRules, 'Lleva tu DNI.');
        expect(public.hasWifi, isTrue);
      });
    },
  );
}
