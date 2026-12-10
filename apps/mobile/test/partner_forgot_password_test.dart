import 'package:dijigoo_kurye/api/agency_client.dart';
import 'package:dijigoo_kurye/api/agency_models.dart';
import 'package:dijigoo_kurye/l10n.dart';
import 'package:dijigoo_kurye/screens/activation_screen.dart';
import 'package:dijigoo_kurye/session.dart';
import 'package:dijigoo_kurye/theme.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// İş ortağı "Şifremi unuttum": `agency-auth/forgot-password` (şube
/// sözleşmesi 1.10.0). Düğme artık "yöneticine ulaş" toast'u açmıyor.

const _serverMessage =
    'Bu e-posta adresi sistemimizde kayıtlıysa parola yenileme bağlantısı gönderildi.';

final _requests = <RequestOptions>[];

Dio _dio({bool fail = false}) {
  final dio = Dio(BaseOptions(baseUrl: 'http://branch.test'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        _requests.add(options);
        if (fail) {
          return handler.reject(
            DioException(
              requestOptions: options,
              response: Response<Map<String, dynamic>>(
                requestOptions: options,
                statusCode: 400,
                data: {
                  'success': false,
                  'message': 'Geçerli bir e-posta adresi girin.',
                },
              ),
              type: DioExceptionType.badResponse,
            ),
          );
        }
        handler.resolve(
          Response<Map<String, dynamic>>(
            requestOptions: options,
            statusCode: 200,
            data: {'success': true, 'message': _serverMessage},
          ),
        );
      },
    ),
  );
  return dio;
}

Future<void> _open(WidgetTester tester, {bool fail = false}) async {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  _requests.clear();
  final session = SessionController(agency: AgencyPortalApi(_dio(fail: fail)));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sessionProvider.overrideWith((ref) => session)],
      child: L10nScope(
        l10n: const L10n('tr'),
        child: MaterialApp(
          theme: Dg.theme(),
          locale: const Locale('tr'),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('tr'), Locale('en')],
          home: const ActivationScreen(initialRole: LoginRole.branch),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 800));
}

Future<void> _tapForgot(WidgetTester tester) async {
  final forgot = find.byKey(const Key('forgot-password'));
  expect(forgot, findsOneWidget);
  await tester.ensureVisible(forgot);
  await tester.tap(forgot);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  const l = L10n('tr');

  testWidgets(
    'iş ortağı: Şifremi unuttum supportHint açmıyor, pencere açıyor',
    (tester) async {
      await _open(tester);
      await _tapForgot(tester);

      expect(find.text(l.supportHint), findsNothing);
      expect(find.text(l.resetTitle), findsOneWidget);
      expect(find.byKey(const Key('reset-email')), findsOneWidget);
      expect(_requests, isEmpty);
    },
  );

  testWidgets(
    'e-posta ile forgot-password çağrılır, sunucu mesajı gösterilir',
    (tester) async {
      await _open(tester);
      await _tapForgot(tester);

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('reset-email')),
          matching: find.byType(TextField),
        ),
        'Yonetici@Sube.com ',
      );
      await tester.tap(find.byKey(const Key('reset-send')));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 800));

      expect(_requests, hasLength(1));
      final req = _requests.single;
      expect(req.method, 'POST');
      expect(req.path, '/agency-auth/forgot-password');
      expect(req.data, {'email': 'yonetici@sube.com', 'locale': 'tr'});
      expect(find.text(_serverMessage), findsOneWidget);
      expect(find.text(l.supportHint), findsNothing);
      // Pencere kapanma animasyonu.
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(l.resetTitle), findsNothing);
    },
  );

  testWidgets('telefon yazılırsa istek gitmez, e-posta gerektiği söylenir', (
    tester,
  ) async {
    await _open(tester);
    await _tapForgot(tester);

    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('reset-email')),
        matching: find.byType(TextField),
      ),
      '0532 111 00 26',
    );
    await tester.tap(find.byKey(const Key('reset-send')));
    await tester.pump();

    expect(_requests, isEmpty);
    expect(find.text(l.resetEmailOnly), findsOneWidget);
  });

  testWidgets('sunucu hata mesajı pencerede gösterilir', (tester) async {
    await _open(tester, fail: true);
    await _tapForgot(tester);

    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('reset-email')),
        matching: find.byType(TextField),
      ),
      'a@b.co',
    );
    await tester.tap(find.byKey(const Key('reset-send')));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(_requests, hasLength(1));
    expect(find.text('Geçerli bir e-posta adresi girin.'), findsOneWidget);
    expect(find.text(l.resetTitle), findsOneWidget);
  });

  test('istemci: hata gövdesindeki message serverMessage olur', () async {
    _requests.clear();
    final api = AgencyPortalApi(_dio(fail: true));
    await expectLater(
      api.requestPasswordReset('a@b.co'),
      throwsA(
        isA<AgencyApiException>().having(
          (e) => e.serverMessage,
          'serverMessage',
          'Geçerli bir e-posta adresi girin.',
        ),
      ),
    );
  });
}
