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
    if (p.endsWith('/courier-doa/visits') && o.method == 'POST') {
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
    expect(visit.headers['Idempotency-Key'], 'doa-visit-local-1');
    final body = visit.data as Map;
    expect(body['outcomeCode'], 'APPLICATION');
    expect((body['location'] as Map)['businessTypeCode'], 'KIOSK');
    final patch = server.last('PATCH', '/applications/app-1').data as Map;
    expect(patch['dataVersion'], 1);
    expect((patch['company'] as Map)['isSoleProprietor'], isTrue);
    expect((patch['company'] as Map)['taxNumber'], '9876543210');
    expect((patch['location'] as Map)['pointTypeCode'], 'HEAD_OFFICE');
  });

  test('adres ve yetkili adımları sözleşmedeki alanları gönderir', () {
    final d = _filled();
    final address = DoaLive.patchBody(d, 2)['location'] as Map;
    expect(address['districtId'], 421);
    expect(address['neighborhoodId'], 9001);
    expect(address['addressLine'], 'Moda Cad. No:4');
    expect(address['locationSourceCode'], 'MANUAL_PIN');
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
}
