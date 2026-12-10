import 'package:dijigoo_kurye/api/panel_client.dart';
import 'package:dijigoo_kurye/l10n.dart';
import 'package:dijigoo_kurye/screens/activation_screen.dart';
import 'package:dijigoo_kurye/session.dart';
import 'package:dijigoo_kurye/theme.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Kurye "Şifremi unuttum" (kurye sözleşmesi 1.17.0):
/// `courier-auth/sms/request` → `courier-auth/password-reset`.

const _challenge = '7b1e2c3d-4f5a-4b6c-8d7e-9f0a1b2c3d4e';
const _done = 'Şifreniz yenilendi. Yeni şifrenizle giriş yapabilirsiniz.';
const _goodPassword = 'Yeni.Sifre2026';

final _requests = <RequestOptions>[];

Dio _dio({bool wrongCode = false}) {
  final dio = Dio(BaseOptions(baseUrl: 'http://courier.test'));
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        _requests.add(options);
        Response<Map<String, dynamic>> ok(Map<String, dynamic> body) =>
            Response(requestOptions: options, statusCode: 200, data: body);
        if (options.path == '/courier-auth/sms/request') {
          return handler.resolve(
            ok({
              'success': true,
              'data': {
                'challengeId': _challenge,
                'expiresInSeconds': 300,
                'resendAfterSeconds': 60,
                'maskedPhone': '+90 5** *** 96 23',
              },
            }),
          );
        }
        if (options.path == '/courier-auth/password-reset') {
          if (wrongCode) {
            return handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.badResponse,
                response: Response<Map<String, dynamic>>(
                  requestOptions: options,
                  statusCode: 401,
                  data: {
                    'success': false,
                    'error': {
                      'code': 'SMS_CODE_INVALID',
                      'remainingAttempts': 4,
                    },
                  },
                ),
              ),
            );
          }
          return handler.resolve(
            ok({
              'success': true,
              'message': _done,
              'data': {'passwordChangedAt': '2026-12-10T09:00:00Z'},
            }),
          );
        }
        handler.reject(
          DioException(requestOptions: options, message: 'unexpected'),
        );
      },
    ),
  );
  return dio;
}

Future<void> _open(WidgetTester tester, {bool wrongCode = false}) async {
  tester.view.physicalSize = const Size(430, 932);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  _requests.clear();
  final session = SessionController(
    panel: PanelApi(_dio(wrongCode: wrongCode)),
  );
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
          home: const ActivationScreen(),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 800));
}

Finder _field(String key) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField));

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _toCodeStep(WidgetTester tester) async {
  final forgot = find.byKey(const Key('forgot-password'));
  expect(forgot, findsOneWidget);
  await tester.ensureVisible(forgot);
  await tester.tap(forgot);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await tester.enterText(_field('courier-reset-identifier'), '05321110026');
  await tester.tap(find.byKey(const Key('courier-reset-send')));
  await _settle(tester);
}

void main() {
  const l = L10n('tr');

  testWidgets('kurye: Şifremi unuttum supportHint açmıyor, kod adımına geçer', (
    tester,
  ) async {
    await _open(tester);
    await _toCodeStep(tester);

    expect(find.text(l.supportHint), findsNothing);
    expect(_requests, hasLength(1));
    expect(_requests.single.path, '/courier-auth/sms/request');
    expect(_requests.single.data, {'identifier': '05321110026'});
    expect(
      find.text(l.courierResetCodeSent('+90 5** *** 96 23')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('courier-reset-code')), findsOneWidget);
  });

  testWidgets(
    'kod ve yeni şifre password-reset ucuna gider, mesaj gösterilir',
    (tester) async {
      await _open(tester);
      await _toCodeStep(tester);

      await tester.enterText(_field('courier-reset-code'), '482913');
      await tester.enterText(_field('courier-reset-password'), _goodPassword);
      await tester.enterText(_field('courier-reset-again'), _goodPassword);
      await tester.ensureVisible(find.byKey(const Key('courier-reset-save')));
      await tester.tap(find.byKey(const Key('courier-reset-save')));
      await _settle(tester);

      expect(_requests, hasLength(2));
      final req = _requests.last;
      expect(req.method, 'POST');
      expect(req.path, '/courier-auth/password-reset');
      expect(req.data, {
        'challengeId': _challenge,
        'code': '482913',
        'newPassword': _goodPassword,
        'newPasswordConfirmation': _goodPassword,
      });
      expect(find.text(_done), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(l.resetTitle), findsNothing);
    },
  );

  testWidgets('zayıf ya da eşleşmeyen şifrede istek gitmez', (tester) async {
    await _open(tester);
    await _toCodeStep(tester);

    await tester.enterText(_field('courier-reset-code'), '482913');
    await tester.enterText(_field('courier-reset-password'), 'kisa');
    await tester.enterText(_field('courier-reset-again'), 'kisa');
    await tester.ensureVisible(find.byKey(const Key('courier-reset-save')));
    await tester.tap(find.byKey(const Key('courier-reset-save')));
    await tester.pump();
    expect(find.text(l.passwordWeak), findsOneWidget);

    await tester.enterText(_field('courier-reset-password'), _goodPassword);
    await tester.enterText(_field('courier-reset-again'), 'Baska.Sifre2026');
    await tester.tap(find.byKey(const Key('courier-reset-save')));
    await tester.pump();
    expect(find.text(l.passwordMismatch), findsOneWidget);

    expect(_requests, hasLength(1));
  });

  testWidgets('yanlış kodda kalan deneme gösterilir, pencere açık kalır', (
    tester,
  ) async {
    await _open(tester, wrongCode: true);
    await _toCodeStep(tester);

    await tester.enterText(_field('courier-reset-code'), '000000');
    await tester.enterText(_field('courier-reset-password'), _goodPassword);
    await tester.enterText(_field('courier-reset-again'), _goodPassword);
    await tester.ensureVisible(find.byKey(const Key('courier-reset-save')));
    await tester.tap(find.byKey(const Key('courier-reset-save')));
    await _settle(tester);

    expect(find.text(l.smsLoginError('SMS_CODE_INVALID', 4)!), findsOneWidget);
    expect(find.text(l.resetTitle), findsOneWidget);
  });
}
