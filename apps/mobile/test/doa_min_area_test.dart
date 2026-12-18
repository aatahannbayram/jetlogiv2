import 'package:dijigoo_kurye/doa/doa_api.dart';
import 'package:dijigoo_kurye/doa/doa_controller.dart';
import 'package:dijigoo_kurye/doa/doa_live.dart';
import 'package:dijigoo_kurye/doa/doa_models.dart';
import 'package:dijigoo_kurye/doa/doa_repository.dart';
import 'package:dijigoo_kurye/doa/doa_shell.dart';
import 'package:dijigoo_kurye/doa/doa_store.dart';
import 'package:dijigoo_kurye/doa/doa_wizard.dart';
import 'package:dijigoo_kurye/session.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// DOA bölge kısıtı (Ruken, 18.12): MİN türleri daha dar bölgede.
/// Kategori `config.businessTypes[].category`'den okunur; il / ilçe /
/// mahalle listeleri `?product=DOA_MIN` ya da `?product=DOA` ile istenir.
/// `422 DOA_MIN_OUT_OF_AREA` sunucunun cümlesiyle gösterilir, yeniden
/// gönderilmez. Canlıya gidilmez; sahte sunucu kullanılır.

const _outMessage =
    'Bu işletme türü bu ilçede seçilemez. İlçeyi ya da türü kontrol et.';

Map<String, dynamic> _config() => {
  'businessTypes': [
    {'code': 'RESTAURANT', 'label': 'Restoran', 'category': 'HORECA'},
    {'code': 'CAFE', 'label': 'Kafe', 'category': 'HORECA'},
    {'code': 'MARKET', 'label': 'Market', 'category': 'MIN'},
    {'code': 'BUFFET', 'label': 'Büfe', 'category': 'MIN'},
    {'code': 'OLD', 'label': 'Eski tür'},
  ],
};

Map<String, dynamic> _outOfArea() => {
  'success': false,
  'error': {
    'code': 'DOA_MIN_OUT_OF_AREA',
    'fieldCode': 'businessType',
    'message': _outMessage,
  },
};

class _Server {
  final calls = <RequestOptions>[];

  /// MİN bölgesindeki ilçe kimlikleri (il 34).
  Set<int> minDistricts = {1};

  /// Doluysa bu uç bu hatayla döner.
  bool visitOut = false;
  bool patchOut = false;

  List<RequestOptions> where(String method, String suffix) => [
    for (final c in calls)
      if (c.method == method && c.path.endsWith(suffix)) c,
  ];

  List<RequestOptions> get geo => [
    for (final c in calls)
      if (c.path.contains('/geography/')) c,
  ];

  Dio dio() {
    final dio = Dio(BaseOptions(baseUrl: 'https://x.test/api/public/v1'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (o, h) {
          calls.add(o);
          final (status, body) = _route(o);
          final res = Response<dynamic>(
            requestOptions: o,
            statusCode: status,
            data: body,
          );
          if (status >= 400) {
            h.reject(DioException(requestOptions: o, response: res));
          } else {
            h.resolve(res);
          }
        },
      ),
    );
    return dio;
  }

  (int, Object?) _route(RequestOptions o) {
    final p = o.path;
    Map<String, dynamic> ok(Object data) => {'success': true, 'data': data};
    final min = o.queryParameters['product'] == 'DOA_MIN';
    if (p.endsWith('/geography/cities')) {
      return (
        200,
        ok({
          'items': [
            {'id': 34, 'name': 'İstanbul'},
            if (!min) {'id': 6, 'name': 'Ankara'},
          ],
        }),
      );
    }
    if (p.endsWith('/cities/34/districts')) {
      final all = [
        {'id': 1, 'name': 'Kadıköy'},
        {'id': 2, 'name': 'Şile'},
      ];
      return (
        200,
        ok({
          'items': [
            for (final d in all)
              if (!min || minDistricts.contains(d['id'])) d,
          ],
        }),
      );
    }
    if (p.contains('/geography/districts/')) {
      return (
        200,
        ok({
          'items': [
            {'id': 10, 'name': 'Caferağa'},
          ],
        }),
      );
    }
    if (p.endsWith('/courier-doa/visits') && o.method == 'POST') {
      if (visitOut) return (422, _outOfArea());
      return (
        201,
        ok({
          'visit': {'id': 'visit-1'},
        }),
      );
    }
    if (p.endsWith('/courier-doa/applications') && o.method == 'POST') {
      return (
        201,
        ok({
          'application': {
            'id': 'app-1',
            'shipmentId': 'sh-1',
            'dataVersion': 1,
          },
        }),
      );
    }
    if (p.endsWith('/applications/app-1') && o.method == 'PATCH') {
      if (patchOut) return (422, _outOfArea());
      return (
        200,
        ok({
          'application': {'id': 'app-1', 'dataVersion': 2},
        }),
      );
    }
    if (p.endsWith('/courier-doa/applications') && o.method == 'GET') {
      return (200, ok({'items': <Object>[]}));
    }
    return (200, ok(<String, Object>{}));
  }
}

DoaController _live(_Server server, {DoaStore? store}) => DoaController(
  repository: DoaRepository(store: store ?? DoaStore(memoryOnly: true)),
  live: DoaLive(DoaApi(server.dio()), readBytes: (_) async => [1, 2, 3]),
  config: _config(),
)..locate = () async => (lat: 41.0, lng: 29.0, accuracy: 6.0);

DoaDraft _business(DoaDraft d, {String code = 'RESTAURANT'}) => d.copyWith(
  firmType: DoaFirmType.sole,
  signName: 'Sahil Büfe',
  legalName: 'Ali Demir',
  taxIdType: DoaTaxIdType.vkn,
  taxId: '9876543210',
  businessType:
      _config()['businessTypes'].firstWhere((t) => t['code'] == code)['label']
          as String,
  businessTypeCode: code,
  siteKind: DoaSiteKind.headquarters,
);

/// Canlı taslak: tür seçili, adres İstanbul / [districtId] / Caferağa.
Future<DoaController> _withAddress(
  _Server server, {
  String code = 'RESTAURANT',
  int districtId = 2,
}) async {
  final ctrl = _live(server);
  ctrl.startVisit();
  await ctrl.pendingLocate;
  ctrl.edit(
    _business(ctrl.draft!, code: code).copyWith(
      cityId: 34,
      city: 'İstanbul',
      districtId: districtId,
      district: districtId == 1 ? 'Kadıköy' : 'Şile',
      neighborhoodId: 10,
      neighborhood: 'Caferağa',
    ),
  );
  await ctrl.pendingAreaCheck;
  return ctrl;
}

void main() {
  group('1. kategori config\'ten', () {
    test('MIN / HORECA okunur; kategorisiz ya da bilinmeyen tür yok', () {
      expect(DoaLive.businessTypeCategories(_config()), {
        'RESTAURANT': 'HORECA',
        'CAFE': 'HORECA',
        'MARKET': 'MIN',
        'BUFFET': 'MIN',
      });
      expect(DoaLive.businessTypeCategories(null), isEmpty);
      expect(
        DoaLive.businessTypeCategories({
          'businessTypes': [
            {'code': 'X', 'label': 'X', 'category': 'OTHER'},
          ],
        }),
        isEmpty,
      );
    });

    test('kategori kuryeye gösterilmez: tür listesi yalnız kod ve ad', () {
      final types = DoaLive.businessTypes(_config());
      expect(types.map((t) => t.label), [
        'Restoran',
        'Kafe',
        'Market',
        'Büfe',
        'Eski tür',
      ]);
      expect(types.any((t) => t.label.contains('MIN')), isFalse);
      expect(types.any((t) => t.label.contains('HORECA')), isFalse);
    });

    testWidgets('tür seçiminde kategori yazısı yok', (tester) async {
      final ctrl = DoaController(
        repository: DoaRepository(store: DoaStore(memoryOnly: true)),
        config: _config(),
      );
      ctrl.draft = _business(DoaDraft());
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [doaProvider.overrideWith((ref) => ctrl)],
          child: const MaterialApp(home: DoaWizardScreen(initialStep: 1)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Restoran'), findsWidgets);
      expect(find.textContaining('HORECA'), findsNothing);
      expect(find.text('MIN'), findsNothing);
    });
  });

  group('2. liste türün kategorisine göre', () {
    test('HORECA türü: il / ilçe / mahalle ?product=DOA', () async {
      final server = _Server();
      final ctrl = await _withAddress(server, code: 'RESTAURANT');
      server.calls.clear();
      await ctrl.cities();
      await ctrl.districts(34);
      await ctrl.neighborhoods(1);
      expect(server.geo.map((c) => c.path), [
        '/geography/cities',
        '/geography/cities/34/districts',
        '/geography/districts/1/neighborhoods',
      ]);
      expect(
        server.geo.map((c) => c.queryParameters['product']),
        everyElement('DOA'),
      );
    });

    test('MİN türü: il / ilçe / mahalle ?product=DOA_MIN', () async {
      final server = _Server();
      final ctrl = await _withAddress(server, code: 'MARKET', districtId: 1);
      server.calls.clear();
      final cities = await ctrl.cities();
      await ctrl.districts(34);
      await ctrl.neighborhoods(1);
      expect(server.geo, hasLength(3));
      expect(
        server.geo.map((c) => c.queryParameters['product']),
        everyElement('DOA_MIN'),
      );
      expect(cities.map((c) => c.name), ['İstanbul']);
    });

    test('tür seçilmemiş ya da kategorisiz: ?product=DOA', () async {
      final server = _Server();
      final ctrl = _live(server);
      ctrl.startVisit();
      await ctrl.pendingLocate;
      await ctrl.cities();
      ctrl.edit(_business(ctrl.draft!).copyWith(businessTypeCode: 'OLD'));
      await ctrl.districts(34);
      expect(server.geo.map((c) => c.queryParameters['product']), [
        'DOA',
        'DOA',
      ]);
    });

    test('tür değişince sonraki liste yeni ürünle istenir', () async {
      final server = _Server();
      final ctrl = await _withAddress(
        server,
        code: 'RESTAURANT',
        districtId: 1,
      );
      ctrl.edit(_business(ctrl.draft!, code: 'MARKET'));
      await ctrl.pendingAreaCheck;
      server.calls.clear();
      await ctrl.districts(34);
      expect(server.geo.single.queryParameters['product'], 'DOA_MIN');
      ctrl.edit(_business(ctrl.draft!, code: 'CAFE'));
      server.calls.clear();
      await ctrl.districts(34);
      expect(server.geo.single.queryParameters['product'], 'DOA');
    });
  });

  group('3. tür MİN\'e çevrilince', () {
    test(
      'ilçe MİN listesinde yoksa ilçe ve mahalle boşalır, il kalır',
      () async {
        final server = _Server();
        final ctrl = await _withAddress(
          server,
          code: 'RESTAURANT',
          districtId: 2,
        );
        ctrl.edit(_business(ctrl.draft!, code: 'MARKET'));
        await ctrl.pendingAreaCheck;
        final d = ctrl.draft!;
        expect(d.cityId, 34);
        expect(d.city, 'İstanbul');
        expect(d.districtId, isNull);
        expect(d.district, '');
        expect(d.neighborhoodId, isNull);
        expect(d.neighborhood, '');
        final check = server.geo.single;
        expect(check.path, '/geography/cities/34/districts');
        expect(check.queryParameters['product'], 'DOA_MIN');
      },
    );

    test('ilçe MİN listesindeyse seçim kalır', () async {
      final server = _Server();
      final ctrl = await _withAddress(
        server,
        code: 'RESTAURANT',
        districtId: 1,
      );
      ctrl.edit(_business(ctrl.draft!, code: 'MARKET'));
      await ctrl.pendingAreaCheck;
      expect(ctrl.draft!.districtId, 1);
      expect(ctrl.draft!.neighborhoodId, 10);
      expect(ctrl.draft!.neighborhood, 'Caferağa');
    });

    test('MİN\'den HORECA\'ya geçişte denetim yok, seçim kalır', () async {
      final server = _Server();
      final ctrl = await _withAddress(server, code: 'MARKET', districtId: 1);
      server.calls.clear();
      ctrl.edit(_business(ctrl.draft!, code: 'RESTAURANT'));
      await ctrl.pendingAreaCheck;
      expect(server.geo, isEmpty);
      expect(ctrl.draft!.districtId, 1);
    });

    test('bu arada ilçe değiştiyse eski sonuç uygulanmaz', () async {
      final server = _Server();
      final ctrl = await _withAddress(
        server,
        code: 'RESTAURANT',
        districtId: 2,
      );
      ctrl.edit(_business(ctrl.draft!, code: 'MARKET'));
      ctrl.edit(ctrl.draft!.copyWith(districtId: 1, district: 'Kadıköy'));
      await ctrl.pendingAreaCheck;
      expect(ctrl.draft!.districtId, 1);
    });

    test('ilçe seçilmemişse liste istenmez', () async {
      final server = _Server();
      final ctrl = _live(server);
      ctrl.startVisit();
      await ctrl.pendingLocate;
      ctrl.edit(_business(ctrl.draft!, code: 'RESTAURANT'));
      ctrl.edit(_business(ctrl.draft!, code: 'MARKET'));
      await ctrl.pendingAreaCheck;
      expect(server.geo, isEmpty);
    });
  });

  group('4. 422 DOA_MIN_OUT_OF_AREA', () {
    test(
      'POST visits: sunucu cümlesi aynen, türün altında; tekrar yok',
      () async {
        final server = _Server()..visitOut = true;
        final ctrl = _live(server);
        ctrl.startVisit();
        await ctrl.pendingLocate;
        ctrl.edit(_business(ctrl.draft!, code: 'MARKET'));
        expect(await ctrl.saveStep(1), isFalse);
        expect(ctrl.lastError, _outMessage);
        expect(ctrl.fieldErrorCode, 'businessTypeCode');
        expect(ctrl.fieldErrorText, _outMessage);
        expect(server.where('POST', '/courier-doa/visits'), hasLength(1));
        expect(server.where('POST', '/courier-doa/applications'), isEmpty);
      },
    );

    test('PATCH applications: sunucu cümlesi aynen; tekrar yok', () async {
      final server = _Server()..patchOut = true;
      final ctrl = await _withAddress(server, code: 'MARKET', districtId: 1);
      expect(await ctrl.saveStep(1), isFalse);
      expect(ctrl.lastError, _outMessage);
      expect(ctrl.fieldErrorCode, 'businessTypeCode');
      expect(server.where('PATCH', '/applications/app-1'), hasLength(1));
      // Adres adımında da aynı: yine tek istek.
      server.calls.clear();
      expect(await ctrl.saveStep(2), isFalse);
      expect(ctrl.lastError, _outMessage);
      expect(server.where('PATCH', '/applications/app-1'), hasLength(1));
    });

    test('tür değişince türün altındaki hata kalkar', () async {
      final server = _Server()..patchOut = true;
      final ctrl = await _withAddress(server, code: 'MARKET', districtId: 1);
      await ctrl.saveStep(1);
      expect(ctrl.fieldErrorCode, 'businessTypeCode');
      ctrl.edit(_business(ctrl.draft!, code: 'RESTAURANT'));
      expect(ctrl.fieldErrorCode, isNull);
      expect(ctrl.fieldErrorText, isNull);
    });

    test('başvurusuz ziyaret: cümle aynen, kuyruğa girmez', () async {
      final server = _Server()..visitOut = true;
      final ctrl = _live(server);
      ctrl.startVisit();
      await ctrl.pendingLocate;
      ctrl.edit(_business(ctrl.draft!, code: 'MARKET'));
      expect(await ctrl.recordVisit(outcomeCode: 'CLOSED'), isFalse);
      expect(ctrl.lastError, _outMessage);
      expect(ctrl.pendingVisitCount, 0);
      expect(server.where('POST', '/courier-doa/visits'), hasLength(1));
    });

    test(
      'bekleyen ziyaret reddedilirse kuyruktan çıkar, cümle gösterilir',
      () async {
        final server = _Server()..visitOut = true;
        final store = DoaStore(memoryOnly: true);
        final ctrl = _live(server, store: store);
        ctrl.startVisit();
        await ctrl.pendingLocate;
        final body = DoaLive.visitBody(
          _business(ctrl.draft!, code: 'MARKET'),
          'CLOSED',
          visitedAt: DateTime.now().toUtc().toIso8601String(),
        );
        await store.addPendingVisit('k-1', body);
        await ctrl.flushPendingVisits();
        expect(ctrl.pendingVisitCount, 0);
        expect(ctrl.rejectedVisits, ['Sahil Büfe: $_outMessage']);
        // İkinci gönderim denemesi yok.
        await ctrl.flushPendingVisits();
        expect(server.where('POST', '/courier-doa/visits'), hasLength(1));
      },
    );

    testWidgets('işletme adımında hata türün altında', (tester) async {
      final server = _Server()..visitOut = true;
      final ctrl = _live(server);
      await tester.runAsync(() async {
        ctrl.startVisit();
        await ctrl.pendingLocate;
        ctrl.edit(_business(ctrl.draft!, code: 'MARKET'));
        await ctrl.saveStep(1);
      });
      ctrl.takeError();
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [doaProvider.overrideWith((ref) => ctrl)],
          child: const MaterialApp(home: DoaWizardScreen(initialStep: 1)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(_outMessage), findsOneWidget);
    });

    testWidgets('ana sayfada reddedilen ziyaret, dokununca kapanır', (
      tester,
    ) async {
      final ctrl = DoaController(
        repository: DoaRepository(store: DoaStore(memoryOnly: true)),
        config: _config(),
      );
      ctrl.rejectedVisits.add('Sahil Büfe: $_outMessage');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWith((ref) => SessionController()),
            doaProvider.overrideWith((ref) => ctrl),
          ],
          child: const MaterialApp(home: DoaShellScreen()),
        ),
      );
      await tester.pumpAndSettle();
      final card = find.byKey(const Key('doa-rejected-visits'));
      expect(card, findsOneWidget);
      expect(find.text('1 ziyaret gönderilemedi'), findsOneWidget);
      expect(find.textContaining(_outMessage), findsOneWidget);
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(card, findsNothing);
    });
  });
}
