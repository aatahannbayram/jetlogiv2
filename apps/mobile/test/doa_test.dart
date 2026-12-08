import 'package:dijigoo_kurye/app.dart';
import 'package:dijigoo_kurye/doa/doa_controller.dart';
import 'package:dijigoo_kurye/doa/doa_models.dart';
import 'package:dijigoo_kurye/doa/doa_repository.dart';
import 'package:dijigoo_kurye/doa/doa_shell.dart';
import 'package:dijigoo_kurye/doa/doa_store.dart';
import 'package:dijigoo_kurye/session.dart';
import 'package:dijigoo_kurye/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  DoaDraft ready({
    DoaFirmType type = DoaFirmType.sole,
    DoaSiteKind site = DoaSiteKind.headquarters,
    String branch = '',
    String sign = 'Moda Kafe',
    String legal = 'Mehmet Yılmaz',
    String tax = '1234567890',
    DoaTaxIdType taxType = DoaTaxIdType.vkn,
  }) {
    return DoaDraft(
      firmType: type,
      businessType: 'Kafe',
      signName: sign,
      legalName: legal,
      taxIdType: taxType,
      taxId: tax,
      siteKind: site,
      branchName: branch,
      city: 'İstanbul',
      district: 'Kadıköy',
      neighborhood: 'Caferağa',
      line: 'Moda Cad. No:25',
      lat: 40.98,
      lng: 29.02,
      locationSource: 'GPS',
      firstName: 'Mehmet',
      lastName: 'Yılmaz',
      mobile: '05321234567',
      email: 'mehmet.yilmaz@gmail.com',
      files: {
        DoaSlot.storefrontSign: const DoaAsset(path: 'test://sign'),
        DoaSlot.storefrontEntrance: const DoaAsset(path: 'test://door'),
        DoaSlot.ekB: const DoaAsset(path: 'test://ekb'),
        if (type == DoaFirmType.sole) ...{
          DoaSlot.taxPlate: const DoaAsset(path: 'test://tax'),
          DoaSlot.idCombined: const DoaAsset(path: 'test://id'),
        } else ...{
          DoaSlot.taxPlate: const DoaAsset(path: 'test://tax'),
          DoaSlot.signatureCircular: const DoaAsset(path: 'test://circular'),
          DoaSlot.tradeRegistry: const DoaAsset(path: 'test://registry'),
        },
      },
    );
  }

  test('şahıs kimliği tek slottur, tüzelde kimlik yoktur', () {
    expect(requiredSlots(DoaFirmType.sole), [
      DoaSlot.taxPlate,
      DoaSlot.idCombined,
    ]);
    expect(
      requiredSlots(DoaFirmType.legal),
      isNot(contains(DoaSlot.idCombined)),
    );
    expect(
      requiredSlots(DoaFirmType.legal),
      contains(DoaSlot.signatureCircular),
    );
    expect(
      optionalSlots(DoaFirmType.legal),
      contains(DoaSlot.activityCertificate),
    );
    expect(ready().documentsOk, isTrue);
    expect(ready(type: DoaFirmType.legal).documentsOk, isTrue);
    final soleMissingId = ready().copyWith(
      files: {
        DoaSlot.storefrontSign: const DoaAsset(path: 'a'),
        DoaSlot.storefrontEntrance: const DoaAsset(path: 'b'),
        DoaSlot.taxPlate: const DoaAsset(path: 'c'),
        DoaSlot.ekB: const DoaAsset(path: 'd'),
      },
    );
    expect(soleMissingId.documentsOk, isFalse);
  });

  test('şube adı zorunlu, taxIdType ve 100/250 sınırı gönderimi kapatır', () {
    expect(ready(site: DoaSiteKind.branch).businessOk, isFalse);
    expect(
      ready(site: DoaSiteKind.branch, branch: 'Kadıköy').businessOk,
      isTrue,
    );
    expect(ready().copyWith(clearTaxIdType: true).businessOk, isFalse);
    expect(
      ready(tax: '12345678901', taxType: DoaTaxIdType.vkn).businessOk,
      isFalse,
    );
    expect(
      ready(tax: '12345678901', taxType: DoaTaxIdType.tckn).businessOk,
      isTrue,
    );
    expect(ready(sign: 'A' * 100).canSubmit, isTrue);
    expect(ready(sign: 'A' * 101).canSubmit, isFalse);
    expect(ready(legal: 'B' * 250).canSubmit, isTrue);
    expect(ready(legal: 'B' * 251).canSubmit, isFalse);
    expect(ready().copyWith(email: '').canSubmit, isFalse);
  });

  test(
    'iade aynı numarayı tutar, 5022 hakedişi açar, çizelge dört gruptur',
    () {
      final repo = DoaRepository(store: DoaStore(memoryOnly: true));
      final returned = repo.visits.firstWhere(
        (a) => a.number.endsWith('000221'),
      );
      final again = repo.replaceDocument(
        id: returned.id,
        slot: DoaSlot.taxPlate,
        path: 'test://tax-2',
      );
      expect(again?.number, 'HRK-2611-000221');
      expect(again?.status, DoaStatus.digitalReview);
      expect(again?.issues.any((i) => i.slot == DoaSlot.taxPlate), isFalse);

      final paid = repo.visits.firstWhere((a) => a.number.endsWith('000390'));
      expect(paid.commissionStarted, isTrue);
      expect(paid.status, DoaStatus.physical5022);
      for (final group in DoaGroup.values) {
        expect(groupTitle(group), isNotEmpty);
      }
      expect(groupOf(paid.status), DoaGroup.physical);
      expect(groupDetail(DoaGroup.field, paid.status), 'Kayıt alındı');
      expect(groupDetail(DoaGroup.physical, paid.status), contains('5022'));

      final open = repo.visits.firstWhere((a) => a.number.endsWith('000221'));
      expect(open.custodyWithCourier, isTrue);
      expect(paid.custodyWithCourier, isFalse);
      expect(
        DoaIssue(slot: DoaSlot.taxPlate, code: 'data_mismatch').label,
        'Bilgi uyuşmazlığı',
      );
    },
  );

  test('açık VKN kaydı yeni numara açmaz; F-01 HRK biçimindedir', () {
    final repo = DoaRepository(store: DoaStore(memoryOnly: true));
    final draft = ready(
      site: DoaSiteKind.branch,
      branch: 'Kadıköy Şubesi',
      sign: 'Başka Tabela',
    );
    final result = repo.submit(draft);
    expect(result.created, isFalse);
    expect(result.application.number, 'HRK-2611-000458');

    final fresh = repo.submit(
      ready(tax: '9988776655', sign: 'Yeni Büfe', legal: 'Yeni Büfe'),
    );
    expect(fresh.created, isTrue);
    expect(fresh.application.number, matches(RegExp(r'^HRK-\d{4}-\d{6}$')));
    expect(fresh.application.barcode, fresh.application.number);
  });

  testWidgets('eksik özette gönderim kapalı kalır', (tester) async {
    final ctrl = DoaController(
      repository: DoaRepository(store: DoaStore(memoryOnly: true)),
    );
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
    final send = tester.widget<DgButton>(find.byKey(const Key('doa-continue')));
    expect(send.onPressed, isNull);
    expect(find.text('Rota'), findsNothing);
    expect(find.text('Tara'), findsNothing);
  });

  testWidgets('başvuru alınmayan ziyaret sonuçla kaydedilir', (tester) async {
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
    await tester.ensureVisible(find.byKey(const Key('doa-visit-only')));
    await tester.tap(find.byKey(const Key('doa-visit-only')));
    await tester.pumpAndSettle();
    final save = find.byKey(const Key('doa-visit-save'));
    expect(tester.widget<DgButton>(save).onPressed, isNull);
    await _fill(tester, 'Tabela adı', 'Kapalı Büfe');
    await tester.tap(find.byKey(const Key('doa-outcome-CLOSED')));
    await tester.pump();
    expect(tester.widget<DgButton>(save).onPressed, isNotNull);
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('doa-visit-save')), findsNothing);
    expect(find.text('Ziyaret kaydedildi.'), findsOneWidget);
    expect(ctrl.draft, isNull);
  });

  testWidgets(
    'şahıs sihirbazı gönderir, takip dört grubu ve iade numarasını gösterir',
    (tester) async {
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
      await tester.tap(find.byKey(const Key('doa-firm-sole')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('doa-continue')));
      await tester.pumpAndSettle();

      await _fill(tester, 'Tabela adı', 'Sahil Büfe');
      await _fill(tester, 'Resmî unvan', 'Ali Demir');
      await _fill(tester, 'VKN', '9876543210');
      await tester.tap(find.text('Kafe'));
      await tester.pump();
      await tester.ensureVisible(find.text('Merkez'));
      await tester.tap(find.text('Merkez'));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('doa-continue')));
      await tester.tap(find.byKey(const Key('doa-continue')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('doa-map')), findsOneWidget);
      await _fill(tester, 'İl', 'İstanbul');
      await _fill(tester, 'İlçe', 'Kadıköy');
      await _fill(tester, 'Mahalle', 'Caferağa');
      await _fill(tester, 'Açık adres', 'Moda Cad. No:4');
      await tester.tap(find.byKey(const Key('doa-continue')));
      await tester.pumpAndSettle();

      await _fill(tester, 'Ad', 'Ali');
      await _fill(tester, 'Soyad', 'Demir');
      await _fill(tester, 'Cep telefonu', '05320001122');
      await _fill(tester, 'E-posta', 'ali.demir@gmail.com');
      await tester.tap(find.byKey(const Key('doa-continue')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Fotoğraf çek').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fotoğraf çek'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('doa-continue')));
      await tester.pumpAndSettle();

      expect(find.text('Kimlik, ön ve arka (tek kare)'), findsOneWidget);
      expect(find.text('İmza sirküleri'), findsNothing);
      await _tapInCard(tester, 'Vergi levhası', 'Çek');
      await _tapInCard(tester, 'Kimlik, ön ve arka (tek kare)', 'Çek');
      expect(find.text('Sayfa Ekle'), findsWidgets);
      await tester.tap(find.byKey(const Key('doa-continue')));
      await tester.pumpAndSettle();

      await _tapInCard(tester, 'İmzalı EK-B', 'Çek');
      await tester.tap(find.byKey(const Key('doa-continue')));
      await tester.pumpAndSettle();

      expect(find.text('Başvuruyu Gönder'), findsOneWidget);
      await tester.tap(find.byKey(const Key('doa-continue')));
      await tester.pumpAndSettle();
      expect(find.textContaining('HRK-'), findsWidgets);
      expect(find.byKey(const Key('doa-barcode')), findsOneWidget);
      expect(find.byKey(const Key('doa-custody')), findsOneWidget);
      expect(find.text('Saha'), findsOneWidget);
      expect(find.text('Dijital kontrol'), findsOneWidget);
      expect(find.text('Başvuru'), findsOneWidget);
      expect(find.text('Fiziksel form'), findsOneWidget);

      Navigator.of(tester.element(find.text('Saha'))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Görevler'));
      await tester.pumpAndSettle();
      await _tapListItem(tester, find.text('Moda Fırın'));
      expect(find.byKey(const Key('doa-commission')), findsOneWidget);
      expect(
        find.text('Hakediş başladı. Evrak merkezde teslim alındı.'),
        findsOneWidget,
      );

      Navigator.of(tester.element(find.byKey(const Key('doa-commission'))))
          .pop();
      await tester.pumpAndSettle();
      await _tapListItem(tester, find.text('Sahil Kafe'));
      expect(find.text('HRK-2611-000221'), findsWidgets);
      expect(find.byKey(const Key('doa-self-service')), findsOneWidget);
      await tester.tap(find.byKey(const Key('doa-reupload-taxPlate')));
      await tester.pumpAndSettle();
      expect(find.text('HRK-2611-000221'), findsWidgets);
      expect(find.text('Kontrol bekliyor'), findsWidgets);
    },
  );

  testWidgets('doa.only kurye kabuğunu açmaz', (tester) async {
    final session = SessionController(initialPhase: AppPhase.main);
    session.doaOnly = true;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sessionProvider.overrideWith((ref) => session)],
        child: const DijigooApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('DOA Saha'), findsOneWidget);
    expect(find.text('Rota'), findsNothing);
    expect(find.text('Tara'), findsNothing);
  });
}

Future<void> _tapInCard(
  WidgetTester tester,
  String title,
  String action,
) async {
  final card = find.ancestor(
    of: find.text(title),
    matching: find.byType(DgCard),
  );
  final button = find.descendant(of: card, matching: find.text(action));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _fill(WidgetTester tester, String label, String value) async {
  final field = find.byWidgetPredicate(
    (widget) => widget is TextField && widget.decoration?.labelText == label,
  );
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pump();
}

/// Listedeki öğeyi ekranın üst üçte birine kaydırıp dokunur; alt gezinme
/// çubuğunun arkasında kalmasın.
Future<void> _tapListItem(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    final list = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .hitTestable()
        .first;
    await tester.scrollUntilVisible(finder, -300, scrollable: list);
  }
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.3);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
