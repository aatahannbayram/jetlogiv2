import 'package:cross_file/cross_file.dart';

import 'doa_api.dart';
import 'doa_models.dart';

/// Canlı adımın hatası ve anahtarları saklanmış taslak.
class DoaStepException implements Exception {
  DoaStepException(this.error, this.draft);

  final DoaApiException error;
  final DoaDraft draft;

  @override
  String toString() => 'DoaStepException(${error.code})';
}

/// Ekrandaki evrak yuvası ↔ sunucunun `requirementCode` değeri.
const doaEvidenceCodes = <DoaSlot, String>{
  DoaSlot.storefrontSign: 'signboardPhoto',
  DoaSlot.storefrontEntrance: 'entrancePhoto',
  DoaSlot.taxPlate: 'taxCertificate',
  DoaSlot.idCombined: 'identityCard',
  // Arka yüz ayrı yuvadır ama sunucuda aynı kodla ikinci dosyadır.
  DoaSlot.idBack: 'identityCard',
  DoaSlot.signatureCircular: 'signatureCircular',
  DoaSlot.tradeRegistry: 'tradeRegistryGazette',
  DoaSlot.ekB: 'annexB',
  DoaSlot.branchList: 'branchList',
  // Sunucuda "faaliyet belgesi" kodu yok; ek belge olarak gider.
  DoaSlot.activityCertificate: 'additionalDocument',
  DoaSlot.extra: 'additionalDocument',
};

DoaSlot? doaSlotForCode(String code) {
  for (final e in doaEvidenceCodes.entries) {
    if (e.value == code &&
        e.key != DoaSlot.activityCertificate &&
        e.key != DoaSlot.idBack) {
      return e.key;
    }
  }
  return null;
}

/// Sunucu durum kodu → uygulama durumu (renk ve davranış için).
DoaStatus doaStatusFromCode(String? code) => switch (code) {
  'DRAFT' => DoaStatus.draft,
  'DIGITAL_CONTROL' => DoaStatus.digitalReview,
  'CORRECTION' => DoaStatus.needsDocument,
  'AGENT_CALL' => DoaStatus.agentCall,
  'DBYS' => DoaStatus.dbysInProgress,
  'REVIEW' => DoaStatus.inReview,
  'APPROVED' => DoaStatus.approved,
  'REJECTED' => DoaStatus.rejected,
  'CLOSED' => DoaStatus.withdrawn,
  _ => DoaStatus.visitReceived,
};

DateTime? _date(Object? raw) =>
    raw is String ? DateTime.tryParse(raw)?.toLocal() : null;

Map<String, dynamic> _m(Object? raw) =>
    raw is Map ? Map<String, dynamic>.from(raw) : const {};

/// Liste satırı ya da detay → [DoaApplication]. Detayda form alanları da
/// dolar; listede yalnız ad, ilçe ve durum vardır.
DoaApplication doaFromServer(
  Map<String, dynamic> a, {
  List<Map<String, dynamic>> correctionItems = const [],
}) {
  final status = _m(a['status']);
  final loc = _m(a['location']);
  final company = _m(a['company']);
  final contact = _m(a['contact']);
  final observations = _m(a['observations']);
  final correction = _m(a['correction']);
  final items = correctionItems.isNotEmpty
      ? correctionItems
      : DoaApi.maps(correction['items']);
  final sole = company['isSoleProprietor'];
  final point = loc['pointTypeCode'];
  final form = DoaDraft(
    clientId: '${a['id']}',
    remoteId: a['id'] as String?,
    shipmentId: a['shipmentId'] as String?,
    dataVersion: (a['dataVersion'] as num?)?.toInt(),
    firmType: sole == true
        ? DoaFirmType.sole
        : sole == false
        ? DoaFirmType.legal
        : null,
    businessTypeCode: loc['businessTypeCode'] as String?,
    signName: '${loc['signName'] ?? a['signName'] ?? ''}',
    legalName: '${company['legalTitle'] ?? ''}',
    taxIdType: company['taxNumberType'] == 'tckn'
        ? DoaTaxIdType.tckn
        : DoaTaxIdType.vkn,
    taxId: '${company['taxNumber'] ?? ''}',
    siteKind: point == 'BRANCH'
        ? DoaSiteKind.branch
        : point == 'HEAD_OFFICE'
        ? DoaSiteKind.headquarters
        : null,
    branchName: '${loc['branchName'] ?? ''}',
    cityId: (loc['cityId'] as num?)?.toInt(),
    districtId: (loc['districtId'] as num?)?.toInt(),
    neighborhoodId: (loc['neighborhoodId'] as num?)?.toInt(),
    city: '${loc['cityName'] ?? ''}',
    district: '${loc['districtName'] ?? a['districtName'] ?? ''}',
    neighborhood: '${loc['neighborhoodName'] ?? loc['neighborhoodText'] ?? ''}',
    line: '${loc['addressLine'] ?? ''}',
    lat: (loc['latitude'] as num?)?.toDouble(),
    lng: (loc['longitude'] as num?)?.toDouble(),
    locationSource: loc['latitude'] == null
        ? null
        : (loc['locationSourceCode'] as String?) ?? 'GPS',
    firstName: '${contact['firstName'] ?? ''}',
    lastName: '${contact['lastName'] ?? ''}',
    mobile: '${contact['phone'] ?? ''}',
    workPhone: '${contact['workPhone'] ?? ''}',
    email: '${contact['email'] ?? ''}',
    observations: {
      for (final c in doaObservationFields)
        if (observations[c] is String && '${observations[c]}'.isNotEmpty)
          c: observations[c] as String,
    },
  );
  final timeline = [
    for (final t in DoaApi.maps(a['timeline']))
      DoaStep(
        code: '${t['code']}',
        label: '${t['label'] ?? t['code']}',
        state: '${t['state'] ?? 'PENDING'}',
        at: _date(t['at']),
      ),
  ];
  final updated =
      _date(a['updatedAt']) ?? _date(a['submittedAt']) ?? _date(a['createdAt']);
  return DoaApplication(
    id: '${a['id']}',
    clientId: '${a['id']}',
    // Ekranda işlem no (referenceNumber); taslakta henüz yok, iç no kullanılır.
    number: '${a['referenceNumber'] ?? a['applicationNumber'] ?? ''}',
    barcodePayload: a['barcodePayload'] as String?,
    status: doaStatusFromCode(status['code'] as String?),
    statusText: (a['statusLabel'] ?? status['label']) as String?,
    form: form,
    issues: [
      for (final item in items)
        if (item['resolved'] != true)
          DoaIssue(
            slot: doaSlotForCode('${item['fieldCode']}') ?? DoaSlot.extra,
            code: '${item['fieldCode']}',
            evidenceCode: '${item['fieldCode']}',
            labelText: item['label'] as String? ?? '${item['fieldCode']}',
            reasonText: item['reason'] as String?,
          ),
    ],
    marks: [if (updated != null) DoaMark(status: DoaStatus.draft, at: updated)],
    timeline: timeline,
    allowedActions: [
      for (final x in a['allowedActions'] as List? ?? const []) '$x',
    ],
    rejectionReason: _m(a['rejection'])['reason'] as String?,
    shipmentId: a['shipmentId'] as String?,
    dataVersion: (a['dataVersion'] as num?)?.toInt(),
    updatedAt: updated,
    warnings: [for (final w in a['warnings'] as List? ?? const []) '$w'],
  );
}

/// Canlı DOA akışı. Ekran taslağı ([DoaDraft]) adım adım sunucuya yazar.
class DoaLive {
  DoaLive(this.api, {this.readBytes = _readFile});

  final DoaApi api;

  /// Test için değiştirilebilir dosya okuyucu.
  final Future<List<int>> Function(String path) readBytes;

  static Future<List<int>> _readFile(String path) => XFile(path).readAsBytes();

  /// Katalogdaki işletme türleri.
  static List<DoaOption> businessTypes(Map<String, dynamic>? config) => [
    for (final row in DoaApi.maps(config?['businessTypes']))
      (code: '${row['code']}', label: '${row['label'] ?? row['code']}'),
  ];

  /// İşletme türü kodu → kategori (`MIN` ya da `HORECA`). Yalnız il / ilçe /
  /// mahalle listesini seçmek için; kuryeye gösterilmez. Kategorisi
  /// gelmeyen tür listede yer almaz (HORECA gibi davranır).
  static Map<String, String> businessTypeCategories(
    Map<String, dynamic>? config,
  ) => {
    for (final row in DoaApi.maps(config?['businessTypes']))
      if (row['code'] != null &&
          (row['category'] == 'MIN' || row['category'] == 'HORECA'))
        '${row['code']}': row['category'] as String,
  };

  /// Gözlem soruları için seçenekler (`config.options.employeeRange` vb.).
  /// Liste koda yazılmaz. "Alınamadı" (`NOT_OBTAINED`) yalnız çalışan
  /// sayısında geçerli cevaptır; listede varsa orada kalır.
  static Map<String, List<DoaOption>> observationOptions(
    Map<String, dynamic>? config,
  ) {
    final options = config?['options'];
    if (options is! Map) return const {};
    return {
      for (final field in doaObservationFields)
        field: [
          for (final row in DoaApi.maps(options[field]))
            if ('${row['code'] ?? ''}'.isNotEmpty &&
                (row['code'] != 'NOT_OBTAINED' || field == 'employeeRange'))
              (
                code: '${row['code']}',
                label: row['code'] == 'NOT_OBTAINED'
                    ? '${row['label'] ?? 'Alınamadı'}'
                    : '${row['label'] ?? row['code']}',
              ),
        ],
    };
  }

  /// DBYS ön kaydı (`config.dbysRegistration`, 1.21.0). Adres sunucudan
  /// gelir, koda yazılmaz. Alan yoksa ya da adres boşsa null: düğme çıkmaz.
  static DoaDbysRegistration? dbysRegistration(Map<String, dynamic>? config) {
    final raw = config?['dbysRegistration'];
    if (raw is! Map) return null;
    final url = '${raw['url'] ?? ''}'.trim();
    final uri = Uri.tryParse(url);
    if (url.isEmpty || uri == null || !uri.hasScheme) return null;
    return (
      url: url,
      openIn: '${raw['openIn'] ?? 'IN_APP_BROWSER'}',
      steps: [
        for (final step in raw['steps'] as List? ?? const [])
          if ('$step'.trim().isNotEmpty) '$step'.trim(),
      ],
    );
  }

  /// Başvurusuz ziyaret sonuçları (`config.options.visitOutcome`, APPLICATION
  /// hariç). Katalog yoksa sözleşmedeki varsayılanlar.
  static List<DoaOption> visitOutcomes(Map<String, dynamic>? config) {
    final options = config?['options'];
    final rows = options is Map ? DoaApi.maps(options['visitOutcome']) : null;
    final list = [
      for (final row in rows ?? const <Map<String, dynamic>>[])
        if (row['code'] != 'APPLICATION')
          (code: '${row['code']}', label: '${row['label'] ?? row['code']}'),
    ];
    return list.isNotEmpty
        ? list
        : const [
            (code: 'NOT_INTERESTED', label: 'İstemiyor'),
            (code: 'CLOSED', label: 'Kapalı'),
            (code: 'CONTACT_ABSENT', label: 'Yetkili yok'),
          ];
  }

  /// Ziyaret sonuçları (`config.options.visitResult`, 1.20.0). Sabit liste
  /// yok: katalog yoksa boş döner ve eski ekran ([visitOutcomes]) kalır.
  static List<DoaVisitResult> visitResults(Map<String, dynamic>? config) {
    final options = config?['options'];
    return [
      if (options is Map)
        for (final row in DoaApi.maps(options['visitResult']))
          if ('${row['code'] ?? ''}'.isNotEmpty)
            (
              code: '${row['code']}',
              label: '${row['label'] ?? row['code']}',
              requiresReason: row['requiresReason'] == true,
              requiresPhoto: row['requiresPhoto'] == true,
            ),
    ];
  }

  /// Üyelik yapılamama nedenleri (`config.options.visitReason`, 1.20.0).
  static List<DoaVisitReason> visitReasons(Map<String, dynamic>? config) {
    final options = config?['options'];
    return [
      if (options is Map)
        for (final row in DoaApi.maps(options['visitReason']))
          if ('${row['code'] ?? ''}'.isNotEmpty)
            (
              code: '${row['code']}',
              label: '${row['label'] ?? row['code']}',
              requiresRevisit: row['requiresRevisit'] == true,
              requiresNote: row['requiresNote'] == true,
              requiresPhoto: row['requiresPhoto'] == true,
              lockType: '${row['lockType'] ?? 'NONE'}',
              lockDays: (row['lockDays'] as num?)?.toInt(),
            ),
    ];
  }

  /// Sunucunun kabul ettiği tabela fotoğrafı türleri ve sınırı.
  static const visitPhotoMaxBytes = 10 * 1024 * 1024;
  static const _visitPhotoTypes = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
    'heic': 'image/heic',
    'heif': 'image/heif',
  };

  /// Tabela fotoğrafını yükler. Tür ve boyut önce telefonda denetlenir;
  /// uymayan dosya sunucuya gitmez. Güncel ziyareti döndürür.
  Future<DoaVisitRecord?> uploadVisitPhoto({
    required String visitId,
    required String path,
    required String idempotencyKey,
    DateTime? capturedAt,
    double? lat,
    double? lng,
  }) async {
    final name = path.split(RegExp(r'[/\\]')).last.toLowerCase();
    final dot = name.lastIndexOf('.');
    final ext = dot < 0 ? '' : name.substring(dot + 1);
    // Kamera yolunda uzantı olmayabilir (tarayıcıda blob): JPEG sayılır.
    final type = ext.isEmpty ? 'image/jpeg' : _visitPhotoTypes[ext];
    // Telefonda yakalanan ret kalıcıdır: sunucunun döneceği kodla atılır,
    // "internet yok" sanılıp kuyruğa girmez.
    if (type == null) {
      throw DoaApiException('FILE_TYPE_NOT_ALLOWED', statusCode: 415);
    }
    final bytes = await readBytes(path);
    if (bytes.isEmpty) throw DoaApiException('FILE_EMPTY', statusCode: 400);
    if (bytes.length > visitPhotoMaxBytes) {
      throw DoaApiException('FILE_TOO_LARGE', statusCode: 413);
    }
    final visit = await api.uploadVisitPhoto(
      visitId: visitId,
      bytes: bytes,
      filename: 'tabela.${ext.isEmpty ? 'jpg' : ext}',
      contentType: type,
      idempotencyKey: idempotencyKey,
      capturedAt: capturedAt,
      latitude: lat,
      longitude: lng,
    );
    return visit['id'] == null ? null : DoaVisitRecord.fromJson(visit);
  }

  /// Ziyaret geçmişi (bir sayfa).
  Future<({List<DoaVisitRecord> items, String? next})> visitHistory({
    String? cursor,
  }) async {
    final page = await api.visits(cursor: cursor);
    return (
      items: [
        for (final row in page.items)
          if (row['id'] != null) DoaVisitRecord.fromJson(row),
      ],
      next: page.next,
    );
  }

  /// Başvurularım + açık düzeltmeler (düzeltme gerekçeleri listede görünsün).
  Future<List<DoaApplication>> list() async {
    final page = await api.applications();
    List<Map<String, dynamic>> corrections = const [];
    try {
      corrections = await api.corrections();
    } catch (_) {}
    final byApp = {
      for (final c in corrections)
        '${c['applicationId']}': DoaApi.maps(c['items']),
    };
    return [
      for (final row in page.items)
        doaFromServer(row, correctionItems: byApp['${row['id']}'] ?? const []),
    ];
  }

  Future<DoaApplication> detail(String id) async =>
      doaFromServer(await api.application(id));

  /// İşletme adımı: ziyaret ve taslak başvuru yoksa açar.
  ///
  /// Her yeni gövde yeni anahtar alır. Aynı anahtar yalnız aynı gövdenin
  /// ağ veya 5xx yeniden denemesinde gider. Başvuru anahtarı ziyaret
  /// anahtarından ayrıdır. 4xx iş kuralında ikinci kez gönderilmez.
  Future<DoaDraft> ensureRemote(DoaDraft d) async {
    if (d.remoteId != null && d.shipmentId != null) return d;
    final draft = d.keyedForVisit();
    try {
      final visit = await api.createVisit(
        visitBody(draft, 'APPLICATION', visitedAt: draft.visitedAtIso!),
        idempotencyKey: draft.visitKey!,
      );
      final withApp = draft.keyedForApplication();
      try {
        final app = await api.createApplication(
          visitId: '${visit['id']}',
          idempotencyKey: withApp.appKey!,
        );
        return withApp.copyWith(
          remoteId: app['id'] as String?,
          shipmentId: app['shipmentId'] as String?,
          dataVersion: (app['dataVersion'] as num?)?.toInt(),
        );
      } on DoaApiException catch (e) {
        throw DoaStepException(e, withApp);
      }
    } on DoaApiException catch (e) {
      throw DoaStepException(e, draft);
    }
  }

  /// `POST courier-doa/visits` gövdesi (çevrimdışı `DOA_VISIT` ile aynı).
  /// Koordinat yalnız kaynağı biliniyorsa gider: `GPS` ya da `MANUAL_PIN`.
  /// Kaynağı olmayan koordinat (eski taslaklardaki sabit nokta) gönderilmez.
  static Map<String, Object?> visitBody(
    DoaDraft d,
    String outcomeCode, {
    required String visitedAt,
    String? note,
    String? reasonCode,
    DateTime? revisitAt,
  }) {
    final located = d.lat != null && d.lng != null && d.locationSource != null;
    return {
      'location': {
        'signName': d.signName.trim(),
        'businessTypeCode': ?d.businessTypeCode,
        if (d.siteKind != null)
          'pointTypeCode': d.siteKind == DoaSiteKind.branch
              ? 'BRANCH'
              : 'HEAD_OFFICE',
        if (d.siteKind == DoaSiteKind.branch && d.branchName.trim().isNotEmpty)
          'branchName': d.branchName.trim(),
        if (located) 'locationSourceCode': d.locationSource,
      },
      'outcomeCode': outcomeCode,
      'reasonCode': ?reasonCode,
      'revisitAt': ?revisitAt?.toUtc().toIso8601String(),
      'visitedAt': visitedAt,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      if (located) 'latitude': d.lat,
      if (located) 'longitude': d.lng,
    };
  }

  /// Bir adımın alanları (rehberdeki "Ekran → PATCH alanları").
  static Map<String, Object?> patchBody(DoaDraft d, int step) => switch (step) {
    0 || 1 => {
      'company': {
        if (d.firmType != null)
          'isSoleProprietor': d.firmType == DoaFirmType.sole,
        'legalTitle': d.legalName.trim(),
        'taxNumber': d.taxId.replaceAll(RegExp(r'\D'), ''),
        if (d.taxIdType != null)
          'taxNumberType': d.taxIdType == DoaTaxIdType.tckn ? 'tckn' : 'vkn',
      },
      'location': {
        'signName': d.signName.trim(),
        'businessTypeCode': ?d.businessTypeCode,
        if (d.siteKind != null)
          'pointTypeCode': d.siteKind == DoaSiteKind.branch
              ? 'BRANCH'
              : 'HEAD_OFFICE',
        'branchName': d.siteKind == DoaSiteKind.branch
            ? d.branchName.trim()
            : null,
      },
      if (d.observations.isNotEmpty)
        'observations': {
          for (final c in doaObservationFields)
            if ((d.observations[c] ?? '').isNotEmpty) c: d.observations[c],
        },
    },
    2 => {
      'location': {
        'cityId': ?d.cityId,
        'districtId': ?d.districtId,
        if (d.neighborhoodId != null)
          'neighborhoodId': d.neighborhoodId
        else if (d.neighborhood.trim().length >= 2)
          'neighborhoodText': d.neighborhood.trim(),
        'addressLine': [
          d.line.trim(),
          if (d.street.trim().isNotEmpty) d.street.trim(),
          if (d.door.trim().isNotEmpty) 'No:${d.door.trim()}',
          if (d.unit.trim().isNotEmpty) 'D:${d.unit.trim()}',
        ].join(' '),
        if (d.lat != null && d.lng != null && d.locationSource != null) ...{
          'latitude': d.lat,
          'longitude': d.lng,
          'locationSourceCode': d.locationSource,
        },
      },
    },
    3 => {
      'contact': {
        'firstName': d.firstName.trim(),
        'lastName': d.lastName.trim(),
        'phone': doaPhone(d.mobile),
        'email': d.email.trim(),
        if (d.workPhone.trim().isNotEmpty) 'workPhone': d.workPhone.trim(),
      },
    },
    _ => const {},
  };

  /// Adımı kaydeder; yeni `dataVersion` ile taslağı döner. Sürüm çakışmasında
  /// güncel sürümü okuyup bir kez yeniden dener.
  Future<({DoaDraft draft, List<String> warnings})> save(
    DoaDraft d,
    int step,
  ) async {
    var draft = step <= 1 ? await ensureRemote(d) : d;
    final body = patchBody(draft, step);
    if (body.isEmpty || draft.remoteId == null) {
      return (draft: draft, warnings: const <String>[]);
    }
    Map<String, dynamic> res;
    try {
      try {
        res = await api.patch(draft.remoteId!, {
          'dataVersion': draft.dataVersion ?? 1,
          ...body,
        });
      } on DoaApiException catch (e) {
        if (e.code != 'DOA_VERSION_CONFLICT') rethrow;
        final fresh = await api.application(draft.remoteId!);
        res = await api.patch(draft.remoteId!, {
          'dataVersion': (fresh['dataVersion'] as num?)?.toInt() ?? 1,
          ...body,
        });
      }
    } on DoaApiException catch (e) {
      throw DoaStepException(e, draft);
    }
    draft = draft.copyWith(dataVersion: (res['dataVersion'] as num?)?.toInt());
    return (
      draft: draft,
      warnings: [for (final w in res['warnings'] as List? ?? const []) '$w'],
    );
  }

  /// Fotoğraf ya da PDF'i ilgili belge koduyla yükler.
  Future<void> upload({
    required String shipmentId,
    required String requirementCode,
    required String path,
    double? lat,
    double? lng,
    String? idempotencyKey,
    DateTime? capturedAt,
  }) async {
    final bytes = await readBytes(path);
    final pdf = path.toLowerCase().endsWith('.pdf');
    await api.uploadEvidence(
      shipmentId: shipmentId,
      requirementCode: requirementCode,
      bytes: bytes,
      filename: pdf ? 'belge.pdf' : 'foto.jpg',
      contentType: pdf ? 'application/pdf' : 'image/jpeg',
      latitude: lat,
      longitude: lng,
      idempotencyKey: idempotencyKey,
      capturedAt: capturedAt,
    );
  }

  /// Kontrole gönderir. Önce gereksinimlere bakar; eksik varsa sunucunun
  /// kodlarıyla hata verir.
  ///
  /// [onRequirements] okunan gereksinimleri ekrana taşır: kimlik sayısı ya
  /// da zorunlu gözlem bu arada değiştiyse yuvalar ve sorular güncellenir.
  Future<DoaApplication> submit(
    DoaDraft d, {
    void Function(Map<String, dynamic> requirements)? onRequirements,
  }) async {
    final id = d.remoteId;
    if (id == null) {
      throw DoaApiException('DOA_APPLICATION_NOT_FOUND');
    }
    final req = await api.requirements(id);
    onRequirements?.call(req);
    final missing = [
      for (final v in DoaApi.maps(req['validationErrors']))
        if (v['fieldCode'] is String) v['fieldCode'] as String,
    ];
    if (missing.isNotEmpty) {
      throw DoaApiException(
        'DOA_REQUIREMENTS_MISSING',
        validationErrors: missing,
      );
    }
    final version = (req['dataVersion'] as num?)?.toInt() ?? d.dataVersion ?? 1;
    final keyed = d.keyedForSubmit(id, version);
    try {
      return doaFromServer(
        await api.submit(
          id,
          dataVersion: version,
          idempotencyKey: keyed.submitKey!,
        ),
      );
    } on DoaApiException catch (e) {
      throw DoaStepException(e, keyed);
    }
  }

  /// Düzeltme: işaretli belgeyi yükler; hepsi karşılandıysa yeniden gönderir.
  Future<DoaApplication> fix(
    DoaApplication app,
    DoaIssue issue,
    String path,
  ) async {
    final shipment = app.shipmentId;
    if (shipment == null) throw DoaApiException('DOA_APPLICATION_NOT_FOUND');
    final code = issue.evidenceCode ?? doaEvidenceCodes[issue.slot]!;
    // Anahtarlar gövdeden türer: ağ kopup aynı fotoğraf ya da aynı sürüm
    // yeniden gönderilirse sunucu ilk yanıtı döner, çift kayıt olmaz.
    await upload(
      shipmentId: shipment,
      requirementCode: code,
      path: path,
      idempotencyKey: 'doa-fix-${app.id}-$code-${path.hashCode}',
    );
    final fresh = await detail(app.id);
    if (fresh.issues.isEmpty && fresh.allowedActions.contains('SUBMIT')) {
      final version = fresh.dataVersion ?? 1;
      return doaFromServer(
        await api.submit(
          app.id,
          dataVersion: version,
          idempotencyKey: 'doa-resubmit-${app.id}-$version',
        ),
      );
    }
    return fresh;
  }
}

/// "+90 532 123 45 67" → "05321234567" (sunucu 0 ile 11 hane ister).
String doaPhone(String raw) {
  var d = raw.replaceAll(RegExp(r'\D'), '');
  if (d.startsWith('90') && d.length == 12) d = d.substring(2);
  if (d.length == 10) d = '0$d';
  return d;
}

/// Sunucu alan/kanıt kodu → kuryenin anlayacağı ad (eksik listesi için).
String doaFieldLabel(String code) => switch (code) {
  'legalTitle' => 'resmî unvan',
  'taxNumber' => 'vergi numarası',
  'signName' => 'tabela adı',
  'businessType' => 'işletme türü',
  'pointType' => 'merkez / şube',
  'branchName' => 'şube adı',
  'facilityCity' => 'il',
  'facilityDistrict' => 'ilçe',
  'facilityNeighborhood' => 'mahalle',
  'facilityAddress' => 'açık adres',
  'facilityLocation' => 'konum',
  'dbysContactName' => 'yetkili adı',
  'dbysContactPhone' => 'yetkili telefonu',
  'dbysContactEmail' => 'yetkili e-postası',
  'isSoleProprietor' => 'firma tipi',
  'stampMissingReason' => 'kaşe açıklaması',
  'identityCard' => 'yetkili kimliği',
  'employeeRange' => 'çalışan sayısı',
  'tableRange' => 'masa sayısı',
  'areaRange' => 'işletme alanı',
  _ =>
    doaSlotForCode(code) != null
        ? slotLabel(doaSlotForCode(code)!).toLowerCase()
        : code,
};

/// Eksik kodun hangi sihirbaz adımında düzeltileceği.
int doaStepForField(String code) {
  final slot = doaSlotForCode(code);
  if (slot != null) {
    return switch (slot) {
      DoaSlot.storefrontSign || DoaSlot.storefrontEntrance => 4,
      DoaSlot.ekB || DoaSlot.branchList => 6,
      _ => 5,
    };
  }
  return switch (code) {
    'isSoleProprietor' => 0,
    'facilityCity' ||
    'facilityDistrict' ||
    'facilityNeighborhood' ||
    'facilityAddress' ||
    'facilityLocation' => 2,
    'dbysContactName' || 'dbysContactPhone' || 'dbysContactEmail' => 3,
    'stampMissingReason' => 6,
    _ => 1,
  };
}
