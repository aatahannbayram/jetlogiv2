import 'package:dijigoo_kurye/doa/doa_controller.dart';
import 'package:dijigoo_kurye/doa/doa_live.dart';
import 'package:dijigoo_kurye/doa/doa_models.dart';
import 'package:dijigoo_kurye/doa/doa_repository.dart';
import 'package:dijigoo_kurye/doa/doa_shell.dart';
import 'package:dijigoo_kurye/doa/doa_store.dart';
import 'package:dijigoo_kurye/doa/doa_ui.dart';
import 'package:dijigoo_kurye/doa/doa_wizard.dart';
import 'package:dijigoo_kurye/session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Ruken'in WhatsApp ekranlarındaki üç DOA sihirbazı hatası
/// (plan: whatsapp_ekran_analizi, madde 1-3).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('1. il, ilçe, mahalle araması', () {
    const cities = [
      'Adana',
      'Ankara',
      'Antalya',
      'Bursa',
      'Ceyhan',
      'Isparta',
      'İstanbul',
      'İzmir',
      'Kocaeli',
      'Iğdır',
    ];

    test('İ ve I düz i olur, sonra küçük harf', () {
      expect(doaSearchKey('İSTANBUL'), 'istanbul');
      expect(doaSearchKey('Isparta'), 'isparta');
      expect(doaPickerFilter(cities, (s) => s, 'ista'), ['İstanbul']);
      expect(doaPickerFilter(cities, (s) => s, 'İSTA'), ['İstanbul']);
      expect(doaPickerFilter(cities, (s) => s, 'cey'), ['Ceyhan']);
      expect(doaPickerFilter(cities, (s) => s, 'isp'), ['Isparta']);
      expect(doaPickerFilter(cities, (s) => s, 'izm'), ['İzmir']);
      expect(doaPickerFilter(cities, (s) => s, '  '), cities);
    });

    testWidgets('seçici kutusunda ista İstanbul, cey Ceyhan bulur', (
      tester,
    ) async {
      String? picked;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => picked = await showDoaPicker<String>(
                context,
                title: 'İl',
                options: cities,
                label: (s) => s,
              ),
              child: const Text('aç'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('aç'));
      await tester.pumpAndSettle();
      final search = find.byType(TextField);
      await tester.enterText(search, 'ista');
      await tester.pump();
      expect(find.text('İstanbul'), findsOneWidget);
      expect(find.text('Ankara'), findsNothing);
      await tester.enterText(search, 'cey');
      await tester.pump();
      expect(find.text('Ceyhan'), findsOneWidget);
      expect(find.text('İstanbul'), findsNothing);
      await tester.tap(find.text('Ceyhan'));
      await tester.pumpAndSettle();
      expect(picked, 'Ceyhan');
    });
  });

  group('2. telefon biçimi', () {
    TextEditingValue type(String text) => const DoaPhoneFormatter()
        .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text));

    test('yazarken yalnız rakam, en fazla 11 hane', () {
      expect(type('0532 123 45 67').text, '05321234567');
      expect(type('053212345678901234').text, '05321234567');
      expect(type('+90 532 123 45 67').text, '5321234567');
      expect(type('abc').text, '');
    });

    test('yeşil tik yalnız 05 ile başlayan 11 hanede', () {
      expect(doaPhoneValid('05321234567'), isTrue);
      expect(doaPhoneValid('0532 123 45 67'), isTrue);
      expect(doaPhoneValid('5321234567'), isFalse);
      expect(doaPhoneValid('03234234234'), isFalse);
      expect(doaPhoneValid('053212345678'), isFalse);
      expect(doaPhoneValid(''), isFalse);
    });

    test('gönderimdeki doaPhone düzeltmesi aynı kalır', () {
      expect(doaPhone('5321234567'), '05321234567');
      expect(doaPhone('+90 532 123 45 67'), '05321234567');
      expect(doaPhone('0532 123 45 67'), '05321234567');
    });

    testWidgets('yetkili adımı: fazla hane kesilir, tik ve önizleme doğruda', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final ctrl = DoaController(
        repository: DoaRepository(store: DoaStore(memoryOnly: true)),
      )..locate = () async => (lat: 40.98, lng: 29.02, accuracy: 5.0);
      await _openContactStep(tester, ctrl);

      final mobile = _field('Cep telefonu');
      final work = _field('İşyeri telefonu');

      await tester.enterText(mobile, '053212345678901234');
      await tester.pump();
      expect(_text(tester, mobile), '05321234567');
      expect(ctrl.draft!.mobile, '05321234567');
      expect(_tick('doa-mobile'), findsOneWidget);
      expect(find.text('(0532) 123 45 67'), findsOneWidget);

      // 05 ile başlamayan 11 hane: tik ve önizleme yok.
      await tester.enterText(mobile, '03234234234');
      await tester.pump();
      expect(_tick('doa-mobile'), findsNothing);
      expect(find.text('(0323) 423 42 34'), findsNothing);

      // 10 hane: tik yok.
      await tester.enterText(mobile, '5321234567');
      await tester.pump();
      expect(_tick('doa-mobile'), findsNothing);

      // İşyeri boş kalabilir; doluysa aynı kural.
      expect(_tick('doa-work-phone'), findsNothing);
      await tester.enterText(work, '0216 555 44 3322');
      await tester.pump();
      expect(_text(tester, work), '02165554433');
      expect(_tick('doa-work-phone'), findsNothing);
      await tester.enterText(work, '05551112233');
      await tester.pump();
      expect(_tick('doa-work-phone'), findsOneWidget);
      expect(find.text('(0555) 111 22 33'), findsOneWidget);
    });
  });

  group('3. mahalle listesi takılı kalmaz', () {
    testWidgets('boş ilçe elle yazmaya geçer, Ceyhan seçilince listeye döner', (
      tester,
    ) async {
      final ctrl = _PlacesCtrl();
      await tester.pumpWidget(_PlacesHarness(ctrl: ctrl));

      await _pick(tester, 'İl', 'Adana');
      await _pick(tester, 'İlçe', 'Boşilçe');
      // Liste boş: elle yazma kendiliğinden açılır.
      expect(find.text('Listede olmayan mahalle'), findsOneWidget);
      expect(find.text('Mahalle listede yok'), findsNothing);

      await _pick(tester, 'İlçe', 'Ceyhan');
      // İlçe değişti: bayrak kapanır, mahalle listeden seçilir.
      expect(find.text('Listede olmayan mahalle'), findsNothing);
      expect(find.text('Mahalle listede yok'), findsOneWidget);
      await _pick(tester, 'Mahalle', 'Cumhuriyet');
      expect(_harness(tester).draft.neighborhoodId, 31);
      expect(_harness(tester).draft.neighborhood, 'Cumhuriyet');
    });

    testWidgets('il değişince de bayrak kapanır', (tester) async {
      final ctrl = _PlacesCtrl();
      await tester.pumpWidget(_PlacesHarness(ctrl: ctrl));
      await _pick(tester, 'İl', 'Adana');
      await _pick(tester, 'İlçe', 'Ceyhan');
      await tester.tap(find.text('Mahalle listede yok'));
      await tester.pump();
      expect(find.text('Listede olmayan mahalle'), findsOneWidget);
      await _pick(tester, 'İl', 'Ankara');
      expect(find.text('Listede olmayan mahalle'), findsNothing);
      expect(_harness(tester).draft.districtId, isNull);
    });

    testWidgets('mahalle kutusunu kapatmak elle yazmayı açmaz', (tester) async {
      final ctrl = _PlacesCtrl();
      await tester.pumpWidget(_PlacesHarness(ctrl: ctrl));
      await _pick(tester, 'İl', 'Adana');
      await _pick(tester, 'İlçe', 'Ceyhan');
      await tester.tap(_pickField('Mahalle'));
      await tester.pumpAndSettle();
      expect(find.text('Cumhuriyet'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('Listede olmayan mahalle'), findsNothing);
      expect(find.text('Mahalle listede yok'), findsOneWidget);
    });
  });
}

// ---- 2. telefon ----

Future<void> _openContactStep(WidgetTester tester, DoaController ctrl) async {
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
  await _fill(tester, 'İl', 'İstanbul');
  await _fill(tester, 'İlçe', 'Kadıköy');
  await _fill(tester, 'Mahalle', 'Caferağa');
  await _fill(tester, 'Açık adres', 'Moda Cad. No:4');
  await tester.tap(find.byKey(const Key('doa-continue')));
  await tester.pumpAndSettle();
  expect(_field('Cep telefonu'), findsOneWidget);
}

Finder _field(String label) => find.byWidgetPredicate(
  (w) => w is TextField && w.decoration?.labelText == label,
);

String _text(WidgetTester tester, Finder f) =>
    tester.widget<TextField>(f).controller!.text;

/// Alanın yeşil tik simgesi (`suffixIcon`).
Finder _tick(String key) => find.descendant(
  of: find.byKey(Key(key)),
  matching: find.byWidgetPredicate(
    (w) => w is Icon && w.icon == LucideIcons.circleCheck,
  ),
);

Future<void> _fill(WidgetTester tester, String label, String value) async {
  final field = _field(label);
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pump();
}

// ---- 3. mahalle ----

class _PlacesCtrl extends DoaController {
  _PlacesCtrl()
    : super(repository: DoaRepository(store: DoaStore(memoryOnly: true)));

  @override
  Future<List<({int id, String name})>> cities() async => const [
    (id: 1, name: 'Adana'),
    (id: 6, name: 'Ankara'),
  ];

  @override
  Future<List<({int id, String name})>> districts(int cityId) async =>
      cityId == 1
      ? const [(id: 10, name: 'Boşilçe'), (id: 11, name: 'Ceyhan')]
      : const [(id: 60, name: 'Çankaya')];

  @override
  Future<List<({int id, String name})>> neighborhoods(int districtId) async =>
      districtId == 11
      ? const [(id: 31, name: 'Cumhuriyet'), (id: 32, name: 'Konakoba')]
      : const [];
}

class _PlacesHarness extends StatefulWidget {
  const _PlacesHarness({required this.ctrl});

  final DoaController ctrl;

  @override
  State<_PlacesHarness> createState() => _PlacesHarnessState();
}

class _PlacesHarnessState extends State<_PlacesHarness> {
  DoaDraft draft = DoaDraft();

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: DoaLivePlaces(
          draft: draft,
          ctrl: widget.ctrl,
          onChanged: (d) => setState(() => draft = d),
        ),
      ),
    ),
  );
}

_PlacesHarnessState _harness(WidgetTester tester) =>
    tester.state<_PlacesHarnessState>(find.byType(_PlacesHarness));

/// Seçim alanı: etiketi ya da seçili değeri taşıyan InkWell.
Finder _pickField(String label) {
  final draftValue = find.ancestor(
    of: find.text(label),
    matching: find.byType(InkWell),
  );
  return draftValue.first;
}

Future<void> _pick(WidgetTester tester, String field, String option) async {
  await tester.tap(_pickField(field));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}
