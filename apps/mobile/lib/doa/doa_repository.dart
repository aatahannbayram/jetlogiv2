import 'doa_api.dart';
import 'doa_models.dart';
import 'doa_store.dart';

/// Sözleşme şeklindeki demo kayıt. Servis gelene kadar ekranlar bunu okur.
/// [api] bağlı olsa da bu katman henüz ağa gitmez; sözleşme [DoaApi] içindedir.
class DoaRepository {
  DoaRepository({this.api, DoaStore? store, List<DoaApplication>? seed})
    : store = store ?? DoaStore(),
      applications = List.of(seed ?? demoDoaApplications());

  final DoaApi? api;
  final DoaStore store;
  final List<DoaApplication> applications;
  int _seq = 500;

  Future<void> load() => store.load();

  DoaCounts counts() {
    final pending = store.drafts.length;
    final returned = applications
        .where((a) => a.status == DoaStatus.needsDocument)
        .length;
    final done = applications.where((a) => statusIsDone(a.status)).length;
    final active = applications
        .where(
          (a) =>
              statusIsOpen(a.status) &&
              a.status != DoaStatus.needsDocument &&
              a.status != DoaStatus.draft,
        )
        .length;
    return DoaCounts(
      active: active,
      done: done,
      returned: returned,
      pending: pending,
    );
  }

  List<DoaApplication> get visits {
    final list = List<DoaApplication>.of(applications);
    list.sort((a, b) {
      final ar = a.status == DoaStatus.needsDocument ? 0 : 1;
      final br = b.status == DoaStatus.needsDocument ? 0 : 1;
      if (ar != br) return ar.compareTo(br);
      return b.number.compareTo(a.number);
    });
    return list;
  }

  DoaApplication? findOpen(DoaDraft draft) {
    for (final app in applications) {
      if (!statusIsOpen(app.status)) continue;
      if (app.clientId == draft.clientId) continue;
      if (sameBusiness(app.form, draft)) return app;
    }
    return null;
  }

  DoaApplication? byNumber(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return null;
    for (final app in applications) {
      if (app.number.toLowerCase() == q ||
          app.form.taxId.replaceAll(RegExp(r'\D'), '') ==
              q.replaceAll(RegExp(r'\D'), '')) {
        return app;
      }
    }
    return null;
  }

  /// Gönderim. Açık kayıt varsa onu döner ve [created] false olur.
  ({DoaApplication application, bool created}) submit(DoaDraft draft) {
    final existing = findOpen(draft);
    if (existing != null) return (application: existing, created: false);
    final now = DateTime.now();
    final number = _hrkNumber(now);
    final app = DoaApplication(
      id: draft.clientId,
      clientId: draft.clientId,
      number: number,
      barcodePayload: number,
      status: DoaStatus.digitalReview,
      form: draft,
      marks: [
        DoaMark(status: DoaStatus.visitReceived, at: now),
        DoaMark(
          status: DoaStatus.digitalReview,
          at: now.add(const Duration(minutes: 1)),
        ),
      ],
    );
    applications.insert(0, app);
    store.remove(draft.clientId);
    return (application: app, created: true);
  }

  /// F-01: `HRK-yymm-######` (önek sunucu tarafında proje/kategoriye göre değişebilir).
  String _hrkNumber(DateTime now) {
    final yy = (now.year % 100).toString().padLeft(2, '0');
    final mm = now.month.toString().padLeft(2, '0');
    final seq = _seq.toString().padLeft(6, '0');
    _seq += 1;
    return 'HRK-$yy$mm-$seq';
  }

  DoaApplication? replaceDocument({
    required String id,
    required DoaSlot slot,
    required String path,
  }) {
    final i = applications.indexWhere((a) => a.id == id);
    if (i < 0) return null;
    final current = applications[i];
    if (current.status != DoaStatus.needsDocument) return null;
    final files = Map<DoaSlot, DoaAsset>.of(current.form.files);
    files[slot] = DoaAsset(path: path);
    final issues = current.issues.where((issue) => issue.slot != slot).toList();
    final next = current.copyWith(
      form: current.form.copyWith(files: files),
      issues: issues,
      status: issues.isEmpty ? DoaStatus.digitalReview : current.status,
      marks: [
        ...current.marks,
        if (issues.isEmpty)
          DoaMark(status: DoaStatus.digitalReview, at: DateTime.now()),
      ],
    );
    applications[i] = next;
    return next;
  }
}

List<DoaApplication> demoDoaApplications() {
  final at = DateTime(2026, 11, 23, 10, 24);
  DoaDraft base({
    required String id,
    required String sign,
    required String district,
  }) {
    return DoaDraft(
      clientId: id,
      firmType: DoaFirmType.legal,
      businessType: 'Restoran',
      signName: sign,
      legalName: '$sign Gıda San. ve Tic. Ltd. Şti.',
      taxIdType: DoaTaxIdType.vkn,
      taxId: '1234567890',
      siteKind: DoaSiteKind.branch,
      branchName: '$district Şubesi',
      city: 'İstanbul',
      district: district,
      neighborhood: 'Caferağa',
      line: 'Moda Cad. No:25',
      postalCode: '34710',
      street: 'Moda Caddesi',
      door: '25',
      unit: '1',
      lat: 40.986431,
      lng: 29.025327,
      firstName: 'Mehmet',
      lastName: 'Yılmaz',
      mobile: '+905321234567',
      workPhone: '+902163456789',
      email: 'mehmet.yilmaz@gmail.com',
      files: {
        DoaSlot.taxPlate: const DoaAsset(path: 'demo://tax'),
        DoaSlot.signatureCircular: const DoaAsset(path: 'demo://sign'),
        DoaSlot.tradeRegistry: const DoaAsset(path: 'demo://registry'),
        DoaSlot.ekB: const DoaAsset(path: 'demo://ekb'),
        DoaSlot.storefrontSign: const DoaAsset(path: 'demo://signboard'),
        DoaSlot.storefrontEntrance: const DoaAsset(path: 'demo://door'),
      },
    );
  }

  return [
    DoaApplication(
      id: 'doa-458',
      clientId: 'doa-458',
      number: 'HRK-2611-000458',
      barcodePayload: 'HRK-2611-000458',
      status: DoaStatus.physical5021,
      form: base(id: 'doa-458', sign: 'Lezzet Durağı', district: 'Kadıköy'),
      marks: [
        DoaMark(status: DoaStatus.visitReceived, at: at),
        DoaMark(
          status: DoaStatus.digitalReview,
          at: at.add(const Duration(minutes: 13)),
        ),
        DoaMark(
          status: DoaStatus.digitalApproved,
          at: at.add(const Duration(hours: 6)),
        ),
        DoaMark(
          status: DoaStatus.inReview,
          at: at.add(const Duration(days: 2)),
        ),
        DoaMark(
          status: DoaStatus.approved,
          at: at.add(const Duration(days: 6)),
        ),
        DoaMark(
          status: DoaStatus.physical5021,
          at: at.add(const Duration(days: 7)),
        ),
      ],
    ),
    DoaApplication(
      id: 'doa-390',
      clientId: 'doa-390',
      number: 'HRK-2611-000390',
      barcodePayload: 'HRK-2611-000390',
      status: DoaStatus.physical5022,
      receivedAtCenter: DateTime(2026, 11, 28, 15, 40),
      form: base(id: 'doa-390', sign: 'Moda Fırın', district: 'Kadıköy'),
      marks: [
        DoaMark(status: DoaStatus.visitReceived, at: at),
        DoaMark(
          status: DoaStatus.approved,
          at: at.add(const Duration(days: 4)),
        ),
        DoaMark(
          status: DoaStatus.physical5022,
          at: DateTime(2026, 11, 28, 15, 40),
        ),
      ],
    ),
    DoaApplication(
      id: 'doa-221',
      clientId: 'doa-221',
      number: 'HRK-2611-000221',
      barcodePayload: 'HRK-2611-000221',
      status: DoaStatus.needsDocument,
      form: base(id: 'doa-221', sign: 'Sahil Kafe', district: 'Beşiktaş'),
      issues: const [DoaIssue(slot: DoaSlot.taxPlate, code: 'unreadable')],
      marks: [
        DoaMark(status: DoaStatus.visitReceived, at: at),
        DoaMark(
          status: DoaStatus.needsDocument,
          at: at.add(const Duration(hours: 5)),
        ),
      ],
    ),
    DoaApplication(
      id: 'doa-175',
      clientId: 'doa-175',
      number: 'HRK-2611-000175',
      barcodePayload: 'HRK-2611-000175',
      visitKind: DoaVisitKind.targetedFix,
      status: DoaStatus.needsDocument,
      form: base(id: 'doa-175', sign: 'Kordon Pastane', district: 'Beşiktaş'),
      issues: const [
        DoaIssue(slot: DoaSlot.ekB, code: 'data_mismatch'),
        DoaIssue(slot: DoaSlot.signatureCircular, code: 'wrong_document'),
      ],
      marks: [
        DoaMark(status: DoaStatus.visitReceived, at: at),
        DoaMark(
          status: DoaStatus.needsDocument,
          at: at.add(const Duration(hours: 8)),
        ),
      ],
    ),
    DoaApplication(
      id: 'doa-100',
      clientId: 'doa-100',
      number: 'HRK-2610-000100',
      barcodePayload: 'HRK-2610-000100',
      status: DoaStatus.physical5025,
      receivedAtCenter: DateTime(2026, 10, 2, 11),
      form: base(id: 'doa-100', sign: 'Ada Otel', district: 'Adalar'),
      marks: [
        DoaMark(status: DoaStatus.visitReceived, at: DateTime(2026, 9, 12)),
        DoaMark(status: DoaStatus.physical5025, at: DateTime(2026, 10, 4, 16)),
      ],
    ),
  ];
}
