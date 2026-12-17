import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../scan.dart';
import 'doa_models.dart';

/// İnternet bekleyen ziyaret ve varsa tabela fotoğrafı.
typedef DoaPendingVisit = ({
  String key,
  Map<String, Object?> body,
  Map<String, Object?>? photo,
});

/// DOA taslakları kurye kuyruğundan ayrı durur. Native'de tek JSON dosyası,
/// testte ve tarayıcıda bellek.
class DoaStore {
  DoaStore({this.memoryOnly = false});

  final bool memoryOnly;
  final List<DoaDraft> drafts = [];

  /// Gönderilemeyen başvurusuz ziyaretler (`POST courier-doa/visits`):
  /// anahtar ve gövde. İnternet gelince aynı anahtarla gönderilir.
  ///
  /// [photo] tabela fotoğrafıdır (1.20.0): `path`, `key`, `capturedAt`,
  /// `lat`, `lng` ve ziyaret kaydedildiyse `visitId`. Sıra hep aynı: önce
  /// ziyaret, `visit.id` gelince fotoğraf.
  final List<DoaPendingVisit> pendingVisits = [];
  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    if (memoryOnly || inWidgetTest || kIsWeb) return;
    try {
      final visits = await _visitsFile();
      if (await visits.exists()) {
        final raw = jsonDecode(await visits.readAsString());
        if (raw is List) {
          pendingVisits
            ..clear()
            ..addAll([
              for (final e in raw.whereType<Map>())
                if (e['key'] is String && e['body'] is Map)
                  (
                    key: e['key'] as String,
                    body: (e['body'] as Map).cast<String, Object?>(),
                    photo: e['photo'] is Map
                        ? (e['photo'] as Map).cast<String, Object?>()
                        : null,
                  ),
            ]);
        }
      }
    } catch (_) {}
    try {
      final file = await _file();
      if (!await file.exists()) return;
      final raw = jsonDecode(await file.readAsString());
      if (raw is! List) return;
      drafts
        ..clear()
        ..addAll(
          raw.whereType<Map>().map(
            (e) => _draftFromJson(e.cast<String, Object?>()),
          ),
        );
    } catch (_) {}
  }

  Future<void> save(DoaDraft draft) async {
    final i = drafts.indexWhere((d) => d.clientId == draft.clientId);
    if (i >= 0) {
      drafts[i] = draft;
    } else {
      drafts.add(draft);
    }
    await _flush();
  }

  Future<void> remove(String clientId) async {
    drafts.removeWhere((d) => d.clientId == clientId);
    await _flush();
  }

  Future<void> addPendingVisit(
    String key,
    Map<String, Object?> body, {
    Map<String, Object?>? photo,
  }) async {
    final i = pendingVisits.indexWhere((v) => v.key == key);
    final entry = (key: key, body: body, photo: photo);
    if (i >= 0) {
      pendingVisits[i] = entry;
    } else {
      pendingVisits.add(entry);
    }
    await _flushVisits();
  }

  /// Bekleyen fotoğrafı uygulama klasörüne kopyalar: kamera önbelleği
  /// temizlense de internet gelince yüklenebilsin. Kopyalanamazsa aynı yol.
  Future<String> keepVisitPhoto(String path) async {
    if (memoryOnly || inWidgetTest || kIsWeb) return path;
    try {
      final dir = Directory(
        '${(await getApplicationSupportDirectory()).path}/doa_visit_photos',
      );
      await dir.create(recursive: true);
      final name = path.split(Platform.pathSeparator).last;
      final copy = await File(path)
          .copy('${dir.path}/${DateTime.now().microsecondsSinceEpoch}_$name');
      return copy.path;
    } catch (_) {
      return path;
    }
  }

  /// Yüklenen ya da düşen fotoğrafın kopyasını siler.
  Future<void> dropVisitPhoto(String? path) async {
    if (path == null || memoryOnly || inWidgetTest || kIsWeb) return;
    if (!path.contains('doa_visit_photos')) return;
    try {
      await File(path).delete();
    } catch (_) {}
  }

  Future<void> removePendingVisit(String key) async {
    pendingVisits.removeWhere((v) => v.key == key);
    await _flushVisits();
  }

  Future<void> _flushVisits() async {
    if (memoryOnly || inWidgetTest || kIsWeb) return;
    try {
      final file = await _visitsFile();
      await file.writeAsString(
        jsonEncode([
          for (final v in pendingVisits)
            {'key': v.key, 'body': v.body, 'photo': ?v.photo},
        ]),
      );
    } catch (_) {}
  }

  Future<File> _visitsFile() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/doa_visits.json');
  }

  Future<void> _flush() async {
    if (memoryOnly || inWidgetTest || kIsWeb) return;
    try {
      final file = await _file();
      await file.writeAsString(jsonEncode(drafts.map(_draftToJson).toList()));
    } catch (_) {}
  }

  Future<File> _file() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/doa_drafts.json');
  }
}

Map<String, Object?> _draftToJson(DoaDraft d) => {
  'clientId': d.clientId,
  'firmType': d.firmType?.name,
  'businessType': d.businessType,
  'businessTypeCode': d.businessTypeCode,
  'cityId': d.cityId,
  'districtId': d.districtId,
  'neighborhoodId': d.neighborhoodId,
  'remoteId': d.remoteId,
  'shipmentId': d.shipmentId,
  'dataVersion': d.dataVersion,
  'signName': d.signName,
  'legalName': d.legalName,
  'taxIdType': d.taxIdType?.name,
  'taxId': d.taxId,
  'siteKind': d.siteKind?.name,
  'branchName': d.branchName,
  'city': d.city,
  'district': d.district,
  'neighborhood': d.neighborhood,
  'line': d.line,
  'postalCode': d.postalCode,
  'street': d.street,
  'door': d.door,
  'unit': d.unit,
  'lat': d.lat,
  'lng': d.lng,
  'locationSource': d.locationSource,
  'firstName': d.firstName,
  'lastName': d.lastName,
  'mobile': d.mobile,
  'workPhone': d.workPhone,
  'email': d.email,
  'files': {for (final e in d.files.entries) e.key.name: e.value.path},
  'extras': [for (final e in d.extras) e.path],
  'visitKey': d.visitKey,
  'visitFingerprint': d.visitFingerprint,
  'visitedAtIso': d.visitedAtIso,
  'appKey': d.appKey,
  'submitKey': d.submitKey,
  'submitFingerprint': d.submitFingerprint,
  'evidenceKeys': d.evidenceKeys,
  'evidenceFingerprints': d.evidenceFingerprints,
  'evidenceCapturedAt': d.evidenceCapturedAt,
  'identityMinCount': d.identityMinCount,
  'observations': d.observations,
  'requiredObservations': d.requiredObservations,
};

Map<String, String> _stringMap(Object? raw) {
  if (raw is! Map) return const {};
  return {
    for (final e in raw.entries)
      if (e.key is String && e.value is String)
        e.key as String: e.value as String,
  };
}

DoaDraft _draftFromJson(Map<String, Object?> json) {
  final files = <DoaSlot, DoaAsset>{};
  final rawFiles = json['files'];
  if (rawFiles is Map) {
    for (final entry in rawFiles.entries) {
      final slot = DoaSlot.values.where((s) => s.name == entry.key).firstOrNull;
      if (slot == null || entry.value is! String) continue;
      files[slot] = DoaAsset(path: entry.value as String);
    }
  }
  final extras = <DoaAsset>[];
  final rawExtras = json['extras'];
  if (rawExtras is List) {
    for (final item in rawExtras) {
      if (item is String) extras.add(DoaAsset(path: item));
    }
  }
  return DoaDraft(
    clientId: json['clientId'] as String?,
    firmType: DoaFirmType.values
        .where((v) => v.name == json['firmType'])
        .firstOrNull,
    businessType: json['businessType'] as String?,
    businessTypeCode: json['businessTypeCode'] as String?,
    cityId: (json['cityId'] as num?)?.toInt(),
    districtId: (json['districtId'] as num?)?.toInt(),
    neighborhoodId: (json['neighborhoodId'] as num?)?.toInt(),
    remoteId: json['remoteId'] as String?,
    shipmentId: json['shipmentId'] as String?,
    dataVersion: (json['dataVersion'] as num?)?.toInt(),
    signName: json['signName'] as String? ?? '',
    legalName: json['legalName'] as String? ?? '',
    taxIdType: DoaTaxIdType.values
        .where((v) => v.name == json['taxIdType'])
        .firstOrNull,
    taxId: json['taxId'] as String? ?? '',
    siteKind: DoaSiteKind.values
        .where((v) => v.name == json['siteKind'])
        .firstOrNull,
    branchName: json['branchName'] as String? ?? '',
    city: json['city'] as String? ?? '',
    district: json['district'] as String? ?? '',
    neighborhood: json['neighborhood'] as String? ?? '',
    line: json['line'] as String? ?? '',
    postalCode: json['postalCode'] as String? ?? '',
    street: json['street'] as String? ?? '',
    door: json['door'] as String? ?? '',
    unit: json['unit'] as String? ?? '',
    lat: (json['lat'] as num?)?.toDouble(),
    lng: (json['lng'] as num?)?.toDouble(),
    locationSource: json['locationSource'] as String?,
    firstName: json['firstName'] as String? ?? '',
    lastName: json['lastName'] as String? ?? '',
    mobile: json['mobile'] as String? ?? '',
    workPhone: json['workPhone'] as String? ?? '',
    email: json['email'] as String? ?? '',
    files: files,
    extras: extras,
    visitKey: json['visitKey'] as String?,
    visitFingerprint: json['visitFingerprint'] as String?,
    visitedAtIso: json['visitedAtIso'] as String?,
    appKey: json['appKey'] as String?,
    submitKey: json['submitKey'] as String?,
    submitFingerprint: json['submitFingerprint'] as String?,
    evidenceKeys: _stringMap(json['evidenceKeys']),
    evidenceFingerprints: _stringMap(json['evidenceFingerprints']),
    evidenceCapturedAt: _stringMap(json['evidenceCapturedAt']),
    identityMinCount: (json['identityMinCount'] as num?)?.toInt(),
    observations: _stringMap(json['observations']),
    requiredObservations: [
      for (final c in json['requiredObservations'] as List? ?? const [])
        if (c is String) c,
    ],
  );
}
