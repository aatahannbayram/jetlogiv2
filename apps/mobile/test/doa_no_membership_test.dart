import 'package:dijigoo_kurye/doa/doa_api.dart';
import 'package:dijigoo_kurye/doa/doa_controller.dart';
import 'package:dijigoo_kurye/doa/doa_live.dart';
import 'package:dijigoo_kurye/doa/doa_models.dart';
import 'package:dijigoo_kurye/doa/doa_repository.dart';
import 'package:dijigoo_kurye/doa/doa_shell.dart';
import 'package:dijigoo_kurye/doa/doa_store.dart';
import 'package:dijigoo_kurye/doa/doa_visits.dart';
import 'package:dijigoo_kurye/session.dart';
import 'package:dijigoo_kurye/widgets.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Plan madde 6: "Ziyaret edildi, üyelik yapılamadı" (courier.yaml 1.20.0).
/// Canlıya gidilmez; sahte sunucu sözleşmedeki örnek yanıtları döner.

/// Sözleşmedeki 9 neden (`config.options.visitReason`).
Map<String, dynamic> _config() => {
  'options': {
    'visitOutcome': [
      {'code': 'APPLICATION', 'label': 'Başvuru alınacak'},
      {'code': 'NOT_INTERESTED', 'label': 'İstemiyor'},
      {'code': 'CLOSED', 'label': 'Kapalı'},
      {'code': 'CONTACT_ABSENT', 'label': 'Yetkili yok'},
    ],
    'visitResult': [
      {
        'code': 'APPLICATION',
        'label': 'Başvuru alınacak',
        'requiresReason': false,
        'requiresPhoto': false,
      },
      {
        'code': 'NO_MEMBERSHIP',
        'label': 'Ziyaret edildi, üyelik yapılamadı',
        'requiresReason': true,
        'requiresPhoto': true,
      },
    ],
    'visitReason': [
      _reason('ALREADY_MEMBER', 'Zaten üye', lock: 'PERMANENT'),
      _reason('NO_WASTE', 'Atığı yok'),
      _reason('OUT_OF_SCOPE', 'Kapsam dışı'),
      _reason('NOT_INTERESTED', 'İstemiyor / ilgilenmiyor', days: 90),
      _reason('OTHER_COLLECTOR', 'Başka toplayıcıyla çalışıyor'),
      _reason('CONTACT_ABSENT', 'Yetkili yok', revisit: true),
      _reason('CLOSED', 'İşletme kapalı', revisit: true),
      _reason('DOCUMENTS_NOT_READY', 'Evrak hazır değil', revisit: true),
      _reason('OTHER', 'Diğer', note: true),
    ],
  },
};

Map<String, dynamic> _reason(
  String code,
  String label, {
  bool revisit = false,
  bool note = false,
  String lock = 'NONE',
  int? days,
}) => {
  'code': code,
  'label': label,
  'requiresRevisit': revisit,
  'requiresNote': note,
  'requiresPhoto': true,
  'lockType': days != null ? 'DAYS' : lock,
  'lockDays': days,
};

class _Server {
  final calls = <RequestOptions>[];

  /// İlk n ziyaret POST'u 503 (bağlantı yok gibi).
  int visitFail = 0;

  /// İlk n fotoğraf POST'u 503.
  int photoFail = 0;

  /// Ziyaret POST'u bu hatayla döner (422 vb.).
  (int, Map<String, dynamic>)? visitError;

  /// Fotoğraf POST'u bu hatayla döner.
  (int, Map<String, dynamic>)? photoError;

  final seenPhotoKeys = <String>{};
  int visitSeq = 0;

  List<Map<String, dynamic>> history = [];

  List<RequestOptions> post(String suffix) => [
    for (final c in calls)
      if (c.method == 'POST' && c.path.endsWith(suffix)) c,
  ];

  List<RequestOptions> get photoPosts => [
    for (final c in calls)
      if (c.method == 'POST' && c.path.contains('/photos')) c,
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

  Map<String, dynamic> visit(String id, {int photos = 0}) => {
    'id': id,
    'locationId': 'loc-1',
    'signName': 'Kapalı Büfe',
    'outcomeCode': 'NO_MEMBERSHIP',
    'resultCode': 'NO_MEMBERSHIP',
    'resultLabel': 'Ziyaret edildi, üyelik yapılamadı',
    'reasonCode': 'CLOSED',
    'reasonLabel': 'İşletme kapalı',
    'visitedAt': DateTime.now().toUtc().toIso8601String(),
    'photoCount': photos,
    'photoRequired': true,
    'photoMissing': photos == 0,
  };

  (int, Object?) _route(RequestOptions o) {
    final p = o.path;
    if (p.endsWith('/courier-doa/visits') && o.method == 'POST') {
      if (visitError case final e?) return (e.$1, e.$2);
      if (visitFail > 0) {
        visitFail--;
        return (
          503,
          {
            'success': false,
            'error': {'code': 'UPSTREAM'},
          },
        );
      }
      final id = 'visit-${++visitSeq}';
      return (
        201,
        {
          'success': true,
          'data': {'visit': visit(id)},
        },
      );
    }
    if (p.contains('/photos') && o.method == 'POST') {
      if (photoError case final e?) return (e.$1, e.$2);
      if (photoFail > 0) {
        photoFail--;
        return (
          503,
          {
            'success': false,
            'error': {'code': 'UPSTREAM'},
          },
        );
      }
      final key = '${o.headers['Idempotency-Key']}';
      final replay = !seenPhotoKeys.add(key);
      final id = p.split('/visits/').last.split('/').first;
      return (
        replay ? 200 : 201,
        {
          'success': true,
          'data': {
            'photo': {'id': 'photo-1', 'kindCode': 'SIGNBOARD'},
            'visit': visit(id, photos: 1),
          },
        },
      );
    }
    if (p.endsWith('/courier-doa/visits') && o.method == 'GET') {
      return (
        200,
        {
          'success': true,
          'data': {'items': history},
        },
      );
    }
    if (p.endsWith('/courier-doa/applications') && o.method == 'GET') {
      return (
        200,
        {
          'success': true,
          'data': {'items': <Object>[]},
        },
      );
    }
    return (200, {'success': true, 'data': <String, Object>{}});
  }
}

DoaController _live(
  _Server server, {
  DoaStore? store,
  Future<List<int>> Function(String path)? readBytes,
}) => DoaController(
  repository: DoaRepository(store: store ?? DoaStore(memoryOnly: true)),
  live: DoaLive(
    DoaApi(server.dio()),
    readBytes: readBytes ?? (_) async => [1, 2, 3],
  ),
  config: _config(),
)..locate = () async => (lat: 41.0, lng: 29.0, accuracy: 6.0);

DoaVisitReason _pick(DoaController c, String code) =>
    c.visitReasons.firstWhere((r) => r.code == code);

Future<DoaController> _started(
  _Server server, {
  DoaStore? store,
  Future<List<int>> Function(String path)? readBytes,
}) async {
  final ctrl = _live(server, store: store, readBytes: readBytes);
  await ctrl.refresh();
  ctrl.startVisit();
  await ctrl.pendingLocate;
  ctrl.edit(ctrl.draft!.copyWith(signName: 'Kapalı Büfe'));
  return ctrl;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('config listeleri', () {
    test('visitResult ve visitReason config\'ten okunur, sabit yok', () {
      final results = DoaLive.visitResults(_config());
      expect(results.map((r) => r.code), ['APPLICATION', 'NO_MEMBERSHIP']);
      expect(results.last.requiresReason, isTrue);
      expect(results.last.requiresPhoto, isTrue);
      final reasons = DoaLive.visitReasons(_config());
      expect(reasons, hasLength(9));
      final closed = reasons.firstWhere((r) => r.code == 'CLOSED');
      expect(closed.requiresRevisit, isTrue);
      expect(closed.requiresNote, isFalse);
      final other = reasons.firstWhere((r) => r.code == 'OTHER');
      expect(other.requiresNote, isTrue);
      final no = reasons.firstWhere((r) => r.code == 'NOT_INTERESTED');
      expect((no.lockType, no.lockDays), ('DAYS', 90));
      // Katalog yoksa sabit liste uydurulmaz.
      expect(DoaLive.visitResults(null), isEmpty);
      expect(DoaLive.visitReasons({'options': <String, Object>{}}), isEmpty);
    });

    test('eski visitOutcome listesi aynen durur, yeni ekran kullanmaz', () {
      expect(DoaLive.visitOutcomes(_config()).map((o) => o.code), [
        'NOT_INTERESTED',
        'CLOSED',
        'CONTACT_ABSENT',
      ]);
      final old = DoaController(
        repository: DoaRepository(store: DoaStore(memoryOnly: true)),
      );
      expect(old.noMembershipReady, isFalse);
      final fresh = DoaController(
        repository: DoaRepository(store: DoaStore(memoryOnly: true)),
        config: _config(),
      );
      expect(fresh.noMembershipReady, isTrue);
      expect(fresh.noMembership!.label, 'Ziyaret edildi, üyelik yapılamadı');
      old.dispose();
      fresh.dispose();
    });

    test('eski sonuç kodu bugünkü gibi gider, reasonCode eklenmez', () async {
      final server = _Server();
      final ctrl = await _started(server);
      expect(await ctrl.recordVisit(outcomeCode: 'CLOSED'), isTrue);
      final body = server.post('/courier-doa/visits').single.data as Map;
      expect(body['outcomeCode'], 'CLOSED');
      expect(body.containsKey('reasonCode'), isFalse);
      expect(body.containsKey('revisitAt'), isFalse);
      expect(server.photoPosts, isEmpty);
      ctrl.dispose();
    });
  });

  group('kayıt: önce ziyaret, sonra tabela fotoğrafı', () {
    test(
      'NO_MEMBERSHIP + reasonCode + revisitAt, ardından multipart fotoğraf',
      () async {
        final server = _Server();
        final ctrl = await _started(server);
        final revisit = DateTime(2026, 12, 18, 10);
        final ok = await ctrl.recordNoMembership(
          reason: _pick(ctrl, 'CLOSED'),
          revisitAt: revisit,
          photoPath: '/tmp/tabela.jpg',
        );
        expect(ok, isTrue);
        expect(ctrl.notice, 'Ziyaret ve tabela fotoğrafı kaydedildi.');
        expect(ctrl.draft, isNull);

        final posts = [
          for (final c in server.calls)
            if (c.method == 'POST') c.path,
        ];
        expect(posts, [
          '/courier-doa/visits',
          '/courier-doa/visits/visit-1/photos',
        ]);
        final body = server.post('/courier-doa/visits').single.data as Map;
        expect(body['outcomeCode'], 'NO_MEMBERSHIP');
        expect(body['reasonCode'], 'CLOSED');
        expect(body['revisitAt'], revisit.toUtc().toIso8601String());
        expect(body.containsKey('note'), isFalse);

        final photo = server.photoPosts.single;
        expect(photo.headers['Idempotency-Key'], isNotEmpty);
        final form = photo.data as FormData;
        expect(
          {for (final f in form.fields) f.key: f.value}['kindCode'],
          'SIGNBOARD',
        );
        expect(form.files.single.key, 'file');
        expect(form.files.single.value.contentType.toString(), 'image/jpeg');
        ctrl.dispose();
      },
    );

    test('Diğer: not zorunlu, tarih gönderilmez', () async {
      final server = _Server();
      final ctrl = await _started(server);
      expect(
        await ctrl.recordNoMembership(
          reason: _pick(ctrl, 'OTHER'),
          photoPath: '/tmp/a.png',
        ),
        isFalse,
      );
      expect(ctrl.visitFieldError?.field, 'note');
      expect(server.post('/courier-doa/visits'), isEmpty);
      expect(
        await ctrl.recordNoMembership(
          reason: _pick(ctrl, 'OTHER'),
          note: 'Kiracı değişiyor',
          revisitAt: DateTime(2026, 12, 20),
          photoPath: '/tmp/a.png',
        ),
        isTrue,
      );
      final body = server.post('/courier-doa/visits').single.data as Map;
      expect(body['note'], 'Kiracı değişiyor');
      expect(body.containsKey('revisitAt'), isFalse);
      final form = server.photoPosts.single.data as FormData;
      expect(form.files.single.value.contentType.toString(), 'image/png');
      ctrl.dispose();
    });

    test('fotoğrafsız ve tarihsiz kayıt telefonda durur', () async {
      final server = _Server();
      final ctrl = await _started(server);
      expect(
        await ctrl.recordNoMembership(reason: _pick(ctrl, 'CLOSED')),
        isFalse,
      );
      expect(ctrl.visitFieldError?.field, 'revisitAt');
      expect(
        await ctrl.recordNoMembership(reason: _pick(ctrl, 'NO_WASTE')),
        isFalse,
      );
      expect(ctrl.visitFieldError?.field, 'photo');
      expect(ctrl.visitFieldError?.message, 'Tabelanın fotoğrafını çek.');
      expect(server.calls.where((c) => c.method == 'POST'), isEmpty);
      ctrl.dispose();
    });

    test(
      '422 DOA_FIELD_INVALID alanın altına sunucu cümlesiyle düşer',
      () async {
        final server = _Server()
          ..visitError = (
            422,
            {
              'success': false,
              'error': {
                'code': 'DOA_FIELD_INVALID',
                'fieldCode': 'revisitAt',
                'message': 'Tekrar ziyaret tarihi geçmişte olamaz.',
              },
            },
          );
        final ctrl = await _started(server);
        final ok = await ctrl.recordNoMembership(
          reason: _pick(ctrl, 'CLOSED'),
          revisitAt: DateTime(2026, 1, 1),
          photoPath: '/tmp/t.jpg',
        );
        expect(ok, isFalse);
        expect(ctrl.visitFieldError, (
          field: 'revisitAt',
          message: 'Tekrar ziyaret tarihi geçmişte olamaz.',
        ));
        expect(server.photoPosts, isEmpty);
        expect(ctrl.draft, isNotNull);
        ctrl.dispose();
      },
    );
  });

  group('fotoğraf hataları', () {
    test(
      '10 MB üstü ve izinsiz tür telefonda durur; ziyaret bir kez açılır',
      () async {
        final server = _Server();
        var big = true;
        final ctrl = await _started(
          server,
          readBytes: (_) async =>
              List<int>.filled(big ? DoaLive.visitPhotoMaxBytes + 1 : 10, 1),
        );
        final reason = _pick(ctrl, 'NOT_INTERESTED');
        expect(
          await ctrl.recordNoMembership(reason: reason, photoPath: '/t/a.jpg'),
          isFalse,
        );
        expect(ctrl.visitFieldError?.field, 'photo');
        expect(ctrl.visitFieldError?.message, 'Dosya çok büyük. Tekrar çek.');
        expect(server.post('/courier-doa/visits'), hasLength(1));
        expect(server.photoPosts, isEmpty);

        expect(
          await ctrl.recordNoMembership(reason: reason, photoPath: '/t/a.gif'),
          isFalse,
        );
        expect(
          ctrl.visitFieldError?.message,
          'Bu dosya türü yüklenemez. Kamerayla yeniden çek.',
        );

        // Yeniden çekilen fotoğraf: yalnız fotoğraf gider, ziyaret tekrar açılmaz.
        big = false;
        expect(
          await ctrl.recordNoMembership(reason: reason, photoPath: '/t/b.heic'),
          isTrue,
        );
        expect(server.post('/courier-doa/visits'), hasLength(1));
        expect(server.photoPosts.single.path, contains('/visits/visit-1/'));
        final form = server.photoPosts.single.data as FormData;
        expect(form.files.single.value.contentType.toString(), 'image/heic');
        ctrl.dispose();
      },
    );

    test('sunucu hata kodları Türkçe cümleye döner', () {
      String text(String code) => DoaApiException(code).message;
      expect(text('DOA_VISIT_NOT_FOUND'), 'Ziyaret bulunamadı.');
      expect(
        text('DOA_VISIT_PHOTO_LIMIT'),
        'Bu ziyarete en fazla 5 fotoğraf eklenebilir.',
      );
      expect(
        text('DOA_VISIT_PHOTO_WINDOW_CLOSED'),
        'Ziyaretin üzerinden 7 gün geçti, fotoğraf eklenemez.',
      );
      expect(
        text('FILE_TYPE_NOT_ALLOWED'),
        'Bu dosya türü yüklenemez. Kamerayla yeniden çek.',
      );
      expect(text('FILE_TOO_LARGE'), 'Dosya çok büyük. Tekrar çek.');
      // Sunucu cümlesi varsa o basılır.
      expect(
        DoaApiException(
          'DOA_VISIT_PHOTO_LIMIT',
          statusCode: 409,
          serverMessage: 'En fazla 5 fotoğraf.',
        ).message,
        'En fazla 5 fotoğraf.',
      );
    });

    test('409 DOA_VISIT_PHOTO_LIMIT akışı açık tutar', () async {
      final server = _Server()
        ..photoError = (
          409,
          {
            'success': false,
            'error': {'code': 'DOA_VISIT_PHOTO_LIMIT', 'maxPhotos': 5},
          },
        );
      final ctrl = await _started(server);
      expect(
        await ctrl.recordNoMembership(
          reason: _pick(ctrl, 'ALREADY_MEMBER'),
          photoPath: '/t/a.jpg',
        ),
        isFalse,
      );
      expect(
        ctrl.visitFieldError?.message,
        'Bu ziyarete en fazla 5 fotoğraf eklenebilir.',
      );
      expect(ctrl.draft, isNotNull);
      ctrl.dispose();
    });

    test('aynı anahtarla tekrar 200 döner, ikinci kayıt oluşmaz', () async {
      final server = _Server();
      final api = DoaApi(server.dio());
      final first = await api.uploadVisitPhoto(
        visitId: 'visit-9',
        bytes: const [1],
        filename: 'tabela.jpg',
        contentType: 'image/jpeg',
        idempotencyKey: 'k-1',
      );
      final again = await api.uploadVisitPhoto(
        visitId: 'visit-9',
        bytes: const [1],
        filename: 'tabela.jpg',
        contentType: 'image/jpeg',
        idempotencyKey: 'k-1',
      );
      expect(first['id'], 'visit-9');
      expect(again['photoCount'], 1);
      expect(server.seenPhotoKeys, {'k-1'});
    });
  });

  group('çevrimdışı', () {
    test('internet yokken ziyaret ve fotoğraf bekler; sıra korunur', () async {
      final server = _Server()..visitFail = 1;
      final store = DoaStore(memoryOnly: true);
      final ctrl = await _started(server, store: store);
      final ok = await ctrl.recordNoMembership(
        reason: _pick(ctrl, 'NOT_INTERESTED'),
        photoPath: '/t/a.jpg',
      );
      expect(ok, isTrue);
      expect(ctrl.notice, contains('Ziyaret ve fotoğraf telefonda kayıtlı'));
      expect(store.pendingVisits.single.photo?['path'], '/t/a.jpg');
      expect(server.photoPosts, isEmpty);

      await ctrl.flushPendingVisits();
      expect(store.pendingVisits, isEmpty);
      final visits = server.post('/courier-doa/visits');
      expect(visits, hasLength(2));
      expect(
        visits[0].headers['Idempotency-Key'],
        visits[1].headers['Idempotency-Key'],
      );
      // Fotoğraf ziyaretin kimliğiyle ve ziyaretten sonra gitti.
      expect(
        server.photoPosts.single.path,
        '/courier-doa/visits/visit-1/photos',
      );
      expect(
        server.calls.indexOf(server.photoPosts.single),
        greaterThan(server.calls.indexOf(visits[1])),
      );
      ctrl.dispose();
    });

    test(
      'ziyaret gitti, fotoğraf gitmediyse yalnız fotoğraf yeniden denenir',
      () async {
        final server = _Server()..photoFail = 2;
        final store = DoaStore(memoryOnly: true);
        final ctrl = await _started(server, store: store);
        expect(
          await ctrl.recordNoMembership(
            reason: _pick(ctrl, 'OUT_OF_SCOPE'),
            photoPath: '/t/a.jpg',
          ),
          isTrue,
        );
        expect(
          ctrl.notice,
          'Ziyaret kaydedildi. Fotoğraf internet gelince gönderilecek.',
        );
        expect(store.pendingVisits.single.photo?['visitId'], 'visit-1');

        await ctrl.flushPendingVisits(); // Hâlâ yok.
        expect(store.pendingVisits, hasLength(1));
        await ctrl.flushPendingVisits();
        expect(store.pendingVisits, isEmpty);

        expect(server.post('/courier-doa/visits'), hasLength(1));
        final photos = server.photoPosts;
        expect(photos, hasLength(3));
        expect(
          photos.map((p) => p.headers['Idempotency-Key']).toSet(),
          hasLength(1),
        );
        ctrl.dispose();
      },
    );
  });

  group('geçmiş', () {
    test('reasonLabel ve fotoğraf durumu; eksikte fotoğraf eklenir', () async {
      final server = _Server();
      server.history = [
        server.visit('visit-7'),
        {
          ...server.visit('visit-8', photos: 2),
          'reasonCode': 'NOT_INTERESTED',
          'reasonLabel': 'İstemiyor / ilgilenmiyor',
        },
      ];
      final ctrl = _live(server);
      await ctrl.refresh();
      await ctrl.loadVisitHistory();
      expect(ctrl.visitHistory.map((v) => v.reasonLabel), [
        'İşletme kapalı',
        'İstemiyor / ilgilenmiyor',
      ]);
      expect(ctrl.visitsMissingPhoto.map((v) => v.id), ['visit-7']);
      expect(ctrl.visitHistory.last.photoCount, 2);

      final error = await ctrl.addVisitPhoto(
        ctrl.visitHistory.first,
        '/t/x.jpg',
      );
      expect(error, isNull);
      expect(
        server.photoPosts.single.path,
        '/courier-doa/visits/visit-7/photos',
      );
      expect(ctrl.visitsMissingPhoto, isEmpty);
      expect(ctrl.visitHistory.first.photoCount, 1);
      ctrl.dispose();
    });

    test('7 günü geçen ziyarete fotoğraf eklenemez', () {
      final old = DoaVisitRecord.fromJson({
        'id': 'v',
        'signName': 'X',
        'visitedAt': DateTime.now()
            .subtract(const Duration(days: 8))
            .toUtc()
            .toIso8601String(),
        'photoMissing': true,
      });
      expect(old.photoWindowOpen, isFalse);
    });
  });

  group('ekran', () {
    Future<void> openSheet(WidgetTester tester, DoaController ctrl) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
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
      await tester.tap(find.byKey(const Key('doa-new-visit')));
      await tester.pumpAndSettle();
      final entry = find.byKey(const Key('doa-visit-only'));
      await tester.ensureVisible(entry);
      expect(
        find.descendant(
          of: entry,
          matching: find.text('Ziyaret edildi, üyelik yapılamadı'),
        ),
        findsOneWidget,
      );
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(find.byType(DoaNoMembershipSheet), findsOneWidget);
    }

    DgButton save(WidgetTester tester) =>
        tester.widget<DgButton>(find.byKey(const Key('doa-visit-save')));

    Future<void> tap(WidgetTester tester, Key key) async {
      await tester.ensureVisible(find.byKey(key));
      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
    }

    testWidgets('dokuz neden config\'ten; Kapalı tarih ister, foto zorunlu', (
      tester,
    ) async {
      final ctrl = DoaController(
        repository: DoaRepository(store: DoaStore(memoryOnly: true)),
        config: _config(),
      )..locate = () async => (lat: 40.98, lng: 29.02, accuracy: 5.0);
      await openSheet(tester, ctrl);

      for (final r in ctrl.visitReasons) {
        expect(find.byKey(Key('doa-reason-${r.code}')), findsOneWidget);
      }
      // Eski sonuç düğmeleri yeni ekranda yok.
      expect(find.byKey(const Key('doa-outcome-CLOSED')), findsNothing);

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('doa-visit-sign')),
          matching: find.byType(TextField),
        ),
        'Kapalı Büfe',
      );
      await tester.pump();
      expect(save(tester).onPressed, isNull);
      expect(find.textContaining('neden'), findsWidgets);

      await tap(tester, const Key('doa-reason-CLOSED'));
      expect(find.byKey(const Key('doa-revisit')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('doa-visit-missing'))).data,
        'Kaydetmek için: tekrar ziyaret günü, tabela fotoğrafı',
      );

      await tap(tester, const Key('doa-revisit-1'));
      expect(find.byKey(const Key('doa-revisit-day')), findsOneWidget);
      expect(save(tester).onPressed, isNull);

      await tap(tester, const Key('doa-visit-photo'));
      expect(find.byKey(const Key('doa-visit-photo-ok')), findsOneWidget);
      expect(find.byKey(const Key('doa-visit-missing')), findsNothing);
      expect(save(tester).onPressed, isNotNull);

      // Nedeni Diğer'e çevirince tarih kalkar, not istenir.
      await tap(tester, const Key('doa-reason-OTHER'));
      expect(find.byKey(const Key('doa-revisit')), findsNothing);
      expect(save(tester).onPressed, isNull);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('doa-visit-note')),
          matching: find.byType(TextField),
        ),
        'Taşınıyor',
      );
      await tester.pump();
      expect(save(tester).onPressed, isNotNull);

      await tap(tester, const Key('doa-visit-save'));
      expect(find.byType(DoaNoMembershipSheet), findsNothing);
      expect(find.text('Ziyaret kaydedildi.'), findsOneWidget);
      expect(ctrl.draft, isNull);
    });

    testWidgets('katalog yoksa eski sonuç ekranı açılır', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final ctrl = DoaController(
        repository: DoaRepository(store: DoaStore(memoryOnly: true)),
      )..locate = () async => (lat: 40.98, lng: 29.02, accuracy: 5.0);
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
      await tester.tap(find.byKey(const Key('doa-new-visit')));
      await tester.pumpAndSettle();
      await tap(tester, const Key('doa-visit-only'));
      expect(find.byType(DoaNoMembershipSheet), findsNothing);
      expect(find.byKey(const Key('doa-outcome-CLOSED')), findsOneWidget);
    });

    testWidgets(
      'geçmişte fotoğraf eksikse Fotoğraf ekle, sonra durum değişir',
      (tester) async {
        final server = _Server();
        server.history = [server.visit('visit-7')];
        // Denetleyici gerçek zamanda kurulur; açılışta geçmişi kendisi
        // yükler, liste gelene kadar beklenir.
        late DoaController ctrl;
        await tester.runAsync(() async {
          ctrl = _live(server);
          for (var i = 0; i < 100 && ctrl.visitHistory.isEmpty; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        });
        expect(ctrl.visitHistory, hasLength(1));
        await tester.pumpWidget(
          ProviderScope(
            overrides: [doaProvider.overrideWith((ref) => ctrl)],
            child: const MaterialApp(home: DoaVisitHistoryScreen()),
          ),
        );
        await tester.pump();
        expect(find.text('Kapalı Büfe'), findsOneWidget);
        expect(find.textContaining('İşletme kapalı'), findsOneWidget);
        expect(find.text('Fotoğraf eksik'), findsOneWidget);
        expect(find.text('1 ziyarette tabela fotoğrafı eksik'), findsOneWidget);

        final add = find.byKey(const Key('doa-visit-add-photo-visit-7'));
        expect(add, findsOneWidget);
        await tester.tap(add);
        // Yükleme gerçek zamanda biter; sonra ekran yeniden çizilir.
        for (var i = 0; i < 50 && ctrl.visitsMissingPhoto.isNotEmpty; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          await tester.pump();
        }
        await tester.pumpAndSettle();
        expect(server.photoPosts, hasLength(1));
        expect(find.text('Tabela fotoğrafı var'), findsOneWidget);
        expect(add, findsNothing);
        expect(find.text('Tabela fotoğrafı eklendi.'), findsOneWidget);
      },
    );
  });
}
