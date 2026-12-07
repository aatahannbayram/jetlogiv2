import 'package:dijigoo_kurye/api/models.dart';
import 'package:dijigoo_kurye/screens/zimmet_screen.dart';
import 'package:dijigoo_kurye/session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Acentenin zimmetlediği, kuryenin okutarak kabul etmesi gereken kalemler
/// Zimmet ekranının Kurye sekmesinde liste halinde görünür.
void main() {
  const pending = CustodyItemDto(
    id: 'it-1',
    type: 'parcel',
    description: 'Ayşe Yılmaz',
    quantity: 1,
    acquiredAt: '',
    barcode: 'JD-100',
    transferItemId: 'it-1',
    transferNumber: 'TR-77',
    sourceName: 'Güney Acente',
  );
  const held = CustodyItemDto(
    id: 'sh-9',
    type: 'parcel',
    description: 'Elde duran',
    quantity: 1,
    acquiredAt: '',
    barcode: 'JD-900',
  );

  Future<SessionController> open(
    WidgetTester tester, {
    List<CustodyItemDto> items = const [pending, held],
    bool failed = false,
    String mode = 'kurye',
  }) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final s = SessionController();
    s.custodyItems = items;
    s.custodyLoadFailed = failed;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sessionProvider.overrideWith((ref) => s)],
        child: MaterialApp(home: ZimmetScreen(mode: mode)),
      ),
    );
    await tester.pumpAndSettle();
    return s;
  }

  testWidgets(
    'kabul bekleyen kalem kaynağıyla listelenir, eldeki listelenmez',
    (tester) async {
      await open(tester);
      expect(find.byKey(const Key('zimmet-pending')), findsOneWidget);
      expect(find.text('Kabul bekleyen zimmet (1)'), findsOneWidget);
      expect(find.text('JD-100'), findsOneWidget);
      expect(find.text('Güney Acente · TR-77'), findsOneWidget);
      expect(find.text('JD-900'), findsNothing);
      expect(find.text('0 / 1 okutuldu'), findsOneWidget);
    },
  );

  testWidgets('okutulan kalem işaretlenir', (tester) async {
    final s = await open(tester);
    s.addZimmetScan('JD-100');
    await tester.pumpAndSettle();
    expect(find.text('1 / 1 okutuldu'), findsOneWidget);
  });

  testWidgets('bekleyen yoksa boş durum gösterilir', (tester) async {
    await open(tester, items: const [held]);
    expect(find.text('Kabul bekleyen zimmet yok'), findsOneWidget);
  });

  testWidgets('liste alınamazsa boş yerine tekrar dene çıkar', (tester) async {
    await open(tester, items: const [], failed: true);
    expect(find.byKey(const Key('zimmet-pending-retry')), findsOneWidget);
    expect(find.text('Kabul bekleyen zimmet yok'), findsNothing);
  });

  testWidgets('İş Ortağı sekmesinde bekleyen listesi yok', (tester) async {
    await open(tester, mode: 'sube');
    expect(find.byKey(const Key('zimmet-pending')), findsNothing);
  });
}
