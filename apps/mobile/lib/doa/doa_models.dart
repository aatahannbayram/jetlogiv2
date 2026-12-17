import '../data/vault.dart';

enum DoaFirmType { sole, legal }

enum DoaSiteKind { headquarters, branch }

enum DoaTaxIdType { vkn, tckn }

enum DoaVisitKind { newRegistration, targetedFix }

enum DoaSlot {
  taxPlate,
  idCombined,

  /// Kimliğin arka yüzü. Yalnız sunucu `identityCard` için `minCount: 2`
  /// derse görünür; ön yüzle aynı `requirementCode` ile ayrı yüklenir.
  idBack,
  signatureCircular,
  tradeRegistry,
  activityCertificate,
  ekB,
  branchList,
  storefrontSign,
  storefrontEntrance,
  extra,
}

enum DoaStatus {
  draft,
  visitReceived,
  digitalReview,
  needsDocument,
  digitalApproved,
  agentCall,
  dbysInProgress,
  inReview,
  approved,
  physical5021,
  physical5022,
  physical5023,
  physical5024,
  physical5025,
  rejected,
  withdrawn,
}

enum DoaGroup { field, digital, application, physical }

class DoaAsset {
  const DoaAsset({required this.path, this.overrideReason, this.slot});

  final String path;
  final String? overrideReason;

  /// "Sayfa Ekle" sayfasının ait olduğu belge (aynı kodla yüklenir).
  final DoaSlot? slot;

  /// Sunucuda zaten var (canlı taslak yeniden açıldı).
  bool get isRemote => path.startsWith('remote://');

  DoaAsset copyWith({String? path, String? overrideReason}) => DoaAsset(
    path: path ?? this.path,
    overrideReason: overrideReason ?? this.overrideReason,
    slot: slot,
  );
}

class DoaIssue {
  const DoaIssue({
    required this.slot,
    required this.code,
    this.labelText,
    this.reasonText,
    this.evidenceCode,
  });

  final DoaSlot slot;
  final String code;

  /// Canlı: sunucunun belge adı (`correction.items[].label`).
  final String? labelText;

  /// Canlı: sunucunun gerekçesi (`correction.items[].reason`).
  final String? reasonText;

  /// Canlı: yüklemede kullanılacak `requirementCode` (ör. taxCertificate).
  final String? evidenceCode;

  /// Belge adı.
  String get title => labelText ?? slotLabel(slot);

  /// Gerekçe.
  String get label =>
      reasonText ??
      switch (code) {
        'unreadable' => 'Okunaksız',
        'missing_signature' => 'İmza eksik',
        'missing_file' => 'Dosya yok',
        'wrong_document' => 'Yanlış belge',
        'data_mismatch' => 'Bilgi uyuşmazlığı',
        _ => code,
      };
}

/// Canlı takip çizelgesi adımı (`timeline[]`).
class DoaStep {
  const DoaStep({
    required this.code,
    required this.label,
    required this.state,
    this.at,
  });

  final String code;
  final String label;

  /// DONE, CURRENT, ATTENTION, FAILED, PENDING.
  final String state;
  final DateTime? at;
}

class DoaMark {
  const DoaMark({required this.status, required this.at});

  final DoaStatus status;
  final DateTime at;
}

class DoaDraft {
  DoaDraft({
    String? clientId,
    this.firmType,
    this.businessType,
    this.businessTypeCode,
    this.signName = '',
    this.legalName = '',
    this.taxIdType,
    this.taxId = '',
    this.siteKind,
    this.branchName = '',
    this.city = '',
    this.district = '',
    this.neighborhood = '',
    this.line = '',
    this.postalCode = '',
    this.street = '',
    this.door = '',
    this.unit = '',
    this.lat,
    this.lng,
    this.locationSource,
    this.firstName = '',
    this.lastName = '',
    this.mobile = '',
    this.workPhone = '',
    this.email = '',
    Map<DoaSlot, DoaAsset>? files,
    List<DoaAsset>? extras,
    this.cityId,
    this.districtId,
    this.neighborhoodId,
    this.remoteId,
    this.shipmentId,
    this.dataVersion,
    this.visitKey,
    this.visitFingerprint,
    this.visitedAtIso,
    this.appKey,
    this.submitKey,
    this.submitFingerprint,
    Map<String, String>? evidenceKeys,
    Map<String, String>? evidenceFingerprints,
    Map<String, String>? evidenceCapturedAt,
    this.identityMinCount,
    Map<String, String>? observations,
    List<String>? requiredObservations,
  }) : clientId = clientId ?? Vault.newUuid(),
       files = files ?? {},
       extras = extras ?? [],
       observations = observations ?? const {},
       requiredObservations = requiredObservations ?? const [],
       evidenceKeys = evidenceKeys ?? const {},
       evidenceFingerprints = evidenceFingerprints ?? const {},
       evidenceCapturedAt = evidenceCapturedAt ?? const {};

  final String clientId;
  final DoaFirmType? firmType;
  final String? businessType;

  /// Katalog kodu (ör. RESTAURANT, KIOSK). Sunucuya her zaman kod gider.
  final String? businessTypeCode;
  final String signName;
  final String legalName;
  final DoaTaxIdType? taxIdType;
  final String taxId;
  final DoaSiteKind? siteKind;
  final String branchName;
  final String city;
  final String district;
  final String neighborhood;
  final String line;
  final String postalCode;
  final String street;
  final String door;
  final String unit;
  final double? lat;
  final double? lng;

  /// Konumun kaynağı: `GPS` (cihazdan okundu) ya da `MANUAL_PIN` (pin elle
  /// kaydırıldı). Konum yoksa null; sunucuya uydurma koordinat gitmez.
  final String? locationSource;
  final String firstName;
  final String lastName;
  final String mobile;
  final String workPhone;
  final String email;
  final Map<DoaSlot, DoaAsset> files;
  final List<DoaAsset> extras;

  /// Canlı: coğrafya kimlikleri (`geography/*`).
  final int? cityId;
  final int? districtId;
  final int? neighborhoodId;

  /// Canlı: sunucudaki taslak başvuru (`courier-doa/applications`).
  final String? remoteId;

  /// Canlı: fotoğrafların yüklendiği gönderi (`courier-tasks/{id}/evidence`).
  final String? shipmentId;

  /// Canlı: son okunan `dataVersion` (PATCH ve submit'te gider).
  final int? dataVersion;

  /// Ziyaret isteğinin anahtarı. Yalnız aynı gövdenin ağ/5xx denemesinde durur.
  final String? visitKey;
  final String? visitFingerprint;

  /// Anahtarla birlikte giden ziyaret saati. Yeniden denemede değişmez.
  final String? visitedAtIso;

  /// Başvuru isteğinin anahtarı. Ziyaret anahtarından ayrıdır.
  final String? appKey;
  final String? submitKey;
  final String? submitFingerprint;

  /// Kanıt yolu → anahtar, gövde izi ve dondurulmuş çekim zamanı.
  final Map<String, String> evidenceKeys;
  final Map<String, String> evidenceFingerprints;
  final Map<String, String> evidenceCapturedAt;

  /// Sunucunun bu başvuru için istediği kimlik fotoğrafı sayısı
  /// (`requirements.evidence[identityCard].minCount`). Bilinmiyorsa null:
  /// eski tek yuva kalır. Firma tipine bakılarak değiştirilmez.
  final int? identityMinCount;

  /// Gözlem cevapları (`observations` PATCH gövdesi): alan kodu → seçenek kodu.
  final Map<String, String> observations;

  /// `requirements.fields` içinde zorunlu gelen gözlem alanları. Liste boşsa
  /// soru sorulmaz.
  final List<String> requiredObservations;

  /// Kimlik ön ve arka yüz ayrı fotoğraf.
  bool get identityTwoSided => (identityMinCount ?? 0) >= 2;

  /// Bu başvuruda zorunlu evrak yuvaları. Kimlik sayısı sunucudan gelir.
  List<DoaSlot> get requiredDocSlots {
    final type = firmType;
    if (type == null) return const [];
    final base = requiredSlots(type);
    if (!identityTwoSided) return base;
    final out = <DoaSlot>[];
    for (final s in base) {
      out.add(s);
      if (s == DoaSlot.idCombined) out.add(DoaSlot.idBack);
    }
    if (!out.contains(DoaSlot.idCombined)) {
      out.addAll(const [DoaSlot.idCombined, DoaSlot.idBack]);
    }
    return out;
  }

  /// Zorunlu gözlem sorularının hepsi cevaplı.
  bool get observationsOk =>
      requiredObservations.every((c) => (observations[c] ?? '').isNotEmpty);

  static String visitFingerprintOf(DoaDraft d) {
    final point = switch (d.siteKind) {
      DoaSiteKind.branch => 'BRANCH',
      DoaSiteKind.headquarters => 'HEAD_OFFICE',
      null => '',
    };
    final branch = d.siteKind == DoaSiteKind.branch ? d.branchName.trim() : '';
    return [
      d.signName.trim(),
      d.businessTypeCode ?? '',
      d.taxId.replaceAll(RegExp(r'\D'), ''),
      point,
      branch,
      d.lat?.toString() ?? '',
      d.lng?.toString() ?? '',
    ].join('\u001f');
  }

  /// Gövde değiştiyse yeni ziyaret anahtarı. Aynı gövde aynı anahtarı korur.
  DoaDraft keyedForVisit() {
    final fp = visitFingerprintOf(this);
    if (visitKey != null && visitFingerprint == fp && visitedAtIso != null) {
      return this;
    }
    return copyWith(
      visitKey: Vault.newUuid(),
      visitFingerprint: fp,
      visitedAtIso: DateTime.now().toUtc().toIso8601String(),
      clearAppKey: true,
    );
  }

  DoaDraft keyedForApplication() {
    if (appKey != null && appKey!.isNotEmpty) return this;
    return copyWith(appKey: Vault.newUuid());
  }

  DoaDraft keyedForSubmit(String applicationId, int dataVersion) {
    final fp = '$applicationId:$dataVersion';
    if (submitKey != null && submitFingerprint == fp) return this;
    return copyWith(submitKey: Vault.newUuid(), submitFingerprint: fp);
  }

  DoaDraft keyedForEvidence({
    required String path,
    required String requirementCode,
    double? lat,
    double? lng,
  }) {
    final fp = '$requirementCode|$path|${lat ?? ''}|${lng ?? ''}';
    if (evidenceKeys[path] != null &&
        evidenceFingerprints[path] == fp &&
        evidenceCapturedAt[path] != null) {
      return this;
    }
    return copyWith(
      evidenceKeys: {...evidenceKeys, path: Vault.newUuid()},
      evidenceFingerprints: {...evidenceFingerprints, path: fp},
      evidenceCapturedAt: {
        ...evidenceCapturedAt,
        path: DateTime.now().toUtc().toIso8601String(),
      },
    );
  }

  DoaDraft withoutEvidenceKey(String path) {
    return copyWith(
      evidenceKeys: Map<String, String>.of(evidenceKeys)..remove(path),
      evidenceFingerprints: Map<String, String>.of(evidenceFingerprints)
        ..remove(path),
      evidenceCapturedAt: Map<String, String>.of(evidenceCapturedAt)
        ..remove(path),
    );
  }

  static const signLimit = 100;
  static const legalLimit = 250;

  /// Eski API: yalnız etiketler. Liste artık [doaDemoBusinessTypes] ya da
  /// sunucu kataloğundan (`courier-doa/config`) gelir.
  static List<String> get businessTypes => [
    for (final o in doaDemoBusinessTypes) o.label,
  ];

  DoaDraft copyWith({
    DoaFirmType? firmType,
    bool clearFirm = false,
    String? businessType,
    String? businessTypeCode,
    String? signName,
    String? legalName,
    DoaTaxIdType? taxIdType,
    bool clearTaxIdType = false,
    String? taxId,
    DoaSiteKind? siteKind,
    bool clearSite = false,
    String? branchName,
    String? city,
    String? district,
    String? neighborhood,
    String? line,
    String? postalCode,
    String? street,
    String? door,
    String? unit,
    double? lat,
    double? lng,
    String? locationSource,
    String? firstName,
    String? lastName,
    String? mobile,
    String? workPhone,
    String? email,
    Map<DoaSlot, DoaAsset>? files,
    List<DoaAsset>? extras,
    int? cityId,
    int? districtId,
    int? neighborhoodId,
    bool clearDistrict = false,
    bool clearNeighborhood = false,
    String? remoteId,
    String? shipmentId,
    int? dataVersion,
    bool newClientId = false,
    String? visitKey,
    bool clearVisitKey = false,
    String? visitFingerprint,
    String? visitedAtIso,
    String? appKey,
    bool clearAppKey = false,
    String? submitKey,
    String? submitFingerprint,
    bool clearSubmitKey = false,
    Map<String, String>? evidenceKeys,
    Map<String, String>? evidenceFingerprints,
    Map<String, String>? evidenceCapturedAt,
    int? identityMinCount,
    bool clearIdentityMinCount = false,
    Map<String, String>? observations,
    List<String>? requiredObservations,
  }) {
    return DoaDraft(
      clientId: newClientId ? null : clientId,
      firmType: clearFirm ? null : firmType ?? this.firmType,
      businessType: businessType ?? this.businessType,
      businessTypeCode: businessTypeCode ?? this.businessTypeCode,
      signName: signName ?? this.signName,
      legalName: legalName ?? this.legalName,
      taxIdType: clearTaxIdType ? null : taxIdType ?? this.taxIdType,
      taxId: taxId ?? this.taxId,
      siteKind: clearSite ? null : siteKind ?? this.siteKind,
      branchName: branchName ?? this.branchName,
      city: city ?? this.city,
      district: district ?? this.district,
      neighborhood: neighborhood ?? this.neighborhood,
      line: line ?? this.line,
      postalCode: postalCode ?? this.postalCode,
      street: street ?? this.street,
      door: door ?? this.door,
      unit: unit ?? this.unit,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      locationSource: locationSource ?? this.locationSource,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      mobile: mobile ?? this.mobile,
      workPhone: workPhone ?? this.workPhone,
      email: email ?? this.email,
      files: files ?? this.files,
      extras: extras ?? this.extras,
      cityId: cityId ?? this.cityId,
      districtId: clearDistrict ? null : districtId ?? this.districtId,
      neighborhoodId: clearDistrict || clearNeighborhood
          ? null
          : neighborhoodId ?? this.neighborhoodId,
      remoteId: newClientId ? null : remoteId ?? this.remoteId,
      shipmentId: newClientId ? null : shipmentId ?? this.shipmentId,
      dataVersion: newClientId ? null : dataVersion ?? this.dataVersion,
      visitKey: newClientId || clearVisitKey ? null : visitKey ?? this.visitKey,
      visitFingerprint: newClientId || clearVisitKey
          ? null
          : visitFingerprint ?? this.visitFingerprint,
      visitedAtIso: newClientId || clearVisitKey
          ? null
          : visitedAtIso ?? this.visitedAtIso,
      appKey: newClientId || clearAppKey ? null : appKey ?? this.appKey,
      submitKey: newClientId || clearSubmitKey
          ? null
          : submitKey ?? this.submitKey,
      submitFingerprint: newClientId || clearSubmitKey
          ? null
          : submitFingerprint ?? this.submitFingerprint,
      evidenceKeys: newClientId ? const {} : evidenceKeys ?? this.evidenceKeys,
      evidenceFingerprints: newClientId
          ? const {}
          : evidenceFingerprints ?? this.evidenceFingerprints,
      evidenceCapturedAt: newClientId
          ? const {}
          : evidenceCapturedAt ?? this.evidenceCapturedAt,
      identityMinCount: clearIdentityMinCount
          ? null
          : identityMinCount ?? this.identityMinCount,
      observations: observations ?? this.observations,
      requiredObservations: requiredObservations ?? this.requiredObservations,
    );
  }

  bool get firmOk => firmType != null;

  bool get taxIdOk {
    final tax = taxId.replaceAll(RegExp(r'\D'), '');
    return switch (taxIdType) {
      DoaTaxIdType.vkn => tax.length == 10,
      DoaTaxIdType.tckn => tax.length == 11,
      null => false,
    };
  }

  bool get businessOk {
    final branchOk =
        siteKind != DoaSiteKind.branch || branchName.trim().isNotEmpty;
    return businessType != null &&
        signName.trim().isNotEmpty &&
        signName.length <= signLimit &&
        legalName.trim().isNotEmpty &&
        legalName.length <= legalLimit &&
        taxIdOk &&
        siteKind != null &&
        branchOk &&
        observationsOk;
  }

  bool get addressOk =>
      city.trim().isNotEmpty &&
      district.trim().isNotEmpty &&
      neighborhood.trim().isNotEmpty &&
      line.trim().isNotEmpty &&
      hasLocation;

  /// Kaynağı bilinen konum. Eski taslaklardaki sabit nokta sayılmaz.
  bool get hasLocation => lat != null && lng != null && locationSource != null;

  bool get contactOk =>
      firstName.trim().isNotEmpty &&
      lastName.trim().isNotEmpty &&
      _digits(mobile).length >= 10 &&
      email.contains('@') &&
      email.contains('.');

  bool get photosOk =>
      files.containsKey(DoaSlot.storefrontSign) &&
      files.containsKey(DoaSlot.storefrontEntrance);

  bool get documentsOk {
    if (firmType == null) return false;
    return requiredDocSlots.every(files.containsKey);
  }

  bool get ekbOk => files.containsKey(DoaSlot.ekB);

  bool get canSubmit =>
      firmOk &&
      businessOk &&
      addressOk &&
      contactOk &&
      photosOk &&
      documentsOk &&
      ekbOk;

  List<({String title, bool ok, int step})> get checklist => [
    (title: 'Firma tipi', ok: firmOk, step: 0),
    (title: 'İşletme', ok: businessOk, step: 1),
    (title: 'Adres ve konum', ok: addressOk, step: 2),
    (title: 'Yetkili', ok: contactOk, step: 3),
    (title: 'Dış cephe', ok: photosOk, step: 4),
    (title: 'Evrak', ok: documentsOk, step: 5),
    (title: 'EK-B', ok: ekbOk, step: 6),
  ];
}

const doaServerFields = {
  'taxNumber',
  'legalTitle',
  'signName',
  'businessTypeCode',
  'pointTypeCode',
  'branchName',
  'cityId',
  'districtId',
  'neighborhoodId',
  'neighborhoodText',
  'addressLine',
  'latitude',
  'longitude',
  'firstName',
  'lastName',
  'phone',
  'email',
  'workPhone',
};

String doaFieldLeaf(String code) => code.split('.').last;

bool doaFieldIsInput(String code) =>
    doaServerFields.contains(doaFieldLeaf(code));

class DoaApplication {
  const DoaApplication({
    required this.id,
    required this.clientId,
    required this.number,
    required this.status,
    required this.form,
    this.visitKind = DoaVisitKind.newRegistration,
    this.issues = const [],
    this.marks = const [],
    this.receivedAtCenter,
    this.unreachableSmsSentAt,
    this.barcodePayload,
    this.statusText,
    this.timeline = const [],
    this.allowedActions = const [],
    this.rejectionReason,
    this.shipmentId,
    this.dataVersion,
    this.updatedAt,
    this.warnings = const [],
  });

  final String id;
  final String clientId;
  final String number;
  final DoaStatus status;
  final DoaDraft form;
  final DoaVisitKind visitKind;
  final List<DoaIssue> issues;
  final List<DoaMark> marks;
  final DateTime? receivedAtCenter;
  final DateTime? unreachableSmsSentAt;
  final String? barcodePayload;

  /// Canlı: sunucunun durum etiketi (`statusLabel`). Varsa bu gösterilir.
  final String? statusText;

  /// Canlı: takip çizelgesi. Boşsa yerel dört grup çizilir.
  final List<DoaStep> timeline;

  /// Canlı: EDIT, SUBMIT. Boşsa salt okunur.
  final List<String> allowedActions;
  final String? rejectionReason;

  /// Canlı: kanıt yükleme gönderisi.
  final String? shipmentId;
  final int? dataVersion;
  final DateTime? updatedAt;

  /// Canlı: kayıt başarılı ama dikkat (DOA_TAX_TITLE_MISMATCH vb.).
  final List<String> warnings;

  /// Sunucudan gelen kayıt mı?
  bool get remote => shipmentId != null;

  /// Nihai onay / 5021 öncesi evrak kuryede muhafazada.
  bool get custodyWithCourier =>
      !remote && statusIsOpen(status) && groupOf(status) != DoaGroup.physical;

  bool get commissionStarted =>
      receivedAtCenter != null || _commissionStatuses.contains(status);

  String get barcode => barcodePayload ?? number;

  String get place {
    final district = form.district.trim();
    final city = form.city.trim();
    if (district.isEmpty) return city;
    if (city.isEmpty) return district;
    return '$district / $city';
  }

  String get title {
    final sign = form.signName.trim();
    if (sign.isNotEmpty) return sign;
    return form.legalName.trim();
  }

  DoaApplication copyWith({
    DoaStatus? status,
    DoaDraft? form,
    DoaVisitKind? visitKind,
    List<DoaIssue>? issues,
    List<DoaMark>? marks,
    DateTime? receivedAtCenter,
    String? barcodePayload,
  }) {
    return DoaApplication(
      id: id,
      clientId: clientId,
      number: number,
      status: status ?? this.status,
      form: form ?? this.form,
      visitKind: visitKind ?? this.visitKind,
      issues: issues ?? this.issues,
      marks: marks ?? this.marks,
      receivedAtCenter: receivedAtCenter ?? this.receivedAtCenter,
      unreachableSmsSentAt: unreachableSmsSentAt,
      barcodePayload: barcodePayload ?? this.barcodePayload,
      statusText: statusText,
      timeline: timeline,
      allowedActions: allowedActions,
      rejectionReason: rejectionReason,
      shipmentId: shipmentId,
      dataVersion: dataVersion,
      updatedAt: updatedAt,
      warnings: warnings,
    );
  }
}

class DoaCounts {
  const DoaCounts({
    required this.active,
    required this.done,
    required this.returned,
    required this.pending,
  });

  final int active;
  final int done;
  final int returned;
  final int pending;
}

typedef DoaOption = ({String code, String label});

/// Demo kataloğu. Canlıda liste `courier-doa/config.businessTypes`'tan gelir;
/// ilk altısı sihirbazda hap olarak, gerisi "Diğer" listesinde görünür.
const doaDemoBusinessTypes = <DoaOption>[
  (code: 'RESTAURANT', label: 'Restoran'),
  (code: 'CAFE', label: 'Kafe'),
  (code: 'KIOSK', label: 'Büfe'),
  (code: 'FAST_FOOD', label: 'Fast Food'),
  (code: 'HOTEL', label: 'Otel'),
  (code: 'MARKET', label: 'Market'),
  (code: 'BAKKAL', label: 'Bakkal'),
  (code: 'PATISSERIE', label: 'Pastane'),
  (code: 'CAFETERIA', label: 'Kafeterya'),
  (code: 'TEA_GARDEN', label: 'Çay bahçesi'),
  (code: 'BAR_PUB', label: 'Bar / Pub'),
  (code: 'CANTEEN', label: 'Kantin'),
];

const doaStepTitles = [
  'Firma tipi',
  'İşletme',
  'Adres',
  'Yetkili',
  'Dış cephe',
  'Evrak',
  'EK-B',
  'Özet',
];

const _commissionStatuses = {
  DoaStatus.physical5022,
  DoaStatus.physical5023,
  DoaStatus.physical5024,
  DoaStatus.physical5025,
};

const _doneStatuses = {DoaStatus.physical5025};

const _closedStatuses = {
  DoaStatus.rejected,
  DoaStatus.withdrawn,
  DoaStatus.physical5025,
};

List<DoaSlot> requiredSlots(DoaFirmType type) => switch (type) {
  DoaFirmType.sole => [DoaSlot.taxPlate, DoaSlot.idCombined],
  DoaFirmType.legal => [
    DoaSlot.taxPlate,
    DoaSlot.signatureCircular,
    DoaSlot.tradeRegistry,
  ],
};

List<DoaSlot> optionalSlots(DoaFirmType type) => switch (type) {
  DoaFirmType.sole => [DoaSlot.extra],
  DoaFirmType.legal => [DoaSlot.activityCertificate, DoaSlot.extra],
};

String slotLabel(DoaSlot slot) => switch (slot) {
  DoaSlot.taxPlate => 'Vergi levhası',
  DoaSlot.idCombined => 'Kimlik, ön ve arka (tek kare)',
  DoaSlot.idBack => 'Kimlik arka yüzü',
  DoaSlot.signatureCircular => 'İmza sirküleri',
  DoaSlot.tradeRegistry => 'Ticaret sicil gazetesi',
  DoaSlot.activityCertificate => 'Faaliyet belgesi',
  DoaSlot.ekB => 'İmzalı EK-B',
  DoaSlot.branchList => 'Şube listesi',
  DoaSlot.storefrontSign => 'Tabela fotoğrafı',
  DoaSlot.storefrontEntrance => 'Giriş fotoğrafı',
  DoaSlot.extra => 'Ek evrak',
};

/// Ekrandaki evrak adı. Kimlik iki yüzse ön yuva "ön yüz" olur.
String doaSlotTitle(DoaSlot slot, DoaDraft d) =>
    slot == DoaSlot.idCombined && d.identityTwoSided
    ? 'Kimlik ön yüzü'
    : slotLabel(slot);

/// Ekrandaki ipucu, kimlik iki yüzse ona göre.
String doaSlotHint(DoaSlot slot, DoaDraft d) => !d.identityTwoSided
    ? slotHint(slot)
    : switch (slot) {
        DoaSlot.idCombined => 'Önce ön yüz. Kırpılmadan ve okunaklı olsun.',
        DoaSlot.idBack => 'Ön yüzden sonra ayrı fotoğraf olarak çek.',
        _ => slotHint(slot),
      };

/// DBYS ön kaydı bağlantısı (`config.dbysRegistration`).
typedef DoaDbysRegistration = ({String url, String openIn, List<String> steps});

/// Gözlem alanları: `observations` gövdesine yazılır. Hangilerinin
/// sorulacağını `requirements.fields`, seçenekleri `config.options` söyler.
const doaObservationFields = ['employeeRange', 'tableRange', 'areaRange'];

String doaObservationLabel(String code) => switch (code) {
  'employeeRange' => 'Çalışan sayısı',
  'tableRange' => 'Masa sayısı',
  'areaRange' => 'İşletme alanı',
  _ => code,
};

String slotHint(DoaSlot slot) => switch (slot) {
  DoaSlot.idCombined =>
    'Ön ve arka yüz aynı karede, kırpılmadan ve okunaklı olmalı.',
  DoaSlot.activityCertificate =>
    'Opsiyonel. Dijigoo dosyasında durur. DBYS faaliyet alanına yazılmaz.',
  DoaSlot.branchList => 'Opsiyonel.',
  DoaSlot.ekB => 'İmzalı iş birliği beyannamesi zorunludur.',
  _ => '',
};

String statusLabel(DoaStatus status) => switch (status) {
  DoaStatus.draft => 'Taslak',
  DoaStatus.visitReceived => 'Kayıt alındı',
  DoaStatus.digitalReview => 'Kontrol bekliyor',
  DoaStatus.needsDocument => 'İade / düzeltme',
  DoaStatus.digitalApproved => 'Dijital kontrol onaylandı',
  DoaStatus.agentCall => 'Agent araması',
  DoaStatus.dbysInProgress => 'DBYS sürecinde',
  DoaStatus.inReview => 'İnceleniyor',
  DoaStatus.approved => 'Onaylandı',
  DoaStatus.physical5021 => '5021 · Merkeze transfer bekliyor',
  DoaStatus.physical5022 => '5022 · Merkezde teslim alındı',
  DoaStatus.physical5023 => '5023 · Fiziki kontrol bekliyor',
  DoaStatus.physical5024 => '5024 · Evrak hazırlanıyor',
  DoaStatus.physical5025 => '5025 · Evrak REMPeople’a teslim edildi',
  DoaStatus.rejected => 'Reddedildi',
  DoaStatus.withdrawn => 'Vazgeçildi',
};

DoaGroup groupOf(DoaStatus status) => switch (status) {
  DoaStatus.draft || DoaStatus.visitReceived => DoaGroup.field,
  DoaStatus.digitalReview ||
  DoaStatus.needsDocument ||
  DoaStatus.digitalApproved => DoaGroup.digital,
  DoaStatus.physical5021 ||
  DoaStatus.physical5022 ||
  DoaStatus.physical5023 ||
  DoaStatus.physical5024 ||
  DoaStatus.physical5025 => DoaGroup.physical,
  _ => DoaGroup.application,
};

String groupTitle(DoaGroup group) => switch (group) {
  DoaGroup.field => 'Saha',
  DoaGroup.digital => 'Dijital kontrol',
  DoaGroup.application => 'Başvuru',
  DoaGroup.physical => 'Fiziksel form',
};

String groupDetail(DoaGroup group, DoaStatus status) {
  if (groupOf(status) != group) {
    if (group.index < groupOf(status).index) {
      return switch (group) {
        DoaGroup.field => 'Kayıt alındı',
        DoaGroup.digital => 'Kontrol tamam',
        DoaGroup.application => 'Başvuru ilerledi',
        DoaGroup.physical => '',
      };
    }
    return '';
  }
  return statusLabel(status);
}

bool statusIsOpen(DoaStatus status) => !_closedStatuses.contains(status);

bool statusIsDone(DoaStatus status) => _doneStatuses.contains(status);

bool sameBusiness(DoaDraft a, DoaDraft b) {
  final taxA = a.taxId.replaceAll(RegExp(r'\D'), '');
  final taxB = b.taxId.replaceAll(RegExp(r'\D'), '');
  if (taxA.isEmpty || taxA != taxB) return false;
  if (a.siteKind == DoaSiteKind.branch || b.siteKind == DoaSiteKind.branch) {
    return a.branchName.trim().toLowerCase() ==
        b.branchName.trim().toLowerCase();
  }
  return true;
}

String formatMobile(String raw) {
  final d = _digits(raw);
  final local = d.startsWith('90') && d.length >= 12 ? d.substring(2) : d;
  final body = local.startsWith('0') ? local.substring(1) : local;
  if (body.length < 10) return raw.trim();
  final n = body.substring(0, 10);
  return '(0${n.substring(0, 3)}) ${n.substring(3, 6)} ${n.substring(6, 8)} ${n.substring(8)}';
}

String _digits(String raw) => raw.replaceAll(RegExp(r'\D'), '');

/// Ziyaret sonucu (`config.options.visitResult`, 1.20.0).
typedef DoaVisitResult = ({
  String code,
  String label,
  bool requiresReason,
  bool requiresPhoto,
});

/// Üyelik yapılamama nedeni (`config.options.visitReason`, 1.20.0).
/// Kilit (`lockType`, `lockDays`) panel bilgisidir, sahada engellemez.
typedef DoaVisitReason = ({
  String code,
  String label,
  bool requiresRevisit,
  bool requiresNote,
  bool requiresPhoto,
  String lockType,
  int? lockDays,
});

/// Ziyaret geçmişi satırı (`GET courier-doa/visits`, `DoaVisit`).
class DoaVisitRecord {
  const DoaVisitRecord({
    required this.id,
    required this.signName,
    required this.visitedAt,
    this.resultCode,
    this.resultLabel,
    this.reasonCode,
    this.reasonLabel,
    this.note,
    this.revisitAt,
    this.photoCount = 0,
    this.photoRequired = false,
    this.photoMissing = false,
  });

  factory DoaVisitRecord.fromJson(Map<String, dynamic> j) {
    String? text(String k) {
      final v = j[k];
      return v is String && v.trim().isNotEmpty ? v.trim() : null;
    }

    return DoaVisitRecord(
      id: '${j['id'] ?? ''}',
      signName: text('signName') ?? '',
      visitedAt: DateTime.tryParse('${j['visitedAt']}')?.toLocal(),
      resultCode: text('resultCode') ?? text('outcomeCode'),
      resultLabel: text('resultLabel') ?? text('outcomeLabel'),
      reasonCode: text('reasonCode'),
      reasonLabel: text('reasonLabel'),
      note: text('note'),
      revisitAt: DateTime.tryParse('${j['revisitAt']}')?.toLocal(),
      photoCount: (j['photoCount'] as num?)?.toInt() ?? 0,
      photoRequired: j['photoRequired'] == true,
      photoMissing: j['photoMissing'] == true,
    );
  }

  final String id;
  final String signName;
  final DateTime? visitedAt;
  final String? resultCode;
  final String? resultLabel;
  final String? reasonCode;
  final String? reasonLabel;
  final String? note;
  final DateTime? revisitAt;
  final int photoCount;
  final bool photoRequired;
  final bool photoMissing;

  /// Sunucu ziyaretten sonraki 7 gün fotoğraf kabul eder.
  bool get photoWindowOpen =>
      visitedAt == null ||
      DateTime.now().difference(visitedAt!) < const Duration(days: 7);
}
