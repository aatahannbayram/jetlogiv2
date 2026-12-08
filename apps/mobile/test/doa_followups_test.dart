import 'package:dijigoo_kurye/api/branch_proposed_models.dart';
import 'package:dijigoo_kurye/doa/doa_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('5xx hatada sunucu metni yerine sabit Türkçe mesaj', () {
    final e = DoaApiException(
      'UPSTREAM',
      statusCode: 503,
      serverMessage: 'upstream connect error',
    );
    expect(e.message, contains('Sunucu şu an yanıt vermiyor'));
    expect(e.retryable, isTrue);
    final four = DoaApiException(
      'DOA_FIELD_INVALID',
      statusCode: 422,
      serverMessage: 'Vergi numarası geçersiz.',
    );
    expect(four.message, 'Vergi numarası geçersiz.');
  });

  test('duplicateOf mesajı konum ve vergi no için ayrı', () {
    final loc = DoaApiException(
      'DOA_OPEN_APPLICATION_EXISTS',
      statusCode: 409,
      isMine: false,
      duplicateOf: 'LOCATION',
    );
    expect(loc.message, contains('konumda'));
    final tax = DoaApiException(
      'DOA_OPEN_APPLICATION_EXISTS',
      statusCode: 409,
      isMine: false,
      duplicateOf: 'TAX_AND_BRANCH',
    );
    expect(tax.message, contains('vergi numarası'));
  });

  test('şube kurye detayında aynı telefon uyarısı okunur', () {
    final p = CourierProfile.fromJson({
      'courierId': 'c1',
      'device': {'model': 'Samsung SM-A546E', 'hardwareId': '9f3c2a71b0e4d856'},
      'sharedDevice': {
        'otherCourierCount': 2,
        'windowDays': 30,
        'lastSeenAt': '2026-12-07T10:00:00.000Z',
        'sameAgencyCouriers': [
          {'courierId': 'c2', 'courierCode': 'K-12', 'fullName': 'Ali Demir'},
        ],
      },
    });
    expect(p.sharedDevice, isNotNull);
    expect(p.sharedDevice!.otherCourierCount, 2);
    expect(p.sharedDevice!.sameAgencyCouriers.single.fullName, 'Ali Demir');
    expect(
      CourierProfile.fromJson({'courierId': 'c1', 'sharedDevice': null})
          .sharedDevice,
      isNull,
    );
  });
}
