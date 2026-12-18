import 'package:dio/dio.dart';

import '../data/vault.dart';

/// DOA Üyelik Başvurusu servisleri (Ruken, `courier-guide.html#doa`,
/// API Referansı → 15). Kurye oturumunun Dio'sunu paylaşır: aynı giriş,
/// token ve hata biçimi. `baseUrl` `.../api/public/v1`.
///
/// Akış: config → locations/nearby → visits → applications → PATCH (her
/// adım) → courier-tasks/{shipmentId}/evidence (her fotoğraf) →
/// requirements → submit. Takip: applications/{id}, corrections.
class DoaApi {
  DoaApi(this.dio);

  final Dio dio;

  static const root = '/courier-doa';

  Future<T> _run<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      throw DoaApiException.from(e);
    }
  }

  Map<String, dynamic> _data(Response<dynamic> res) {
    final body = res.data;
    if (body is Map && body['data'] is Map) {
      return Map<String, dynamic>.from(body['data'] as Map);
    }
    return const {};
  }

  Map<String, dynamic> _app(Response<dynamic> res) {
    final data = _data(res);
    final app = data['application'];
    final out = app is Map
        ? Map<String, dynamic>.from(app)
        : <String, dynamic>{};
    // PATCH yanıtında uyarılar üst seviyede de gelebilir.
    if (out['warnings'] == null && data['warnings'] is List) {
      out['warnings'] = data['warnings'];
    }
    return out;
  }

  static List<Map<String, dynamic>> maps(Object? raw) => [
    if (raw is List)
      for (final row in raw)
        if (row is Map) Map<String, dynamic>.from(row),
  ];

  /// Katalog ve yetki. `403 DOA_NOT_ENABLED` → DOA menüsü gizlenir.
  Future<Map<String, dynamic>> config() =>
      _run(() async => _data(await dio.get<dynamic>('$root/config')));

  /// Aynı işletme kayıtlı mı (uyarı amaçlı; en çok 20 aday).
  Future<List<Map<String, dynamic>>> nearby({
    required double latitude,
    required double longitude,
    String? signName,
    String? taxNumber,
  }) => _run(() async {
    final res = await dio.post<dynamic>(
      '$root/locations/nearby',
      data: {
        'latitude': latitude,
        'longitude': longitude,
        if (signName != null && signName.trim().isNotEmpty)
          'signName': signName.trim(),
        if (taxNumber != null && taxNumber.isNotEmpty) 'taxNumber': taxNumber,
      },
    );
    return maps(_data(res)['items']);
  });

  /// Ziyaret. Başvuru yalnız `outcomeCode=APPLICATION` ziyaretinden açılır.
  Future<Map<String, dynamic>> createVisit(
    Map<String, Object?> body, {
    required String idempotencyKey,
  }) => _run(() async {
    final res = await dio.post<dynamic>(
      '$root/visits',
      data: body,
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    final visit = _data(res)['visit'];
    return visit is Map ? Map<String, dynamic>.from(visit) : const {};
  });

  /// Ziyaretlerim (yeni → eski, 30'ar). 1.20.0 ile neden ve fotoğraf
  /// durumu: `reasonLabel`, `photoCount`, `photoRequired`, `photoMissing`.
  Future<({List<Map<String, dynamic>> items, String? next})> visits({
    String? cursor,
  }) => _run(() async {
    final res = await dio.get<dynamic>(
      '$root/visits',
      queryParameters: {'cursor': ?cursor, 'locale': 'tr'},
    );
    final data = _data(res);
    return (items: maps(data['items']), next: data['nextCursor'] as String?);
  });

  /// Tabela fotoğrafı (1.20.0). Ziyaret kaydından sonra, dönen `visit.id`
  /// ile. Aynı anahtar aynı fotoğrafı döndürür (ilk 201, tekrar 200).
  /// Yanıttaki güncel ziyaret döner (yoksa boş).
  Future<Map<String, dynamic>> uploadVisitPhoto({
    required String visitId,
    required List<int> bytes,
    required String filename,
    required String contentType,
    required String idempotencyKey,
    DateTime? capturedAt,
    double? latitude,
    double? longitude,
  }) => _run(() async {
    final form = FormData.fromMap({
      'kindCode': 'SIGNBOARD',
      'capturedAt': ?capturedAt?.toUtc().toIso8601String(),
      if (latitude != null && longitude != null) ...{
        'latitude': latitude,
        'longitude': longitude,
      },
      'file': MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: DioMediaType.parse(contentType),
      ),
    });
    final res = await dio.post<dynamic>(
      '$root/visits/$visitId/photos',
      data: form,
      queryParameters: {'locale': 'tr'},
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    final visit = _data(res)['visit'];
    return visit is Map ? Map<String, dynamic>.from(visit) : const {};
  });

  /// Vergi numarasıyla açık başvuru var mı. Kayıt yoksa null.
  /// Yanıt: `hasOpenApplication`, `myApplicationId` (yalnız başvuru bizimse).
  Future<({String? applicationId, bool isMine, String? message})?>
  lookupApplication({
    required String taxNumber,
    String? taxNumberType,
    String? pointTypeCode,
    String? branchName,
  }) => _run(() async {
    final res = await dio.post<dynamic>(
      '$root/applications/lookup',
      data: {
        'taxNumber': taxNumber,
        'taxNumberType': ?taxNumberType,
        if (pointTypeCode != null && pointTypeCode.isNotEmpty)
          'pointTypeCode': pointTypeCode,
        if (branchName != null && branchName.trim().isNotEmpty)
          'branchName': branchName.trim(),
      },
    );
    return openApplicationFrom(_data(res));
  });

  /// Ziyaretten taslak başvuru. Yanıtta `id`, `shipmentId`, `dataVersion`.
  /// Anahtar ziyaret anahtarından ayrıdır.
  Future<Map<String, dynamic>> createApplication({
    required String visitId,
    required String idempotencyKey,
  }) => _run(() async {
    final res = await dio.post<dynamic>(
      '$root/applications',
      data: {'visitId': visitId},
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    return _app(res);
  });

  /// Başvurularım (yeni → eski, 30'ar). `stage`: DRAFT, SUBMITTED,
  /// CORRECTION, CLOSED.
  Future<({List<Map<String, dynamic>> items, String? next})> applications({
    String? stage,
    String? cursor,
  }) => _run(() async {
    final res = await dio.get<dynamic>(
      '$root/applications',
      queryParameters: {'stage': ?stage, 'cursor': ?cursor, 'locale': 'tr'},
    );
    final data = _data(res);
    return (items: maps(data['items']), next: data['nextCursor'] as String?);
  });

  Future<Map<String, dynamic>> application(String id) => _run(
    () async => _app(
      await dio.get<dynamic>(
        '$root/applications/$id',
        queryParameters: {'locale': 'tr'},
      ),
    ),
  );

  /// Bir adımın alanları. `dataVersion` son okunan sürüm.
  Future<Map<String, dynamic>> patch(String id, Map<String, Object?> body) =>
      _run(
        () async => _app(
          await dio.patch<dynamic>('$root/applications/$id', data: body),
        ),
      );

  Future<Map<String, dynamic>> requirements(String id) => _run(
    () async => _data(
      await dio.get<dynamic>(
        '$root/applications/$id/requirements',
        queryParameters: {'locale': 'tr'},
      ),
    ),
  );

  /// Kontrole gönder. Hata yanıtı da anahtara yazılır: eksik giderilince
  /// yeni anahtar kullanılır.
  Future<Map<String, dynamic>> submit(
    String id, {
    required int dataVersion,
    String? idempotencyKey,
  }) => _run(() async {
    final res = await dio.post<dynamic>(
      '$root/applications/$id/submit',
      data: {'dataVersion': dataVersion},
      options: Options(
        headers: {'Idempotency-Key': idempotencyKey ?? Vault.newUuid()},
      ),
    );
    return _app(res);
  });

  /// Açık düzeltme talepleri (ana sayfa rozeti ve 12. ekran).
  Future<List<Map<String, dynamic>>> corrections() => _run(
    () async => maps(
      _data(
        await dio.get<dynamic>(
          '$root/corrections',
          queryParameters: {'locale': 'tr'},
        ),
      )['items'],
    ),
  );

  /// Coğrafya listesi, DOA hizmet bölgesine göre süzülmüş. `product`:
  /// HORECA türleri `DOA`, MİN türleri `DOA_MIN`.
  Future<List<({int id, String name})>> _places(
    String path, {
    required String product,
  }) => _run(() async {
    final res = await dio.get<dynamic>(
      path,
      queryParameters: {'product': product},
    );
    final body = res.data;
    final raw = body is Map ? body['data'] : null;
    final rows = raw is Map ? (raw['items'] ?? raw['data']) : raw;
    return [
      for (final row in maps(rows))
        if (row['id'] is num)
          (id: (row['id'] as num).toInt(), name: '${row['name'] ?? ''}'),
    ]..sort((a, b) => a.name.compareTo(b.name));
  });

  Future<List<({int id, String name})>> cities({String product = 'DOA'}) =>
      _places('/geography/cities', product: product);

  Future<List<({int id, String name})>> districts(
    int cityId, {
    String product = 'DOA',
  }) => _places('/geography/cities/$cityId/districts', product: product);

  Future<List<({int id, String name})>> neighborhoods(
    int districtId, {
    String product = 'DOA',
  }) => _places(
    '/geography/districts/$districtId/neighborhoods',
    product: product,
  );

  /// Fotoğraf / belge: kurye kanıt ucu, `evidenceType=PHOTO` +
  /// `requirementCode`. "Sayfa Ekle" aynı kodla ayrı yüklenir.
  Future<String?> uploadEvidence({
    required String shipmentId,
    required String requirementCode,
    required List<int> bytes,
    required String filename,
    String contentType = 'image/jpeg',
    double? latitude,
    double? longitude,
    DateTime? capturedAt,
    String? idempotencyKey,
  }) => _run(() async {
    final key = idempotencyKey ?? Vault.newUuid();
    final form = FormData.fromMap({
      'evidenceType': 'PHOTO',
      'requirementCode': requirementCode,
      'idempotencyKey': key,
      if (latitude != null && longitude != null) ...{
        'latitude': latitude,
        'longitude': longitude,
      },
      'capturedAt': (capturedAt ?? DateTime.now()).toUtc().toIso8601String(),
      'file': MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: DioMediaType.parse(contentType),
      ),
    });
    final res = await dio.post<dynamic>(
      '/courier-tasks/$shipmentId/evidence',
      data: form,
      options: Options(headers: {'Idempotency-Key': key}),
    );
    final data = _data(res);
    final evidence = data['evidence'];
    return (evidence is Map ? evidence['id'] as String? : null) ??
        data['evidenceId'] as String? ??
        data['id'] as String?;
  });
}

/// DOA hata yanıtı: `error.code` ve DOA'ya özgü ayrıntılar.
/// Lookup gövdesinden açık başvuru. Kayıt yoksa null.
({String? applicationId, bool isMine, String? message})? openApplicationFrom(
  Map<String, dynamic> data,
) {
  // Sözleşmedeki biçim (1.10.0): {hasOpenApplication, myApplicationId}.
  if (data.containsKey('hasOpenApplication')) {
    if (data['hasOpenApplication'] != true) return null;
    final mine = data['myApplicationId'];
    final id = mine is String && mine.isNotEmpty ? mine : null;
    return (
      applicationId: id,
      isMine: id != null,
      message: id != null
          ? null
          : 'Bu vergi numarası ve şube için başka bir kuryenin açık '
                'başvurusu var. Numarayı ve merkez/şube seçimini kontrol et.',
    );
  }
  final nested = data['application'];
  if (nested is Map) {
    final id = nested['id'] as String?;
    if (id == null || id.isEmpty) return null;
    final text = data['message'] ?? nested['message'];
    return (
      applicationId: id,
      isMine: data['isMine'] == true || nested['isMine'] == true,
      message: text is String ? text : null,
    );
  }
  final id = data['applicationId'] as String?;
  if (id == null || id.isEmpty) return null;
  final text = data['message'];
  return (
    applicationId: id,
    isMine: data['isMine'] == true,
    message: text is String ? text : null,
  );
}

class DoaApiException implements Exception {
  DoaApiException(
    this.code, {
    this.statusCode,
    this.fieldCode,
    this.applicationId,
    this.dataVersion,
    this.validationErrors = const [],
    this.serverMessage,
    this.isMine,
    this.previousErrorCode,
    this.previousErrorMessage,
    this.duplicateOf,
  });

  factory DoaApiException.from(DioException e) {
    final body = e.response?.data;
    final error = body is Map && body['error'] is Map
        ? body['error'] as Map
        : const {};
    final previous = error['previousError'];
    final previousMap = previous is Map ? previous : const {};
    final isMine = error['isMine'] == true || previousMap['isMine'] == true
        ? true
        : error['isMine'] == false || previousMap['isMine'] == false
        ? false
        : null;
    return DoaApiException(
      '${error['code'] ?? (body is Map ? body['code'] : null) ?? (e.response == null ? 'NETWORK' : 'DOA_REQUEST_FAILED')}',
      statusCode: e.response?.statusCode,
      fieldCode:
          error['fieldCode'] as String? ?? previousMap['fieldCode'] as String?,
      applicationId:
          error['applicationId'] as String? ??
          previousMap['applicationId'] as String?,
      dataVersion: (error['dataVersion'] as num?)?.toInt(),
      validationErrors: [
        for (final v in DoaApi.maps(error['validationErrors']))
          if (v['fieldCode'] is String) v['fieldCode'] as String,
      ],
      serverMessage: error['message'] as String?,
      isMine: isMine,
      previousErrorCode:
          error['previousErrorCode'] as String? ??
          previousMap['code'] as String?,
      previousErrorMessage:
          error['previousErrorMessage'] as String? ??
          previousMap['message'] as String?,
      duplicateOf:
          error['duplicateOf'] as String? ??
          previousMap['duplicateOf'] as String?,
    );
  }

  final String code;
  final int? statusCode;
  final String? fieldCode;
  final String? applicationId;
  final int? dataVersion;

  /// `DOA_REQUIREMENTS_MISSING` ile gelen eksik alan/kanıt kodları.
  final List<String> validationErrors;
  final String? serverMessage;

  /// `DOA_OPEN_APPLICATION_EXISTS`: kayıt bu kuryenin mi.
  final bool? isMine;
  final String? previousErrorCode;
  final String? previousErrorMessage;

  /// Açık başvuru neyle çakıştı: `LOCATION` ya da `TAX_AND_BRANCH`.
  final String? duplicateOf;

  bool get notEnabled => code == 'DOA_NOT_ENABLED' || statusCode == 403;

  /// Ağ kopması ve 5xx: aynı gövde aynı anahtarla yeniden denenebilir.
  bool get retryable => statusCode == null || statusCode! >= 500;

  bool get openApplication =>
      code == 'DOA_OPEN_APPLICATION_EXISTS' ||
      previousErrorCode == 'DOA_OPEN_APPLICATION_EXISTS';

  /// Kuryenin göreceği cümle. Sunucu `error.message` gönderdiyse o basılır.
  String get message {
    final previous = previousErrorMessage?.trim();
    if (code == 'IDEMPOTENCY_KEY_REUSED' &&
        previous != null &&
        previous.isNotEmpty) {
      return previous;
    }
    final server = serverMessage?.trim();
    if (openApplication && isMine != true) {
      if (server != null && server.isNotEmpty) return server;
      return switch (duplicateOf) {
        'LOCATION' =>
          'Bu konumda başka bir kuryenin açık başvurusu var. Aynı işletmeyse '
              'yeni kayıt açma.',
        _ =>
          'Bu vergi numarası ve şube için başka bir kuryenin açık başvurusu '
              'var. Numarayı ve merkez/şube seçimini kontrol et.',
      };
    }
    // 5xx'te sunucu metni teknik olabilir; kuryeye sabit Türkçe cümle.
    if ((statusCode ?? 0) >= 500) {
      return 'Sunucu şu an yanıt vermiyor. Biraz sonra tekrar dene.';
    }
    if (server != null && server.isNotEmpty && code != 'NETWORK') {
      return server;
    }
    return switch (code) {
      'NETWORK' => 'Bağlantı yok. İnternet gelince tekrar dene.',
      'DOA_NOT_ENABLED' => 'Bu hesapta DOA açık değil.',
      'DOA_OPEN_APPLICATION_EXISTS' => 'Bu işletmede açık bir başvuru var.',
      'DOA_VERSION_CONFLICT' =>
        'Başvuru başka bir yerde değişmiş. Güncel hali yüklendi, tekrar dene.',
      'DOA_FIELD_INVALID' => 'Bir alan hatalı.',
      'DOA_TCKN_NOT_ACCEPTED_YET' =>
        'Vergi levhasındaki 10 haneli vergi numarasını gir.',
      'DOA_APPLICATION_LOCKED' => 'Başvuru gönderilmiş, artık değiştirilemez.',
      'DOA_REQUIREMENTS_MISSING' => 'Eksik bilgi ya da belge var.',
      'DOA_CORRECTION_SCOPE' => 'Bu belge düzeltme talebinde yok.',
      'DOA_CORRECTION_PENDING' =>
        'Düzeltme istenen belgelerin hepsi yüklenmedi.',
      'DOA_APPLICATION_NOT_FOUND' => 'Başvuru bulunamadı.',
      'IDEMPOTENCY_KEY_REUSED' =>
        'Bu işlem daha önce farklı bir içerikle gönderildi.',
      'FILE_TOO_LARGE' => 'Dosya çok büyük. Tekrar çek.',
      'FILE_EMPTY' => 'Fotoğraf okunamadı. Yeniden çek.',
      'FILE_TYPE_NOT_ALLOWED' =>
        'Bu dosya türü yüklenemez. Kamerayla yeniden çek.',
      'DOA_VISIT_NOT_FOUND' => 'Ziyaret bulunamadı.',
      'DOA_VISIT_PHOTO_LIMIT' => 'Bu ziyarete en fazla 5 fotoğraf eklenebilir.',
      'DOA_VISIT_PHOTO_WINDOW_CLOSED' =>
        'Ziyaretin üzerinden 7 gün geçti, fotoğraf eklenemez.',
      'REQUIREMENT_CODE_INVALID' => 'Bu belge türü bu başvuruda istenmiyor.',
      _ => 'İşlem tamamlanamadı ($code).',
    };
  }

  @override
  String toString() => 'DoaApiException($code, $statusCode)';
}
