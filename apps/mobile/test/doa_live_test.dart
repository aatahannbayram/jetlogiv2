import 'package:dijigoo_kurye/doa/doa_api.dart';
import 'package:dijigoo_kurye/doa/doa_controller.dart';
import 'package:dijigoo_kurye/doa/doa_live.dart';
import 'package:dijigoo_kurye/doa/doa_models.dart';
import 'package:dijigoo_kurye/doa/doa_repository.dart';
import 'package:dijigoo_kurye/doa/doa_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ruken'in sözleşmesi (`courier.yaml` → 15 · DOA) örnek yanıtlarıyla
/// sahte sunucu. Canlıya gidilmez: canlıdaki DOA kayıtları gerçek ve
/// silinemez.
class _Server {
  final calls = <RequestOptions>[];
  int dataVersion = 1;
  List<Map<String, dynamic>> validationErrors = [];

  /// Varsa her ziyaret POST'u bu hatayla döner.
  Map<String, dynamic>? visitError;

  /// İlk n ziyaret POST'u 503 döner, sonra 201.
  int visitFailRemaining = 0;

  /// `POST /applications/lookup` gövdesi. Boşsa açık kayıt yok.
  Map<String, dynamic>? lookupData;

  Dio dio() {
    final dio = Dio(BaseOptions(baseUrl: 'https://x.test/api/public/v1'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (o, h) {
          calls.add(o);
          final r = _route(o);
          if (r.$1 >= 400) {
            h.reject(
              DioException(
                requestOptions: o,
                response: Response(
                  requestOptions: o,
                  statusCode: r.$1,
                  data: r.$2,
                ),
              ),
            );
          } else {
            h.resolve(
              Response(requestOptions: o, statusCode: r.$1, data: r.$2),
            );
          }
        },
      ),
    );
    return dio;
  }

  Map<String, dynamic> app({String status = 'DRAFT'}) => {
    'id': 'app-1',
    'applicationNumber': 'DOA-2611-000421',
    'shipmentId': 'ship-1',
    'locationId': 'loc-1',
    'stage': status == 'DRAFT' ? 'DRAFT' : 'SUBMITTED',
    'status': {
      'code': status,
      'label': status == 'DRAFT' ? 'Taslak' : 'Dijital Kontrol',
    },
    'dataVersion': dataVersion,
    'catalogVersion': 'V1',
    'allowedActions': status == 'DRAFT' ? ['EDIT', 'SUBMIT'] : <String>[],
    'timeline': [
      {
        'code': 'DIGITAL_CONTROL',
        'label': 'Dijital Kontrol',
        'state': status == 'DRAFT' ? 'PENDING' : 'CURRENT',
        'at': null,
      },
      {
        'code': 'APPROVED',
        'label': 'Onaylandı',
        'state': 'PENDING',
        'at': null,
      },
    ],
  };

  (int, Object?) _route(RequestOptions o) {
    final p = o.path;
    if (p.endsWith('/applications/lookup') && o.method == 'POST') {
      return (
        200,
        {'success': true, 'data': lookupData ?? <String, dynamic>{}},
      );
    }
    if (p.endsWith('/courier-doa/visits') && o.method == 'POST') {
      if (visitError != null) {
        return (409, {'success': false, 'error': visitError});
      }
      if (visitFailRemaining > 0) {
        visitFailRemaining--;
        return (
          503,
          {
            'success': false,
            'error': {'code': 'UPSTREAM', 'message': 'Sunucu yanıt vermedi.'},
          },
        );
      }
      return (
        201,
        {
          'success': true,
          'data': {
            'visit': {
              'id': 'visit-1',
              'locationId': 'loc-1',
              'signName': 'TEST Büfe',
              'outcomeCode': 'APPLICATION',
              'visitedAt': '2026-12-01T09:00:00.000Z',
            },
          },
        },
      );
    }
    if (p.endsWith('/courier-doa/applications') && o.method == 'POST') {
      return (
        201,
        {
          'success': true,
          'data': {'application': app()},
        },
      );
    }
    if (p.endsWith('/courier-doa/applications') && o.method == 'GET') {
      return (
        200,
        {
          'success': true,
          'data': {
            'items': [
              {
                'id': 'app-9',
                'applicationNumber': 'DOA-2611-000009',
                'shipmentId': 'ship-9',
                'signName': 'Lezzet Restoran',
                'districtName': 'Kadıköy',
                'stage': 'CORRECTION',
                'status': {'code': 'CORRECTION', 'label': 'Düzeltme Bekliyor'},
                'statusLabel': 'Düzeltme Bekliyor',
                'updatedAt': '2026-11-30T11:05:00.000Z',
              },
            ],
            'nextCursor': null,
          },
        },
      );
    }
    if (p.endsWith('/courier-doa/corrections')) {
      return (
        200,
        {
          'success': true,
          'data': {
            'items': [
              {
                'id': 'c-1',
                'applicationId': 'app-9',
                'requestedAt': '2026-11-30T11:05:00.000Z',
                'items': [
                  {
                    'fieldCode': 'taxCertificate',
                    'label': 'Vergi levhası',
                    'reason': 'Okunaksız',
                    'resolved': false,
                  },
                ],
              },
            ],
          },
        },
      );
    }
    if (p.endsWith('/applications/app-1') && o.method == 'PATCH') {
      dataVersion += 1;
      return (
        200,
        {
          'success': true,
          'data': {
            'application': {
              ...app(),
              'warnings': ['DOA_TAX_TITLE_MISMATCH'],
            },
          },
        },
      );
    }
    if (p.endsWith('/applications/app-1/requirements')) {
      return (
        200,
        {
          'success': true,
          'data': {
            'catalogVersion': 'V1',
            'dataVersion': dataVersion,
            'fields': [],
            'evidence': [],
            'validationErrors': validationErrors,
            'allowedActions': ['EDIT', 'SUBMIT'],
          },
        },
      );
    }
    if (p.endsWith('/applications/app-1/submit')) {
      return (
        200,
        {
          'success': true,
          'data': {'application': app(status: 'DIGITAL_CONTROL')},
        },
      );
    }
    if (p.endsWith('/courier-doa/config')) {
      return (
        403,
        {
          'success': false,
          'error': {'code': 'DOA_NOT_ENABLED'},
        },
      );
    }
    if (p.contains('/courier-tasks/ship-1/evidence')) {
      return (
        201,
        {
          'success': true,
          'data': {
            'evidence': {'id': 'ev-1'},
          },
        },
      );
    }
    return (
      404,
      {
        'success': false,
        'error': {'code': 'NOT_FOUND'},
      },
    );
  }

  RequestOptions last(String method, String suffix) =>
      calls.lastWhere((c) => c.method == method && c.path.endsWith(suffix));
}

DoaDraft _filled() => DoaDraft(
  clientId: 'local-1',
  firmType: DoaFirmType.sole,
  businessType: 'Büfe',
  businessTypeCode: 'KIOSK',
  signName: 'TEST Büfe',
  legalName: 'Ali Demir',
  taxIdType: DoaTaxIdType.vkn,
  taxId: '9876543210',
  siteKind: DoaSiteKind.headquarters,
  cityId: 34,
  districtId: 421,
  neighborhoodId: 9001,
  city: 'İstanbul',
  district: 'Kadıköy',
  neighborhood: 'Caferağa',
  line: 'Moda Cad.',
  door: '4',
  lat: 40.98,
  lng: 29.02,
  locationSource: 'GPS',
  firstName: 'Ali',
  lastName: 'Demir',
  mobile: '+90 532 000 11 22',
  email: 'ali@example.com',
);

void main() {
  test('detay yanıtı uygulama modeline çevrilir', () {
    final app = doaFromServer({
      'id': 'a',
      'applicationNumber': 'DOA-2611-000421',
      'shipmentId': 's',
      'status': {'code': 'CORRECTION', 'label': 'Düzeltme Bekliyor'},
      'dataVersion': 5,
      'allowedActions': ['EDIT', 'SUBMIT'],
      'location': {
        'signName': 'Lezzet',
        'pointTypeCode': 'BRANCH',
        'branchName': 'Moda',
        'businessTypeCode': 'RESTAURANT',
      },
      'company': {
        'legalTitle': 'Lezzet A.Ş.',
        'taxNumber': '1234567890',
        'isSoleProprietor': false,
      },
      'contact': {'firstName': 'Ahmet', 'phone': '05321234567'},
      'timeline': [
        {
          'code': 'DIGITAL_CONTROL',
          'label': 'Dijital Kontrol',
          'state': 'ATTENTION',
          'at': '2026-11-30T11:05:00.000Z',
        },
      ],
      'correction': {
        'items': [
          {
            'fieldCode': 'taxCertificate',
            'label': 'Vergi levhası',
            'reason': 'Okunaksız',
            'resolved': false,
          },
        ],
      },
    });
    expect(app.number, 'DOA-2611-000421');
    expect(app.status, DoaStatus.needsDocument);
    expect(app.statusText, 'Düzeltme Bekliyor');
    expect(app.form.firmType, DoaFirmType.legal);
    expect(app.form.siteKind, DoaSiteKind.branch);
    expect(app.issues.single.slot, DoaSlot.taxPlate);
    expect(app.issues.single.title, 'Vergi levhası');
    expect(app.issues.single.label, 'Okunaksız');
    expect(app.timeline.single.state, 'ATTENTION');
    expect(app.remote, isTrue);
    expect(app.custodyWithCourier, isFalse);
  });

  test('işletme adımı ziyaret + taslak açar, sonra alanları yazar', () async {
    final server = _Server();
    final live = DoaLive(
      DoaApi(server.dio()),
      readBytes: (_) async => [1, 2, 3],
    );
    final res = await live.save(_filled(), 1);
    expect(res.draft.remoteId, 'app-1');
    expect(res.draft.shipmentId, 'ship-1');
    expect(res.draft.dataVersion, 2);
    expect(res.warnings, ['DOA_TAX_TITLE_MISMATCH']);
    final visit = server.last('POST', '/courier-doa/visits');
    final visitKey = visit.headers['Idempotency-Key'];
    final appKey = server
        .last('POST', '/courier-doa/applications')
        .headers['Idempotency-Key'];
    expect(visitKey, isNotEmpty);
    expect(appKey, isNot(visitKey));
    expect(res.draft.visitKey, visitKey);
    expect(res.draft.appKey, appKey);
    final body = visit.data as Map;
    expect(body['outcomeCode'], 'APPLICATION');
    expect((body['location'] as Map)['businessTypeCode'], 'KIOSK');
    final patch = server.last('PATCH', '/applications/app-1').data as Map;
    expect(patch['dataVersion'], 1);
    expect((patch['company'] as Map)['isSoleProprietor'], isTrue);
    expect((patch['company'] as Map)['taxNumber'], '9876543210');
    expect((patch['location'] as Map)['pointTypeCode'], 'HEAD_OFFICE');
  });

  test('sunucu mesajı ve alan kodu ayrışır', () {
    final e = DoaApiException.from(
      DioException(
        requestOptions: RequestOptions(path: '/'),
        response: Response(
          requestOptions: RequestOptions(path: '/'),
          statusCode: 422,
          data: {
            'error': {
              'code': 'DOA_FIELD_INVALID',
              'message': 'Tabela çok uzun.',
              'fieldCode': 'signName',
            },
          },
        ),
      ),
    );
    expect(e.message, 'Tabela çok uzun.');
    expect(e.fieldCode, 'signName');
    expect(
      DoaApiException('DOA_OPEN_APPLICATION_EXISTS', isMine: false).message,
      contains('merkez/şube seçimini kontrol et'),
    );
  });

  test('aynı gövde 503 sonrası aynı ziyaret anahtarını kullanır', () async {
    final server = _Server()..visitFailRemaining = 1;
    final live = DoaLive(DoaApi(server.dio()));
    DoaDraft draft = _filled();
    try {
      await live.save(draft, 1);
      fail('ilk deneme 503 dönmeli');
    } on DoaStepException catch (e) {
      expect(e.error.retryable, isTrue);
      draft = e.draft;
    }
    final res = await live.save(draft, 1);
    expect(res.draft.remoteId, 'app-1');
    final keys = [
      for (final c in server.calls)
        if (c.method == 'POST' && c.path.endsWith('/visits'))
          c.headers['Idempotency-Key'],
    ];
    expect(keys, [draft.visitKey, draft.visitKey]);
    expect(res.draft.appKey, isNot(res.draft.visitKey));
  });

  test('gövde değişince ziyaret anahtarı değişir', () async {
    final server = _Server()..visitFailRemaining = 1;
    final live = DoaLive(DoaApi(server.dio()));
    DoaDraft draft = _filled();
    try {
      await live.save(draft, 1);
    } on DoaStepException catch (e) {
      draft = e.draft;
    }
    final first = draft.visitKey;
    server.visitFailRemaining = 1;
    try {
      await live.save(draft.copyWith(signName: 'Başka Büfe'), 1);
    } on DoaStepException catch (e) {
      draft = e.draft;
    }
    expect(draft.visitKey, isNot(first));
  });

  test('açık başvuru yeniden gönderilmez', () async {
    final server = _Server()
      ..visitError = {
        'code': 'DOA_OPEN_APPLICATION_EXISTS',
        'message': 'Bu vergi numarasında açık başvuru var.',
        'isMine': false,
        'applicationId': 'app-9',
      };
    final live = DoaLive(DoaApi(server.dio()));
    await expectLater(
      live.save(_filled(), 1),
      throwsA(
        isA<DoaStepException>()
            .having((e) => e.error.isMine, 'isMine', isFalse)
            .having(
              (e) => e.error.message,
              'mesaj',
              'Bu vergi numarasında açık başvuru var.',
            ),
      ),
    );
    expect(server.calls.where((c) => c.path.endsWith('/visits')).length, 1);
  });

  test(
    'isMine ise mevcut başvuru kimliği döner ve ikinci POST olmaz',
    () async {
      final server = _Server()
        ..visitError = {
          'code': 'IDEMPOTENCY_KEY_REUSED',
          'message': 'Aynı anahtar farklı gövde.',
          'previousErrorCode': 'DOA_OPEN_APPLICATION_EXISTS',
          'previousErrorMessage': 'Bu VKN ile açık başvurun var.',
          'isMine': true,
          'applicationId': 'app-9',
        };
      final ctrl = DoaController(
        repository: DoaRepository(store: DoaStore(memoryOnly: true)),
        live: DoaLive(DoaApi(server.dio())),
      );
      await ctrl.refresh();
      ctrl.startVisit();
      final ok = await ctrl.saveStep(1);
      expect(ok, isFalse);
      expect(ctrl.openApplicationId, 'app-9');
      expect(ctrl.lastError, isNull);
      expect(
        server.calls
            .where((c) => c.method == 'POST' && c.path.endsWith('/visits'))
            .length,
        1,
      );
      expect(ctrl.fieldErrorCode, isNull);
      ctrl.dispose();
    },
  );

  test('lookup 10 haneli VKN’de bir kez gider', () async {
    final server = _Server()
      ..lookupData = {
        'applicationId': 'app-9',
        'isMine': false,
        'message': 'Bu numarada açık başvuru var.',
      };
    final ctrl = DoaController(
      repository: DoaRepository(store: DoaStore(memoryOnly: true)),
      live: DoaLive(DoaApi(server.dio())),
    );
    await ctrl.refresh();
    ctrl.startVisit();
    int lookups() => server.calls
        .where((c) => c.method == 'POST' && c.path.endsWith('/lookup'))
        .length;
    ctrl.edit(ctrl.draft!.copyWith(taxId: '1111111111'));
    await ctrl.pendingLookup;
    expect(lookups(), 1);
    expect(ctrl.fieldErrorCode, 'taxNumber');
    expect(ctrl.fieldErrorText, 'Bu numarada açık başvuru var.');
    ctrl.edit(ctrl.draft!.copyWith(signName: 'Başka'));
    await ctrl.pendingLookup;
    expect(lookups(), 1);
    ctrl.edit(ctrl.draft!.copyWith(taxId: '2222222222'));
    await ctrl.pendingLookup;
    expect(lookups(), 2);
    ctrl.dispose();
  });

  test('adres ve yetkili adımları sözleşmedeki alanları gönderir', () {
    final d = _filled();
    final address = DoaLive.patchBody(d, 2)['location'] as Map;
    expect(address['districtId'], 421);
    expect(address['neighborhoodId'], 9001);
    expect(address['addressLine'], 'Moda Cad. No:4');
    expect(address['locationSourceCode'], 'GPS');
    final moved =
        DoaLive.patchBody(
              d.copyWith(locationSource: 'MANUAL_PIN'),
              2,
            )['location']
            as Map;
    expect(moved['locationSourceCode'], 'MANUAL_PIN');
    final contact = DoaLive.patchBody(d, 3)['contact'] as Map;
    expect(contact['phone'], '05320001122');
    expect(doaPhone('0532 000 11 22'), '05320001122');
    expect(doaPhone('5320001122'), '05320001122');
  });

  test(
    'gönderim: eksik varsa durur, eksik kalmayınca kontrole gider',
    () async {
      final server = _Server()
        ..validationErrors = [
          {'code': 'DOA_EVIDENCE_REQUIRED', 'fieldCode': 'annexB'},
        ];
      final live = DoaLive(DoaApi(server.dio()));
      final d = _filled().copyWith(
        remoteId: 'app-1',
        shipmentId: 'ship-1',
        dataVersion: 3,
      );
      await expectLater(
        live.submit(d),
        throwsA(
          isA<DoaApiException>().having((e) => e.validationErrors, 'eksik', [
            'annexB',
          ]),
        ),
      );
      expect(doaStepForField('annexB'), 6);
      expect(doaFieldLabel('annexB'), 'imzalı ek-b');
      server.validationErrors = [];
      final app = await live.submit(d);
      expect(app.status, DoaStatus.digitalReview);
      expect(
        server.last('POST', '/submit').headers['Idempotency-Key'],
        isNotNull,
      );
    },
  );

  test('fotoğraf belge koduyla kanıt ucuna yüklenir', () async {
    final server = _Server();
    final live = DoaLive(
      DoaApi(server.dio()),
      readBytes: (_) async => [1, 2, 3],
    );
    await live.upload(
      shipmentId: 'ship-1',
      requirementCode: 'signboardPhoto',
      path: 'x.jpg',
    );
    final call = server.last('POST', '/courier-tasks/ship-1/evidence');
    final form = call.data as FormData;
    final fields = {for (final f in form.fields) f.key: f.value};
    expect(fields['evidenceType'], 'PHOTO');
    expect(fields['requirementCode'], 'signboardPhoto');
    expect(call.headers['Idempotency-Key'], isNotNull);
  });

  test('canlı liste düzeltme gerekçelerini taşır; yetkisiz hesapta config hata verir', () async {
    final server = _Server();
    final ctrl = DoaController(
      repository: DoaRepository(store: DoaStore(memoryOnly: true)),
      live: DoaLive(DoaApi(server.dio())),
    );
    await ctrl.refresh();
    final app = ctrl.visits.single;
    expect(app.number, 'DOA-2611-000009');
    expect(app.issues.single.label, 'Okunaksız');
    expect(ctrl.counts.returned, 1);
    await expectLater(
      DoaApi(server.dio()).config(),
      throwsA(
        isA<DoaApiException>().having((e) => e.notEnabled, 'yetki', isTrue),
      ),
    );
  });

  test('kaynağı belli olmayan konum ziyarete ve adrese gitmez', () {
    final fake = DoaDraft(
      signName: 'Eski Taslak',
      lat: 40.986431,
      lng: 29.025327,
    );
    final visit = DoaLive.visitBody(
      fake,
      'APPLICATION',
      visitedAt: '2026-12-08T09:00:00.000Z',
    );
    expect(visit.containsKey('latitude'), isFalse);
    expect(
      (visit['location'] as Map).containsKey('locationSourceCode'),
      isFalse,
    );
    final address = DoaLive.patchBody(fake, 2)['location'] as Map;
    expect(address.containsKey('latitude'), isFalse);
    expect(fake.hasLocation, isFalse);
  });

  test('yeni ziyaret sabit koordinatla başlamaz, GPS okununca dolar', () async {
    final ctrl = DoaController(
      repository: DoaRepository(store: DoaStore(memoryOnly: true)),
    )..locate = () async => (lat: 41.01, lng: 28.97, accuracy: 8.0);
    ctrl.startVisit();
    expect(ctrl.draft!.lat, isNull);
    await ctrl.pendingLocate;
    expect(ctrl.draft!.lat, 41.01);
    expect(ctrl.draft!.locationSource, 'GPS');
    ctrl.dispose();
  });

  test('lookup sözleşme yanıtı: başkasının açık başvurusu uyarı verir', () {
    final other = openApplicationFrom({
      'hasOpenApplication': true,
      'myApplicationId': null,
    });
    expect(other, isNotNull);
    expect(other!.isMine, isFalse);
    expect(other.applicationId, isNull);
    expect(other.message, contains('başka bir kuryenin'));
    final mine = openApplicationFrom({
      'hasOpenApplication': true,
      'myApplicationId': 'app-7',
    });
    expect(mine!.isMine, isTrue);
    expect(mine.applicationId, 'app-7');
    expect(
      openApplicationFrom({
        'hasOpenApplication': false,
        'myApplicationId': null,
      }),
      isNull,
    );
  });

  test('TCKN türü PATCH gövdesinde ve sunucudan okunur', () {
    final d = _filled().copyWith(
      taxIdType: DoaTaxIdType.tckn,
      taxId: '12345678901',
    );
    final company = DoaLive.patchBody(d, 1)['company'] as Map;
    expect(company['taxNumberType'], 'tckn');
    expect(company['taxNumber'], '12345678901');
    final app = doaFromServer({
      'id': 'a',
      'applicationNumber': 'DOA-2612-000001',
      'referenceNumber': 'HRK-2612-000421',
      'barcodePayload': 'HRK-2612-000421',
      'status': {'code': 'DIGITAL_CONTROL'},
      'company': {'taxNumber': '123******01', 'taxNumberType': 'tckn'},
      'location': {'signName': 'X', 'latitude': 41.0, 'longitude': 29.0},
    });
    expect(app.number, 'HRK-2612-000421');
    expect(app.barcode, 'HRK-2612-000421');
    expect(app.form.taxIdType, DoaTaxIdType.tckn);
    expect(app.form.locationSource, 'GPS');
  });

  test('başvurusuz ziyaret sonucu tek POST ile kaydedilir', () async {
    final server = _Server();
    final ctrl = DoaController(
      repository: DoaRepository(store: DoaStore(memoryOnly: true)),
      live: DoaLive(DoaApi(server.dio())),
    )..locate = () async => (lat: 41.0, lng: 29.0, accuracy: 6.0);
    await ctrl.refresh();
    ctrl.startVisit();
    await ctrl.pendingLocate;
    ctrl.edit(ctrl.draft!.copyWith(signName: 'Kapalı Büfe'));
    final ok = await ctrl.recordVisit(
      outcomeCode: 'CLOSED',
      note: 'Kepenk kapalı',
    );
    expect(ok, isTrue);
    expect(ctrl.draft, isNull);
    final visits = server.calls
        .where((c) => c.method == 'POST' && c.path.endsWith('/visits'))
        .toList();
    expect(visits, hasLength(1));
    final body = visits.single.data as Map;
    expect(body['outcomeCode'], 'CLOSED');
    expect(body['note'], 'Kepenk kapalı');
    expect(body['latitude'], 41.0);
    expect((body['location'] as Map)['locationSourceCode'], 'GPS');
    expect(
      server.calls.where(
        (c) =>
            c.method == 'POST' && c.path.endsWith('/courier-doa/applications'),
      ),
      isEmpty,
    );
    ctrl.dispose();
  });

  test(
    'internet yokken ziyaret bekler, aynı anahtar ve saatle gider',
    () async {
      final server = _Server()..visitFailRemaining = 1;
      final store = DoaStore(memoryOnly: true);
      final ctrl = DoaController(
        repository: DoaRepository(store: store),
        live: DoaLive(DoaApi(server.dio())),
      );
      await ctrl.refresh();
      ctrl.startVisit();
      ctrl.edit(ctrl.draft!.copyWith(signName: 'Yetkilisiz Kafe'));
      final ok = await ctrl.recordVisit(outcomeCode: 'CONTACT_ABSENT');
      expect(ok, isTrue);
      expect(ctrl.pendingVisitCount, 1);
      expect(ctrl.notice, contains('bağlantı gelince'));
      await ctrl.flushPendingVisits();
      expect(ctrl.pendingVisitCount, 0);
      final visits = server.calls
          .where((c) => c.method == 'POST' && c.path.endsWith('/visits'))
          .toList();
      expect(visits, hasLength(2));
      expect(
        visits[0].headers['Idempotency-Key'],
        visits[1].headers['Idempotency-Key'],
      );
      expect(
        (visits[0].data as Map)['visitedAt'],
        (visits[1].data as Map)['visitedAt'],
      );
      ctrl.dispose();
    },
  );

  test('48 saatten eski bekleyen ziyaret gönderilmez', () async {
    final server = _Server();
    final store = DoaStore(memoryOnly: true);
    await store.addPendingVisit('k-old', {
      'location': {'signName': 'Eski'},
      'outcomeCode': 'CLOSED',
      'visitedAt': DateTime.now()
          .toUtc()
          .subtract(const Duration(hours: 50))
          .toIso8601String(),
    });
    final ctrl = DoaController(
      repository: DoaRepository(store: store),
      live: DoaLive(DoaApi(server.dio())),
    );
    await ctrl.refresh();
    await ctrl.flushPendingVisits();
    expect(store.pendingVisits, isEmpty);
    expect(
      server.calls.where(
        (c) => c.method == 'POST' && c.path.endsWith('/visits'),
      ),
      isEmpty,
    );
    expect(ctrl.takeError(), contains('48 saat'));
    ctrl.dispose();
  });

  test('ziyaret sonuçları katalogdan, yoksa varsayılan', () {
    expect(DoaLive.visitOutcomes(null).map((o) => o.code), [
      'NOT_INTERESTED',
      'CLOSED',
      'CONTACT_ABSENT',
    ]);
    final fromConfig = DoaLive.visitOutcomes({
      'options': {
        'visitOutcome': [
          {'code': 'APPLICATION', 'label': 'Başvuru alınacak'},
          {'code': 'CLOSED', 'label': 'Kapalı'},
        ],
      },
    });
    expect(fromConfig.map((o) => o.code), ['CLOSED']);
  });
}
