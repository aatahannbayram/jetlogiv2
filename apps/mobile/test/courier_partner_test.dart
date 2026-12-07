import 'package:dijigoo_kurye/api/panel_models.dart';
import 'package:dijigoo_kurye/screens/profile_screen.dart';
import 'package:dijigoo_kurye/session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Kuryenin bağlı olduğu iş ortağı (docs/19 A1). Sunucu `agencies`
/// göndermezse kart görünmez; gönderince kod değişmeden çıkar.
void main() {
  test('agencies listesi okunur, adı boş satır atlanır', () {
    final list = CourierAgency.listFrom([
      {
        'id': 'a1',
        'name': 'Güney Acente',
        'code': 'AC-12',
        'phone': '905321110026',
        'isPrimary': true,
      },
      {'id': 'a2', 'name': ''},
      'bozuk',
    ]);
    expect(list, hasLength(1));
    expect(list.single.name, 'Güney Acente');
    expect(list.single.isPrimary, isTrue);
    expect(CourierAgency.listFrom(null), isEmpty);
  });

  Future<void> pump(WidgetTester tester, SessionController s) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sessionProvider.overrideWith((ref) => s)],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('bağlı iş ortağı profilde görünür', (tester) async {
    final s = SessionController()
      ..courierAgencies = const [
        CourierAgency(id: 'a1', name: 'Güney Acente', code: 'AC-12', isPrimary: true),
      ];
    await pump(tester, s);
    expect(find.byKey(const Key('profile-partners')), findsOneWidget);
    expect(find.text('Güney Acente'), findsOneWidget);
    expect(find.text('Birincil'), findsOneWidget);
  });

  testWidgets('alan yoksa kart görünmez', (tester) async {
    await pump(tester, SessionController());
    expect(find.byKey(const Key('profile-partners')), findsNothing);
  });
}
