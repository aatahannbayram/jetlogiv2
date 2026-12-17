import 'dart:async';

import 'package:dijigoo_kurye/doa/doa_api.dart';
import 'package:dijigoo_kurye/doa/doa_controller.dart';
import 'package:dijigoo_kurye/doa/doa_live.dart';
import 'package:dijigoo_kurye/doa/doa_models.dart';
import 'package:dijigoo_kurye/doa/doa_repository.dart';
import 'package:dijigoo_kurye/doa/doa_shell.dart';
import 'package:dijigoo_kurye/doa/doa_store.dart';
import 'package:dijigoo_kurye/doa/doa_wizard.dart';
import 'package:dijigoo_kurye/launchers.dart';
import 'package:dijigoo_kurye/side_window.dart';
import 'package:dijigoo_kurye/session.dart';
import 'package:dijigoo_kurye/widgets.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart';

/// Plan "DOA 1.19 ve DBYS": kimlik iki yüz, HORECA gözlemleri, DBYS ön
/// kaydı. Canlıya gidilmez; sahte sunucu sözleşmedeki (courier.yaml
/// 1.21.0) örnek yanıtları döner. Adres örneği bilerek dbys.gov.tr değil:
/// uygulama sunucunun verdiği adresi kullanmalı.

const _dbysUrl = 'https://ornek.test/on-kayit?reset=1&step=1';
const _dbysSteps = [
  'İşletmeye uygun faaliyet alanını seçin.',
  'Firma vergi kimlik numarasını ve yetkilinin e-posta adresini girin.',
  'Doğrulama kodu yetkilinin e-postasına gelir; kodu yetkiliden alın.',
  'Kullanıcı Beyanı ve KVKK onay kutularını yetkili kendisi işaretler.',
];

Map<String, dynamic> _config({bool dbys = true}) => {
  'businessTypes': [
    {'code': 'RESTAURANT', 'label': 'Restoran'},
    {'code': 'MARKET', 'label': 'Market'},
  ],
  'options': {
    'employeeRange': [
      {'code': 'LT_4', 'label': '4\'ten az'},
      {'code': 'FROM_4_TO_7', 'label': '4-7'},
      {'code': 'NOT_OBTAINED', 'label': 'Alınamadı'},
    ],
    'tableRange': [
      {'code': 'LT_5', 'label': '5\'ten az'},
      {'code': 'FROM_5_TO_9', 'label': '5-9'},
    ],
    'areaRange': [
      {'code': 'LT_20', 'label': '20 m² altı'},
      {'code': 'FROM_20_TO_49', 'label': '20-49 m²'},
    ],
    'branchCount': [
      {'code': 'LT_3', 'label': '1-2 şube'},
    ],
  },
  'dbysRegistration': dbys
      ? {'url': _dbysUrl, 'openIn': 'IN_APP_BROWSER', 'steps': _dbysSteps}
      : null,
};

Map<String, dynamic> _identity(int minCount, int count) => {
  'code': 'identityCard',
  'label': 'Yetkili kimliği',
  'required': true,
  'minCount': minCount,
  'count': count,
};

Map<String, dynamic> _requirements({
  int identityMin = 1,
  int identityCount = 0,
  bool horeca = false,
  List<Map<String, dynamic>> errors = const [],
}) => {
  'catalogVersion': 'V1',
  'dataVersion': 3,
  'fields': [
    {'code': 'legalTitle', 'required': true, 'filled': true},
    if (horeca) ...[
      {'code': 'employeeRange', 'required': true, 'filled': false},
      {'code': 'tableRange', 'required': true, 'filled': false},
      {'code': 'areaRange', 'required': true, 'filled': false},
    ] else
      {'code': 'employeeRange', 'required': false, 'filled': false},
  ],
  'evidence': [
    {
      'code': 'taxCertificate',
      'label': 'Vergi levhası',
      'required': true,
      'minCount': 1,
      'count': 0,
    },
    _identity(identityMin, identityCount),
  ],
  'validationErrors': errors,
  'allowedActions': ['EDIT', 'SUBMIT'],
};

class _Server {
  final calls = <RequestOptions>[];
  Map<String, dynamic> req = _requirements();

  /// Gönderim bu hatayla döner.
  (int, Map<String, dynamic>)? submitError;

  /// İlk n kanıt yüklemesi 503.
  int evidenceFail = 0;

  List<RequestOptions> get patches => [
    for (final c in calls)
      if (c.method == 'PATCH') c,
  ];

  List<RequestOptions> get evidencePosts => [
    for (final c in calls)
      if (c.method == 'POST' && c.path.endsWith('/evidence')) c,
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
    if (p.endsWith('/courier-doa/visits') && o.method == 'POST') {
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
      return (
        200,
        ok({
          'application': {'id': 'app-1', 'dataVersion': 2},
        }),
      );
    }
    if (p.endsWith('/applications/app-1/requirements')) {
      return (200, ok(req));
    }
    if (p.endsWith('/applications/app-1/submit')) {
      if (submitError case final e?) return (e.$1, e.$2);
      return (
        200,
        ok({
          'application': {
            'id': 'app-1',
            'status': {'code': 'DIGITAL_CONTROL'},
          },
        }),
      );
    }
    if (p.endsWith('/evidence') && o.method == 'POST') {
      if (evidenceFail > 0) {
        evidenceFail--;
        return (
          503,
          {
            'success': false,
            'error': {'code': 'UPSTREAM'},
          },
        );
      }
      return (
        201,
        ok({
          'evidence': {'id': 'ev-${evidencePosts.length}'},
        }),
      );
    }
    if (p.endsWith('/courier-doa/applications') && o.method == 'GET') {
      return (200, ok({'items': <Object>[]}));
    }
    return (200, ok(<String, Object>{}));
  }
}

String _field(RequestOptions o, String name) =>
    (o.data as FormData).fields.firstWhere((f) => f.key == name).value;

/// Okuma sırası = yükleme sırası. [gate] dolu yol tamamlanana kadar bekler.
class _Reader {
  final order = <String>[];
  final gates = <String, Completer<void>>{};

  Future<List<int>> call(String path) async {
    order.add(path);
    final gate = gates[path];
    if (gate != null) await gate.future;
    return [1, 2, 3];
  }
}

DoaController _live(
  _Server server, {
  _Reader? reader,
  Map<String, dynamic>? config,
}) => DoaController(
  repository: DoaRepository(store: DoaStore(memoryOnly: true)),
  live: DoaLive(DoaApi(server.dio()), readBytes: (reader ?? _Reader()).call),
  config: config ?? _config(),
)..locate = () async => (lat: 41.0, lng: 29.0, accuracy: 6.0);

/// Sunucuda açılmış taslak (ziyaret + başvuru), işletme adımı dolu.
Future<DoaController> _opened(
  _Server server, {
  _Reader? reader,
  String businessTypeCode = 'MARKET',
}) async {
  final ctrl = _live(server, reader: reader);
  await ctrl.refresh();
  ctrl.startVisit();
  await ctrl.pendingLocate;
  ctrl.edit(_business(ctrl.draft!, code: businessTypeCode));
  return ctrl;
}

DoaDraft _business(DoaDraft d, {String code = 'MARKET'}) => d.copyWith(
  firmType: DoaFirmType.sole,
  signName: 'Sahil Büfe',
  legalName: 'Ali Demir',
  taxIdType: DoaTaxIdType.vkn,
  taxId: '9876543210',
  businessType: code == 'MARKET' ? 'Market' : 'Restoran',
  businessTypeCode: code,
  siteKind: DoaSiteKind.headquarters,
);

DoaDraft _ready({int? identityMin, String taxId = '9876543210'}) => DoaDraft(
  firmType: DoaFirmType.sole,
  signName: 'Sahil Büfe',
  legalName: 'Ali Demir',
  taxIdType: DoaTaxIdType.vkn,
  taxId: taxId,
  businessType: 'Market',
  businessTypeCode: 'MARKET',
  siteKind: DoaSiteKind.headquarters,
  city: 'İstanbul',
  district: 'Kadıköy',
  neighborhood: 'Caferağa',
  line: 'Moda Cad. No:4',
  lat: 41,
  lng: 29,
  locationSource: 'GPS',
  firstName: 'Ali',
  lastName: 'Demir',
  mobile: '05321234567',
  email: 'ali@ornek.com',
  identityMinCount: identityMin,
);

/// Ağsız denetleyici (ekran testleri): taslak ve katalog elle verilir.
DoaController _demo(DoaDraft draft, {Map<String, dynamic>? config}) {
  final ctrl = DoaController(
    repository: DoaRepository(store: DoaStore(memoryOnly: true)),
    config: config ?? _config(),
  );
  ctrl.draft = draft;
  return ctrl;
}

Future<void> _wizard(WidgetTester tester, DoaController ctrl, int step) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  // Önceki sihirbazın durumu taşınmasın.
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    ProviderScope(
      overrides: [doaProvider.overrideWith((ref) => ctrl)],
      child: MaterialApp(home: DoaWizardScreen(initialStep: step)),
    ),
  );
  await tester.pumpAndSettle();
}

DgButton _button(WidgetTester tester, String key) =>
    tester.widget<DgButton>(find.byKey(Key(key)));

void main() {
  group('1. kimlik, minCount yanıttan', () {
    test('minCount 2: ön yüz ve arka yüz ayrı zorunlu yuva', () async {
      final server = _Server()..req = _requirements(identityMin: 2);
      final ctrl = await _opened(server);
      expect(await ctrl.saveStep(1), isTrue);
      final d = ctrl.draft!;
      expect(d.identityTwoSided, isTrue);
      expect(d.requiredDocSlots, [
        DoaSlot.taxPlate,
        DoaSlot.idCombined,
        DoaSlot.idBack,
      ]);
      expect(doaSlotTitle(DoaSlot.idCombined, d), 'Kimlik ön yüzü');
      expect(doaSlotTitle(DoaSlot.idBack, d), 'Kimlik arka yüzü');
      expect(doaEvidenceCodes[DoaSlot.idBack], 'identityCard');
      ctrl.edit(
        d.copyWith(
          files: {
            DoaSlot.taxPlate: const DoaAsset(path: 'remote://taxCertificate'),
            DoaSlot.idCombined: const DoaAsset(path: 'remote://identityCard'),
          },
        ),
      );
      expect(ctrl.draft!.documentsOk, isFalse);
    });

    test('minCount 1 (eski taslak): tek yuva kalır', () async {
      final server = _Server()..req = _requirements(identityMin: 1);
      final ctrl = await _opened(server);
      expect(await ctrl.saveStep(1), isTrue);
      final d = ctrl.draft!;
      expect(d.identityMinCount, 1);
      expect(d.identityTwoSided, isFalse);
      expect(d.requiredDocSlots, [DoaSlot.taxPlate, DoaSlot.idCombined]);
      expect(slotLabel(DoaSlot.idCombined), 'Kimlik, ön ve arka (tek kare)');
      ctrl.edit(
        d.copyWith(
          files: {
            DoaSlot.taxPlate: const DoaAsset(path: 'a.jpg'),
            DoaSlot.idCombined: const DoaAsset(path: 'b.jpg'),
          },
        ),
      );
      expect(ctrl.draft!.documentsOk, isTrue);
    });

    test('şahıs işletmesi tek başına sayıyı 2 yapmaz', () {
      final d = _ready();
      expect(d.firmType, DoaFirmType.sole);
      expect(d.identityMinCount, isNull);
      expect(d.requiredDocSlots, isNot(contains(DoaSlot.idBack)));
    });

    test('taslak yeniden açılınca: tek uzak dosya yalnız ön yüzü doldurur', () {
      final ctrl = _demo(_ready().copyWith(remoteId: 'app-1'));
      ctrl.applyRequirements(
        'app-1',
        _requirements(identityMin: 2, identityCount: 1),
      );
      final d = ctrl.draft!;
      expect(d.files[DoaSlot.idCombined]?.isRemote, isTrue);
      expect(d.files.containsKey(DoaSlot.idBack), isFalse);
      expect(d.documentsOk, isFalse);
    });

    test('taslak yeniden açılınca: iki uzak dosya iki yüzü doldurur', () {
      final ctrl = _demo(_ready().copyWith(remoteId: 'app-1'));
      ctrl.applyRequirements(
        'app-1',
        _requirements(identityMin: 2, identityCount: 2),
      );
      final d = ctrl.draft!;
      expect(d.files[DoaSlot.idCombined]?.isRemote, isTrue);
      expect(d.files[DoaSlot.idBack]?.isRemote, isTrue);
      expect(
        d.files[DoaSlot.idCombined]!.path,
        isNot(d.files[DoaSlot.idBack]!.path),
      );
    });

    test('taslak kaydedilip açılınca kimlik sayısı korunur', () async {
      final store = DoaStore(memoryOnly: true);
      await store.save(_ready(identityMin: 2));
      final loaded = store.drafts.single;
      expect(loaded.identityMinCount, 2);
      expect(loaded.requiredDocSlots, contains(DoaSlot.idBack));
    });

    test('arka yüz ön yüzden sonra, ikisi de identityCard ile ayrı', () async {
      final reader = _Reader()..gates['on.jpg'] = Completer<void>();
      final server = _Server()..req = _requirements(identityMin: 2);
      final ctrl = await _opened(server, reader: reader);
      expect(await ctrl.saveStep(1), isTrue);
      final d = ctrl.draft!;
      ctrl.edit(
        d.copyWith(files: {DoaSlot.idCombined: const DoaAsset(path: 'on.jpg')}),
      );
      await Future<void>.delayed(Duration.zero);
      ctrl.edit(
        ctrl.draft!.copyWith(
          files: {
            ...ctrl.draft!.files,
            DoaSlot.idBack: const DoaAsset(path: 'arka.jpg'),
          },
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      // Ön yüz bitmeden arka yüz okunmaz bile.
      expect(reader.order, ['on.jpg']);
      reader.gates['on.jpg']!.complete();
      for (var i = 0; i < 20 && server.evidencePosts.length < 2; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await ctrl.pendingUploads;
      expect(reader.order, ['on.jpg', 'arka.jpg']);
      expect(server.evidencePosts, hasLength(2));
      for (final post in server.evidencePosts) {
        expect(_field(post, 'requirementCode'), 'identityCard');
      }
    });

    test(
      'ön yüz yüklenemezse arka yüz bekler, Devam Et sırayla dener',
      () async {
        final reader = _Reader();
        final server = _Server()
          ..req = _requirements(identityMin: 2)
          ..evidenceFail = 1;
        final ctrl = await _opened(server, reader: reader);
        expect(await ctrl.saveStep(1), isTrue);
        ctrl.edit(
          ctrl.draft!.copyWith(
            files: {DoaSlot.idCombined: const DoaAsset(path: 'on.jpg')},
          ),
        );
        await ctrl.pendingUploads;
        await Future<void>.delayed(Duration.zero);
        expect(ctrl.failedUploads, 1);
        ctrl.edit(
          ctrl.draft!.copyWith(
            files: {
              ...ctrl.draft!.files,
              DoaSlot.idBack: const DoaAsset(path: 'arka.jpg'),
            },
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(reader.order, ['on.jpg'], reason: 'arka yüz öne geçmez');
        expect(ctrl.failedUploads, 2);
        expect(await ctrl.saveStep(5), isTrue);
        expect(reader.order, ['on.jpg', 'on.jpg', 'arka.jpg']);
        expect(ctrl.failedUploads, 0);
      },
    );

    test(
      'eksik gönderim: DOA_EVIDENCE_REQUIRED identityCard kimliğe bağlanır',
      () async {
        final server = _Server()..req = _requirements(identityMin: 1);
        final ctrl = await _opened(server);
        expect(await ctrl.saveStep(1), isTrue);
        expect(ctrl.draft!.identityTwoSided, isFalse);
        // Bu arada sunucu iki yüz ister; ön kontrol yanıtı ekrana taşınır.
        server.req = _requirements(
          identityMin: 2,
          identityCount: 1,
          errors: [
            {'code': 'DOA_EVIDENCE_REQUIRED', 'fieldCode': 'identityCard'},
          ],
        );
        expect(await ctrl.submitAsync(), isNull);
        expect(ctrl.missingFields, ['identityCard']);
        expect(ctrl.draft!.identityTwoSided, isTrue);
        expect(doaStepForField('identityCard'), 5);
      },
    );

    test('sunucu 422 DOA_EVIDENCE_REQUIRED: alan kodu kimlikte', () async {
      final server = _Server()
        ..submitError = (
          422,
          {
            'success': false,
            'error': {
              'code': 'DOA_EVIDENCE_REQUIRED',
              'fieldCode': 'identityCard',
              'message': 'Kimliğin arka yüzü eksik.',
            },
          },
        );
      final ctrl = await _opened(server);
      expect(await ctrl.saveStep(1), isTrue);
      expect(await ctrl.submitAsync(), isNull);
      expect(ctrl.missingFields, ['identityCard']);
      expect(ctrl.fieldErrorCode, 'identityCard');
    });

    testWidgets('ekran: iki yuva, arka yüz ön yüzden önce açılmaz', (
      tester,
    ) async {
      final ctrl = _demo(_ready(identityMin: 2));
      await _wizard(tester, ctrl, 5);
      expect(find.text('Kimlik ön yüzü'), findsOneWidget);
      expect(find.text('Kimlik arka yüzü'), findsOneWidget);
      expect(find.text('Önce ön yüzü çek.'), findsOneWidget);
      expect(_button(tester, 'doa-capture-idBack').onPressed, isNull);
      await tester.tap(find.byKey(const Key('doa-capture-idCombined')));
      await tester.pumpAndSettle();
      expect(ctrl.draft!.files.containsKey(DoaSlot.idCombined), isTrue);
      expect(_button(tester, 'doa-capture-idBack').onPressed, isNotNull);
      // Her yüz tek fotoğraf: kimlikte "Sayfa Ekle" yok.
      expect(find.byKey(const Key('doa-add-page-idCombined')), findsNothing);
    });

    testWidgets('ekran: minCount 1 ise bugünkü tek yuva', (tester) async {
      final ctrl = _demo(_ready(identityMin: 1));
      await _wizard(tester, ctrl, 5);
      expect(find.text('Kimlik, ön ve arka (tek kare)'), findsOneWidget);
      expect(find.byKey(const Key('doa-doc-idBack')), findsNothing);
    });

    testWidgets('ekran: eksik kimlik uyarısı eksik yüzün altında', (
      tester,
    ) async {
      final ctrl = _demo(
        _ready(
          identityMin: 2,
        ).copyWith(files: {DoaSlot.idCombined: const DoaAsset(path: 'on.jpg')}),
      );
      ctrl.missingFields = ['identityCard'];
      await _wizard(tester, ctrl, 5);
      expect(find.byKey(const Key('doa-doc-error-idBack')), findsOneWidget);
      expect(find.byKey(const Key('doa-doc-error-idCombined')), findsNothing);
    });
  });

  group('2. HORECA gözlemleri', () {
    test('seçenekler katalogdan; Alınamadı yalnız çalışan sayısında', () {
      final options = DoaLive.observationOptions(_config());
      expect(options['employeeRange']!.map((o) => o.code), [
        'LT_4',
        'FROM_4_TO_7',
        'NOT_OBTAINED',
      ]);
      expect(options['employeeRange']!.last.label, 'Alınamadı');
      final noLabel = DoaLive.observationOptions({
        'options': {
          'employeeRange': [
            {'code': 'NOT_OBTAINED'},
          ],
          'tableRange': [
            {'code': 'LT_5', 'label': '5\'ten az'},
            {'code': 'NOT_OBTAINED', 'label': 'Alınamadı'},
          ],
        },
      });
      expect(noLabel['employeeRange']!.single.label, 'Alınamadı');
      expect(noLabel['tableRange']!.map((o) => o.code), ['LT_5']);
      expect(DoaLive.observationOptions(null), isEmpty);
    });

    test(
      'zorunlu alan gelince sorulur, seçilen kodlar PATCH gövdesinde',
      () async {
        final server = _Server()..req = _requirements(horeca: true);
        final ctrl = await _opened(server, businessTypeCode: 'RESTAURANT');
        expect(await ctrl.saveStep(1), isFalse, reason: 'sorular cevapsız');
        expect(ctrl.draft!.requiredObservations, [
          'employeeRange',
          'tableRange',
          'areaRange',
        ]);
        expect(ctrl.draft!.businessOk, isFalse);
        expect(ctrl.takeError(), contains('gözlem'));
        ctrl.edit(
          ctrl.draft!.copyWith(
            observations: {
              'employeeRange': 'NOT_OBTAINED',
              'tableRange': 'FROM_5_TO_9',
              'areaRange': 'LT_20',
            },
          ),
        );
        expect(ctrl.draft!.businessOk, isTrue);
        expect(await ctrl.saveStep(1), isTrue);
        final body = server.patches.last.data as Map;
        expect(body['observations'], {
          'employeeRange': 'NOT_OBTAINED',
          'tableRange': 'FROM_5_TO_9',
          'areaRange': 'LT_20',
        });
      },
    );

    test('alan zorunlu gelmezse sorulmaz, gövdeye de girmez', () async {
      final server = _Server()..req = _requirements();
      final ctrl = await _opened(server);
      expect(await ctrl.saveStep(1), isTrue);
      expect(ctrl.draft!.requiredObservations, isEmpty);
      expect(
        (server.patches.last.data as Map).containsKey('observations'),
        isFalse,
      );
    });

    test('işletme türü değişince zorunlu gözlemler yeniden okunur', () async {
      final server = _Server()..req = _requirements(horeca: true);
      final ctrl = await _opened(server, businessTypeCode: 'RESTAURANT');
      await ctrl.saveStep(1);
      expect(ctrl.draft!.requiredObservations, isNotEmpty);
      ctrl.edit(
        ctrl.draft!.copyWith(
          businessType: 'Market',
          businessTypeCode: 'MARKET',
        ),
      );
      expect(ctrl.draft!.requiredObservations, isEmpty);
      server.req = _requirements();
      expect(await ctrl.saveStep(1), isTrue);
      expect(ctrl.draft!.requiredObservations, isEmpty);
    });

    test(
      'DOA_FIELD_REQUIRED: kod ilgili soruya ve işletme adımına gider',
      () async {
        final server = _Server()..req = _requirements();
        final ctrl = await _opened(server);
        expect(await ctrl.saveStep(1), isTrue);
        server.req = _requirements(
          horeca: true,
          errors: [
            {'code': 'DOA_FIELD_REQUIRED', 'fieldCode': 'employeeRange'},
          ],
        );
        expect(await ctrl.submitAsync(), isNull);
        expect(ctrl.missingFields, ['employeeRange']);
        expect(ctrl.draft!.requiredObservations, contains('employeeRange'));
        expect(doaStepForField('employeeRange'), 1);
      },
    );

    test('branchCount okunur ama soru olmaz', () {
      final ctrl = _demo(_ready());
      expect(ctrl.observationOptions.keys, isNot(contains('branchCount')));
    });

    testWidgets('ekran: sorular işletme adımında, seçenekler yanıttan', (
      tester,
    ) async {
      final ctrl = _demo(
        _ready().copyWith(
          requiredObservations: ['employeeRange', 'tableRange', 'areaRange'],
        ),
      );
      await _wizard(tester, ctrl, 1);
      expect(find.text('Çalışan sayısı'), findsOneWidget);
      expect(find.text('Masa sayısı'), findsOneWidget);
      expect(find.text('İşletme alanı'), findsOneWidget);
      final notObtained = find.byKey(
        const Key('doa-obs-employeeRange-NOT_OBTAINED'),
      );
      expect(find.text('Alınamadı'), findsOneWidget);
      await tester.ensureVisible(notObtained);
      await tester.pumpAndSettle();
      await tester.tap(notObtained);
      await tester.pump();
      expect(ctrl.draft!.observations['employeeRange'], 'NOT_OBTAINED');
    });

    testWidgets('ekran: alan gelmezse soru yok', (tester) async {
      final ctrl = _demo(_ready());
      await _wizard(tester, ctrl, 1);
      expect(find.byKey(const Key('doa-observations')), findsNothing);
      expect(find.text('Çalışan sayısı'), findsNothing);
    });

    testWidgets('ekran: boş zorunlu alanın uyarısı sorunun altında', (
      tester,
    ) async {
      final ctrl = _demo(
        _ready().copyWith(
          requiredObservations: ['employeeRange', 'tableRange', 'areaRange'],
          observations: {'tableRange': 'LT_5', 'areaRange': 'LT_20'},
        ),
      );
      ctrl.missingFields = ['employeeRange'];
      await _wizard(tester, ctrl, 1);
      expect(find.text('Çalışan sayısı seçilmeli.'), findsOneWidget);
      expect(find.text('Masa sayısı seçilmeli.'), findsNothing);
    });
  });

  group('3. DBYS ön kaydı', () {
    late List<(Uri, LaunchMode)> launched;
    late List<String> copied;

    setUp(() {
      launched = [];
      copied = [];
      launchUrlImpl = (uri, mode) async {
        launched.add((uri, mode));
        return true;
      };
    });

    tearDown(() {
      launchUrlImpl = (uri, mode) => launchUrl(uri, mode: mode);
      sideWindowImpl = openSideWindow;
    });

    test(
      'web: sağda ayrı pencere, config adresiyle; yeni sekme açılmaz',
      () async {
        final opened = <String>[];
        sideWindowImpl = (url) {
          opened.add(url);
          return true;
        };
        const url = 'https://dbys.gov.tr/yeni-kayit?reset=1&step=2';
        expect(await openInAppBrowserFor(url, web: true), isTrue);
        expect(opened, [url]);
        expect(launched, isEmpty);
      },
    );

    test('web: pencere engellenirse yeni sekmeye düşer', () async {
      sideWindowImpl = (_) => false;
      const url = 'https://dbys.gov.tr/yeni-kayit';
      expect(await openInAppBrowserFor(url, web: true), isTrue);
      expect(launched.single.$1.toString(), url);
      expect(launched.single.$2, LaunchMode.platformDefault);
    });

    test('mobil: yan pencere denenmez, uygulama içi tarayıcı', () async {
      var called = false;
      sideWindowImpl = (_) => called = true;
      expect(await openInAppBrowserFor('https://x.test/a', web: false), isTrue);
      expect(called, isFalse);
      expect(launched.single.$2, LaunchMode.inAppBrowserView);
    });

    test('şemasız adres hiçbir yerde açılmaz', () async {
      var called = false;
      sideWindowImpl = (_) => called = true;
      expect(await openInAppBrowserFor('dbys.gov.tr', web: true), isFalse);
      expect(called, isFalse);
      expect(launched, isEmpty);
    });

    void mockClipboard(WidgetTester tester) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
    }

    test('config: adres ve adımlar sunucudan, null ise yok', () {
      final reg = DoaLive.dbysRegistration(_config())!;
      expect(reg.url, _dbysUrl);
      expect(reg.openIn, 'IN_APP_BROWSER');
      expect(reg.steps, _dbysSteps);
      expect(DoaLive.dbysRegistration(_config(dbys: false)), isNull);
      expect(DoaLive.dbysRegistration({}), isNull);
      expect(
        DoaLive.dbysRegistration({
          'dbysRegistration': {'url': '', 'steps': <String>[]},
        }),
        isNull,
      );
    });

    testWidgets('düğme Yetkili adımında, VKN ve e-posta doluyken', (
      tester,
    ) async {
      final ctrl = _demo(_ready());
      await _wizard(tester, ctrl, 3);
      expect(find.byKey(const Key('doa-dbys-open')), findsOneWidget);
    });

    testWidgets('özet: DBYS açıksa ilk ekranı yetkiliyle açarsın', (
      tester,
    ) async {
      await _wizard(tester, _demo(_ready()), 7);
      final on = find.byKey(const Key('doa-summary-dbys'));
      await tester.ensureVisible(on);
      expect(
        find.descendant(
          of: on,
          matching: find.textContaining('ilk ekranını yetkiliyle açarsın'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('müşteri hizmetleri yapar'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await _wizard(tester, _demo(_ready(), config: _config(dbys: false)), 7);
      expect(find.textContaining('müşteri hizmetleri yapar'), findsOneWidget);
      expect(find.textContaining('ilk ekranını yetkiliyle'), findsNothing);
    });

    testWidgets('sonraki adımlarda durur, önceki adımlarda yok', (
      tester,
    ) async {
      for (final step in [4, 5, 6, 7]) {
        await _wizard(tester, _demo(_ready()), step);
        expect(
          find.byKey(const Key('doa-dbys-open')),
          findsOneWidget,
          reason: 'adım $step',
        );
      }
      for (final step in [0, 1, 2]) {
        await _wizard(tester, _demo(_ready()), step);
        expect(
          find.byKey(const Key('doa-dbys-open')),
          findsNothing,
          reason: 'adım $step',
        );
      }
    });

    testWidgets('e-posta ya da VKN eksikse düğme yok', (tester) async {
      await _wizard(tester, _demo(_ready().copyWith(email: 'ali@')), 3);
      expect(find.byKey(const Key('doa-dbys-open')), findsNothing);
      await _wizard(tester, _demo(_ready(taxId: '98765')), 3);
      expect(find.byKey(const Key('doa-dbys-open')), findsNothing);
    });

    testWidgets('sunucunun maskeli numarası kullanılmaz', (tester) async {
      await _wizard(tester, _demo(_ready(taxId: '*******1234')), 3);
      expect(find.byKey(const Key('doa-dbys-open')), findsNothing);
    });

    testWidgets('dbysRegistration null ise düğme yok', (tester) async {
      await _wizard(tester, _demo(_ready(), config: _config(dbys: false)), 3);
      expect(find.byKey(const Key('doa-dbys-open')), findsNothing);
    });

    testWidgets(
      'açmadan önce: adımlar sırayla, iki kopyala, not; sonra uygulama içi tarayıcı',
      (tester) async {
        mockClipboard(tester);
        final ctrl = _demo(_ready());
        await _wizard(tester, ctrl, 3);
        await tester.ensureVisible(find.byKey(const Key('doa-dbys-open')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('doa-dbys-open')));
        await tester.pumpAndSettle();
        for (final (i, step) in _dbysSteps.indexed) {
          expect(
            find.descendant(
              of: find.byKey(Key('doa-dbys-step-$i')),
              matching: find.text(step),
            ),
            findsOneWidget,
          );
        }
        final y = [
          for (var i = 0; i < _dbysSteps.length; i++)
            tester.getTopLeft(find.byKey(Key('doa-dbys-step-$i'))).dy,
        ];
        expect(y, [...y]..sort(), reason: 'sunucunun sırası');
        expect(
          find.textContaining('Doğrulama kodu yetkilinin e-postasına gider'),
          findsOneWidget,
        );
        expect(find.textContaining('KVKK'), findsWidgets);

        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('doa-dbys-copy-tax')),
            matching: find.text('Kopyala'),
          ),
        );
        await tester.pump();
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('doa-dbys-copy-email')),
            matching: find.text('Kopyala'),
          ),
        );
        await tester.pump();
        expect(copied, ['9876543210', 'ali@ornek.com']);

        await tester.ensureVisible(find.byKey(const Key('doa-dbys-launch')));

        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('doa-dbys-launch')));
        await tester.pumpAndSettle();
        expect(launched, hasLength(1));
        expect(launched.single.$1.toString(), _dbysUrl);
        expect(launched.single.$2, LaunchMode.inAppBrowserView);
      },
    );

    testWidgets('TCKN ile başvuruda kopya TCKN, kuryenin yazdığı', (
      tester,
    ) async {
      mockClipboard(tester);
      final ctrl = _demo(
        _ready().copyWith(taxIdType: DoaTaxIdType.tckn, taxId: '12345678901'),
      );
      await _wizard(tester, ctrl, 3);
      await tester.ensureVisible(find.byKey(const Key('doa-dbys-open')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('doa-dbys-open')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('doa-dbys-copy-tax')),
          matching: find.text('TC kimlik no'),
        ),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('doa-dbys-copy-tax')),
          matching: find.text('Kopyala'),
        ),
      );
      await tester.pump();
      expect(copied, ['12345678901']);
    });

    testWidgets('profil metni ilk ekranı ve yetkilinin işini söyler', (
      tester,
    ) async {
      final ctrl = _demo(_ready());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWith((ref) => SessionController()),
            doaProvider.overrideWith((ref) => ctrl),
          ],
          child: const MaterialApp(home: DoaShellScreen()),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Profil').last);
      await tester.pumpAndSettle();
      expect(find.text('DBYS kaydını sen yapmazsın'), findsNothing);
      expect(find.text('DBYS ilk ekranını yetkiliyle açarsın'), findsOneWidget);
      expect(find.textContaining('yetkilinin e-postasına'), findsOneWidget);
    });
  });
}
