import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/vault.dart';
import '../locate.dart';
import '../session.dart';
import 'doa_api.dart';
import 'doa_live.dart';
import 'doa_models.dart';
import 'doa_repository.dart';

/// Canlı oturum DOA yetkiliyse ([SessionController.doaLive]) servislere
/// bağlanır; değilse yerel demo kayıtlarıyla çalışır.
final doaProvider = ChangeNotifierProvider<DoaController>((ref) {
  final live = ref.watch(sessionProvider.select((s) => s.doaLive));
  final session = ref.read(sessionProvider);
  final panel = session.panel;
  return DoaController(
    live: live && panel != null ? DoaLive(DoaApi(panel.dio)) : null,
    config: session.doaConfig,
  );
});

class DoaController extends ChangeNotifier {
  DoaController({
    DoaRepository? repository,
    this.live,
    Map<String, dynamic>? config,
  }) : _repo = repository ?? DoaRepository() {
    final types = DoaLive.businessTypes(config);
    if (types.isNotEmpty) businessTypes = types;
    businessTypeCategories = DoaLive.businessTypeCategories(config);
    visitOutcomes = DoaLive.visitOutcomes(config);
    visitResults = DoaLive.visitResults(config);
    visitReasons = DoaLive.visitReasons(config);
    observationOptions = DoaLive.observationOptions(config);
    dbys = DoaLive.dbysRegistration(config);
    unawaited(refresh());
  }

  final DoaRepository _repo;

  /// Canlı servis. Null ise demo.
  final DoaLive? live;
  Timer? _saveTimer;
  DoaDraft? draft;
  String? notice;
  bool ready = false;

  /// Ağ işlemi sürüyor (sihirbaz düğmesi döner).
  bool busy = false;

  /// Son hata, kuryenin anlayacağı dille. Ekran gösterince [takeError].
  String? lastError;

  /// Sunucu `fieldCode` ile gelen uyarı. Ekran bunu alanın altında basar.
  String? fieldErrorCode;
  String? fieldErrorText;

  /// `isMine` açık başvuru. Sihirbaz bu kimlikle takip ekranına gider.
  String? openApplicationId;

  String _lookupStamp = '';
  int _lookupGen = 0;

  /// Sunucunun uyarıları (kayıt başarılı): ör. unvan vergi levhasıyla uyuşmuyor.
  List<String> warnings = const [];

  /// Yakında açık başvurusu olan kayıtlı işletmeler (uyarı, engel değil).
  List<({String signName, int? distanceMeters, bool mine})> nearbyOpen =
      const [];

  /// Kontrole gönderimde sunucunun saydığı eksikler (alan / belge kodu).
  List<String> missingFields = const [];

  /// Yüklenemeyen fotoğraflar: Devam Et'te yeniden denenir.
  final List<({DoaSlot slot, String path})> _failedUploads = [];
  int _uploading = 0;

  List<DoaApplication> _remote = const [];

  /// İşletme türleri: canlıda sunucu kataloğu, demoda sabit liste.
  List<DoaOption> businessTypes = doaDemoBusinessTypes;

  /// Tür kodu → `MIN` / `HORECA` (config). Yalnız coğrafya listesi için.
  Map<String, String> businessTypeCategories = const {};

  /// İl / ilçe / mahalle listesinin ürünü: MİN türlerinde `DOA_MIN`
  /// (daha dar bölge), diğerlerinde `DOA`.
  String geoProductFor(DoaDraft? d) =>
      businessTypeCategories[d?.businessTypeCode] == 'MIN' ? 'DOA_MIN' : 'DOA';

  String get geoProduct => geoProductFor(draft);

  /// Tür MİN'e çevrilince süren ilçe denetimi. Test bunu bekler.
  Future<void> pendingAreaCheck = Future<void>.value();

  /// Gözlem sorularının seçenekleri (`config.options`).
  Map<String, List<DoaOption>> observationOptions = const {};

  /// DBYS ön kaydı. Null ise düğme yok.
  DoaDbysRegistration? dbys;

  /// Sürmekte olan fotoğraf yüklemeleri (yol → sonuç). Arka yüz ön yüzü bekler.
  final Map<String, Future<bool>> _inflight = {};

  bool get isLive => live != null;
  bool get uploading => _uploading > 0;
  int get failedUploads => _failedUploads.length;

  DoaRepository get repository => _repo;

  DoaCounts get counts {
    if (!isLive) return _repo.counts();
    return DoaCounts(
      active: _remote
          .where(
            (a) =>
                statusIsOpen(a.status) &&
                a.status != DoaStatus.needsDocument &&
                a.status != DoaStatus.draft,
          )
          .length,
      done: _remote.where((a) => a.status == DoaStatus.approved).length,
      returned: _remote
          .where((a) => a.status == DoaStatus.needsDocument)
          .length,
      pending: _repo.store.drafts.length,
    );
  }

  List<DoaApplication> get visits {
    if (!isLive) return _repo.visits;
    final list = List<DoaApplication>.of(_remote);
    list.sort((a, b) {
      final ar = a.status == DoaStatus.needsDocument ? 0 : 1;
      final br = b.status == DoaStatus.needsDocument ? 0 : 1;
      if (ar != br) return ar.compareTo(br);
      final ta = a.updatedAt ?? DateTime(2000);
      final tb = b.updatedAt ?? DateTime(2000);
      return tb.compareTo(ta);
    });
    return list;
  }

  List<DoaDraft> get drafts => List.unmodifiable(_repo.store.drafts);

  String? takeError() {
    final e = lastError;
    lastError = null;
    return e;
  }

  String? takeOpenApplication() {
    final id = openApplicationId;
    openApplicationId = null;
    return id;
  }

  Future<void> refresh() async {
    await _repo.load();
    final l = live;
    if (l != null) {
      unawaited(flushPendingVisits());
      unawaited(loadVisitHistory());
      try {
        _remote = await l.list();
      } on DoaApiException catch (e) {
        lastError = e.message;
      } catch (_) {
        lastError = 'Başvurular yüklenemedi.';
      }
    }
    ready = true;
    notifyListeners();
  }

  /// Takip ekranı açılınca güncel detay (zaman çizelgesi, düzeltme).
  Future<void> loadDetail(String id) async {
    final l = live;
    if (l == null) return;
    try {
      final fresh = await l.detail(id);
      _remote = [
        for (final a in _remote) a.id == id ? fresh : a,
        if (!_remote.any((a) => a.id == id)) fresh,
      ];
      notifyListeners();
    } on DoaApiException catch (e) {
      lastError = e.message;
      notifyListeners();
    }
  }

  /// Başvurusuz ziyaret sonuçları (İstemiyor, Kapalı, Yetkili yok).
  List<DoaOption> visitOutcomes = DoaLive.visitOutcomes(null);

  /// İnternet bekleyen ziyaret sayısı (ana sayfada gösterilir).
  int get pendingVisitCount => _repo.store.pendingVisits.length;

  /// Sunucu ziyaret saatini en fazla 48 saat geri kabul eder.
  static const _visitMaxAge = Duration(hours: 47);

  /// Başvuru almadan ziyareti kaydeder. İnternet yoksa ya da sunucu geçici
  /// hata verirse ziyaret aynı anahtar ve saatle bekletilir; true döner.
  /// Kuryeye gösterilecek sonuç [notice] içindedir.
  Future<bool> recordVisit({required String outcomeCode, String? note}) async {
    final d = draft;
    if (d == null || d.signName.trim().isEmpty) {
      lastError = 'Tabela adını yaz.';
      notifyListeners();
      return false;
    }
    final key = Vault.newUuid();
    final body = DoaLive.visitBody(
      d,
      outcomeCode,
      visitedAt: DateTime.now().toUtc().toIso8601String(),
      note: note,
    );
    final l = live;
    if (l == null) {
      // Demo: sunucu yok, kayıt kapanır.
      await _closeVisit(d, 'Ziyaret kaydedildi.');
      return true;
    }
    busy = true;
    notifyListeners();
    try {
      await l.api.createVisit(body, idempotencyKey: key);
      await _closeVisit(d, 'Ziyaret kaydedildi.');
      return true;
    } on DoaApiException catch (e) {
      if (e.retryable) {
        await _repo.store.addPendingVisit(key, body);
        await _closeVisit(
          d,
          'İnternet yok. Ziyaret telefonda kayıtlı, bağlantı gelince gönderilecek.',
        );
        return true;
      }
      lastError = e.message;
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _closeVisit(DoaDraft d, String message) async {
    _visitAwaitingPhoto = null;
    visitFieldError = null;
    await _repo.store.remove(d.clientId);
    draft = null;
    notice = message;
  }

  bool _flushing = false;

  /// Bekleyen ziyaretlerden sunucunun kalıcı olarak reddettikleri
  /// (`DOA_MIN_OUT_OF_AREA`): sunucunun cümlesi, tabela adıyla. Ana sayfada
  /// gösterilir; kurye kapatana kadar durur. Yeniden gönderilmez.
  final List<String> rejectedVisits = [];

  void dismissRejectedVisits() {
    rejectedVisits.clear();
    notifyListeners();
  }

  /// Bekleyen ziyaretleri aynı anahtarla gönderir. Sunucu aynı anahtar +
  /// gövdeyi ilk yanıtla döndürdüğü için çift kayıt oluşmaz. Fotoğraflı
  /// kayıtta sıra: önce ziyaret, `visit.id` gelince fotoğraf.
  Future<void> flushPendingVisits() async {
    final l = live;
    if (l == null || _flushing) return;
    _flushing = true;
    var dropped = 0;
    var sentPhoto = false;
    try {
      for (final v in List.of(_repo.store.pendingVisits)) {
        final photo = v.photo;
        var visitId = photo?['visitId'] as String?;
        final at = DateTime.tryParse('${v.body['visitedAt']}');
        // Ziyaret 48 saat, fotoğraf ziyaretten sonra 7 gün kabul edilir.
        final maxAge = visitId == null ? _visitMaxAge : _visitPhotoWindow;
        if (at == null || DateTime.now().toUtc().difference(at) > maxAge) {
          dropped++;
          await _repo.store.dropVisitPhoto(photo?['path'] as String?);
          await _repo.store.removePendingVisit(v.key);
          continue;
        }
        try {
          if (visitId == null) {
            final visit = await l.api.createVisit(
              v.body,
              idempotencyKey: v.key,
            );
            visitId = visit['id'] as String?;
            if (photo == null || visitId == null) {
              await _repo.store.removePendingVisit(v.key);
              continue;
            }
            // Ziyaret gitti; fotoğraf kalırsa bir daha ziyaret gönderilmez.
            await _repo.store.addPendingVisit(
              v.key,
              v.body,
              photo: {...photo, 'visitId': visitId},
            );
          }
          if (photo != null) {
            await l.uploadVisitPhoto(
              visitId: visitId,
              path: '${photo['path']}',
              idempotencyKey: '${photo['key']}',
              capturedAt: DateTime.tryParse('${photo['capturedAt']}'),
              lat: (photo['lat'] as num?)?.toDouble(),
              lng: (photo['lng'] as num?)?.toDouble(),
            );
            sentPhoto = true;
            await _repo.store.dropVisitPhoto(photo['path'] as String?);
          }
          await _repo.store.removePendingVisit(v.key);
        } on DoaApiException catch (e) {
          if (e.retryable) break; // Hâlâ bağlantı yok: sonra.
          if (e.code == 'DOA_MIN_OUT_OF_AREA') {
            // Kurye neden gitmediğini görsün; ziyaret yeniden gönderilmez.
            final loc = v.body['location'];
            final sign = loc is Map ? '${loc['signName'] ?? ''}'.trim() : '';
            rejectedVisits.add(
              sign.isEmpty ? e.message : '$sign: ${e.message}',
            );
          }
          // Kalıcı ret: tekrar denemek işe yaramaz. Ziyaret kaydedildiyse
          // fotoğraf geçmişte "Fotoğraf ekle" ile yeniden çekilir.
          await _repo.store.dropVisitPhoto(photo?['path'] as String?);
          await _repo.store.removePendingVisit(v.key);
        } catch (_) {
          // Dosya okunamadı: ziyaret gittiyse geçmişten yeniden çekilir.
          await _repo.store.removePendingVisit(v.key);
        }
      }
    } finally {
      _flushing = false;
    }
    if (dropped > 0) {
      lastError = '$dropped ziyaret 48 saatten eski olduğu için gönderilemedi.';
    }
    if (sentPhoto) unawaited(loadVisitHistory());
    notifyListeners();
  }

  // ---- Ziyaret edildi, üyelik yapılamadı (1.20.0) ----

  /// `config.options.visitResult`. Boşsa sunucu 1.20.0 öncesi: eski ekran.
  List<DoaVisitResult> visitResults = const [];

  /// `config.options.visitReason`. Sabit liste yok.
  List<DoaVisitReason> visitReasons = const [];

  /// Sunucu fotoğrafı ziyaretten sonraki 7 gün kabul eder.
  static const _visitPhotoWindow = Duration(days: 7);

  static const noMembershipCode = 'NO_MEMBERSHIP';

  DoaVisitResult? get noMembership =>
      visitResults.where((r) => r.code == noMembershipCode).firstOrNull;

  /// Yeni ekran yalnız katalogda sonuç ve neden listesi varsa açılır.
  bool get noMembershipReady => noMembership != null && visitReasons.isNotEmpty;

  /// Fotoğraf istenir mi: sonuç ya da neden ister.
  bool visitPhotoRequired(DoaVisitReason? reason) =>
      (noMembership?.requiresPhoto ?? false) ||
      (reason?.requiresPhoto ?? false);

  /// Sunucunun 422'de işaret ettiği alan (`visitReason`, `revisitAt`,
  /// `note`) ya da `photo`. Ekran mesajı alanın altında basar.
  ({String field, String message})? visitFieldError;

  /// Ziyaret kaydedildi ama fotoğraf kalıcı hata verdi: bir sonraki
  /// "Kaydet" yalnız fotoğrafı yükler, ziyareti ikinci kez açmaz.
  ({String clientId, String visitId})? _visitAwaitingPhoto;

  /// Üyelik yapılamadı: önce ziyaret, `visit.id` gelince tabela fotoğrafı.
  /// İnternet yoksa ikisi birlikte bekler. True dönerse kayıt tamam ve
  /// [notice] kuryeye gösterilecek cümledir.
  Future<bool> recordNoMembership({
    required DoaVisitReason reason,
    String? note,
    DateTime? revisitAt,
    String? photoPath,
  }) async {
    final d = draft;
    visitFieldError = null;
    final missing = _noMembershipMissing(
      d,
      reason: reason,
      note: note,
      revisitAt: revisitAt,
      photoPath: photoPath,
    );
    if (missing != null) {
      visitFieldError = missing;
      notifyListeners();
      return false;
    }
    final draftNow = d!;
    final body = DoaLive.visitBody(
      draftNow,
      noMembershipCode,
      visitedAt: DateTime.now().toUtc().toIso8601String(),
      note: note,
      reasonCode: reason.code,
      revisitAt: reason.requiresRevisit ? revisitAt : null,
    );
    final l = live;
    if (l == null) {
      await _closeVisit(draftNow, 'Ziyaret kaydedildi.');
      return true;
    }
    final photo = photoPath == null
        ? null
        : <String, Object?>{
            'path': photoPath,
            'key': Vault.newUuid(),
            'capturedAt': DateTime.now().toUtc().toIso8601String(),
            'lat': ?draftNow.lat,
            'lng': ?draftNow.lng,
          };
    final key = Vault.newUuid();
    busy = true;
    notifyListeners();
    try {
      final awaiting = _visitAwaitingPhoto;
      var visitId = awaiting?.clientId == draftNow.clientId
          ? awaiting!.visitId
          : null;
      if (visitId == null) {
        try {
          final visit = await l.api.createVisit(body, idempotencyKey: key);
          visitId = visit['id'] as String?;
        } on DoaApiException catch (e) {
          if (e.retryable) {
            await _queueVisit(key, body, photo);
            await _closeVisit(
              draftNow,
              photo == null
                  ? 'İnternet yok. Ziyaret telefonda kayıtlı, bağlantı gelince gönderilecek.'
                  : 'İnternet yok. Ziyaret ve fotoğraf telefonda kayıtlı, bağlantı gelince gönderilecek.',
            );
            return true;
          }
          visitFieldError = (
            field: switch (e.fieldCode) {
              'visitReason' || 'revisitAt' || 'note' => e.fieldCode!,
              _ => 'form',
            },
            message: e.message,
          );
          return false;
        }
      }
      if (photo == null || visitId == null) {
        await _closeVisit(draftNow, 'Ziyaret kaydedildi.');
        return true;
      }
      _visitAwaitingPhoto = (clientId: draftNow.clientId, visitId: visitId);
      try {
        await l.uploadVisitPhoto(
          visitId: visitId,
          path: photoPath!,
          idempotencyKey: '${photo['key']}',
          capturedAt: DateTime.tryParse('${photo['capturedAt']}'),
          lat: draftNow.lat,
          lng: draftNow.lng,
        );
      } on DoaApiException catch (e) {
        if (e.retryable) {
          await _queueVisit(key, body, {...photo, 'visitId': visitId});
          await _closeVisit(
            draftNow,
            'Ziyaret kaydedildi. Fotoğraf internet gelince gönderilecek.',
          );
          return true;
        }
        // Ziyaret kayıtlı; fotoğraf olmadan akış bitmez. Yeniden çekilir.
        visitFieldError = (field: 'photo', message: e.message);
        return false;
      }
      await _closeVisit(draftNow, 'Ziyaret ve tabela fotoğrafı kaydedildi.');
      unawaited(loadVisitHistory());
      return true;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Telefonda yakalanan eksik. Sunucu fotoğrafsız kaydı reddetmez;
  /// engel burada.
  ({String field, String message})? _noMembershipMissing(
    DoaDraft? d, {
    required DoaVisitReason reason,
    String? note,
    DateTime? revisitAt,
    String? photoPath,
  }) {
    if (d == null || d.signName.trim().isEmpty) {
      return (field: 'signName', message: 'Tabela adını yaz.');
    }
    if (!visitReasons.any((r) => r.code == reason.code)) {
      return (field: 'visitReason', message: 'Nedeni seç.');
    }
    if (reason.requiresRevisit && revisitAt == null) {
      return (field: 'revisitAt', message: 'Tekrar ziyaret gününü seç.');
    }
    if (reason.requiresNote && (note == null || note.trim().isEmpty)) {
      return (field: 'note', message: 'Kısa bir not yaz.');
    }
    if (visitPhotoRequired(reason) && photoPath == null) {
      return (field: 'photo', message: 'Tabelanın fotoğrafını çek.');
    }
    return null;
  }

  Future<void> _queueVisit(
    String key,
    Map<String, Object?> body,
    Map<String, Object?>? photo,
  ) async {
    final kept = photo == null
        ? null
        : {
            ...photo,
            'path': await _repo.store.keepVisitPhoto('${photo['path']}'),
          };
    await _repo.store.addPendingVisit(key, body, photo: kept);
  }

  // ---- Ziyaret geçmişi ----

  List<DoaVisitRecord> visitHistory = const [];
  String? _visitHistoryNext;
  bool visitHistoryLoading = false;
  String? visitHistoryError;

  bool get visitHistoryHasMore => _visitHistoryNext != null;

  /// Fotoğrafı eksik ve hâlâ eklenebilir ziyaretler.
  List<DoaVisitRecord> get visitsMissingPhoto => [
    for (final v in visitHistory)
      if (v.photoMissing && v.photoWindowOpen) v,
  ];

  /// İlk sayfa ya da [more] ile sonraki sayfa.
  Future<void> loadVisitHistory({bool more = false}) async {
    final l = live;
    if (l == null || visitHistoryLoading) return;
    if (more && _visitHistoryNext == null) return;
    visitHistoryLoading = true;
    visitHistoryError = null;
    notifyListeners();
    try {
      final page = await l.visitHistory(
        cursor: more ? _visitHistoryNext : null,
      );
      visitHistory = more ? [...visitHistory, ...page.items] : page.items;
      _visitHistoryNext = page.next;
    } on DoaApiException catch (e) {
      visitHistoryError = e.message;
    } catch (_) {
      visitHistoryError = 'Ziyaretler yüklenemedi.';
    } finally {
      visitHistoryLoading = false;
      notifyListeners();
    }
  }

  /// Geçmişten "Fotoğraf ekle". Hata cümlesi döner, başarıda null.
  Future<String?> addVisitPhoto(DoaVisitRecord visit, String path) async {
    final l = live;
    if (l == null) return null;
    try {
      final fresh = await l.uploadVisitPhoto(
        visitId: visit.id,
        path: path,
        idempotencyKey: Vault.newUuid(),
        capturedAt: DateTime.now(),
      );
      visitHistory = [
        for (final v in visitHistory)
          v.id == visit.id
              ? fresh ??
                    DoaVisitRecord(
                      id: v.id,
                      signName: v.signName,
                      visitedAt: v.visitedAt,
                      resultCode: v.resultCode,
                      resultLabel: v.resultLabel,
                      reasonCode: v.reasonCode,
                      reasonLabel: v.reasonLabel,
                      note: v.note,
                      revisitAt: v.revisitAt,
                      photoCount: v.photoCount + 1,
                      photoRequired: v.photoRequired,
                    )
              : v,
      ];
      notifyListeners();
      return null;
    } on DoaApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Fotoğraf okunamadı. Yeniden çek.';
    }
  }

  /// Testte konum okuyucusu değiştirilir.
  @visibleForTesting
  Future<({double lat, double lng, double? accuracy})?> Function() locate =
      readDeviceLocation;

  void startVisit() {
    // Konum boş başlar; cihazdan okununca GPS olarak dolar. Eskiden sabit
    // bir İstanbul koordinatı vardı ve ziyarete GPS diye gidiyordu.
    draft = DoaDraft(taxIdType: DoaTaxIdType.vkn);
    unawaited(flushPendingVisits());
    notice = null;
    visitFieldError = null;
    _visitAwaitingPhoto = null;
    missingFields = const [];
    warnings = const [];
    nearbyOpen = const [];
    _nearbyStamp = '';
    fieldErrorCode = null;
    fieldErrorText = null;
    openApplicationId = null;
    _lookupStamp = '';
    notifyListeners();
    pendingLocate = _locateFor(draft!.clientId);
  }

  /// Süren ilk konum okuması. Test bunu bekler.
  Future<void> pendingLocate = Future<void>.value();

  Future<void> _locateFor(String clientId) async {
    final here = await locate();
    final current = draft;
    if (here == null || current == null || current.clientId != clientId) {
      return;
    }
    // Kurye bu arada pini kendisi koyduysa dokunma.
    if (current.locationSource != null) return;
    draft = current.copyWith(
      lat: here.lat,
      lng: here.lng,
      locationSource: 'GPS',
    );
    notifyListeners();
    _scheduleNearby(draft!);
  }

  void openDraft(DoaDraft existing) {
    draft = existing;
    notice = null;
    missingFields = const [];
    notifyListeners();
    final l = live;
    if (l != null && existing.remoteId != null) {
      unawaited(_syncEvidence(l, existing.remoteId!));
    }
  }

  /// Sunucudaki fotoğrafları taslağa işaretler (yeniden açılan canlı taslak).
  Future<void> _syncEvidence(DoaLive l, String id) async {
    try {
      final req = await l.api.requirements(id);
      applyRequirements(id, req);
    } catch (_) {}
  }

  /// `requirements` yanıtını taslağa işler: kimlik kaç fotoğraf, hangi
  /// gözlem soruları zorunlu, sunucuda hangi belgeler var. Kural koda
  /// yazılmaz; her başvuru kendi yanıtıyla çalışır.
  @visibleForTesting
  void applyRequirements(String id, Map<String, dynamic> req) {
    final current = draft;
    if (current == null || current.remoteId != id) return;
    final files = Map<DoaSlot, DoaAsset>.of(current.files);
    int? identityMin;
    for (final e in DoaApi.maps(req['evidence'])) {
      final code = '${e['code']}';
      final count = (e['count'] as num?)?.toInt() ?? 0;
      if (code == 'identityCard') {
        if (e['required'] == true) {
          identityMin = (e['minCount'] as num?)?.toInt() ?? 1;
        }
        // Her uzak dosya bir yüz: tek dosya yalnız ön yüzü doldurur.
        if (count >= 1 && !files.containsKey(DoaSlot.idCombined)) {
          files[DoaSlot.idCombined] = const DoaAsset(
            path: 'remote://identityCard',
          );
        }
        if (count >= 2 &&
            (identityMin ?? 0) >= 2 &&
            !files.containsKey(DoaSlot.idBack)) {
          files[DoaSlot.idBack] = const DoaAsset(
            path: 'remote://identityCard/2',
          );
        }
        continue;
      }
      final slot = doaSlotForCode(code);
      if (slot != null && count > 0 && !files.containsKey(slot)) {
        files[slot] = DoaAsset(path: 'remote://$code');
      }
    }
    final required = [
      for (final f in DoaApi.maps(req['fields']))
        if (f['required'] == true &&
            doaObservationFields.contains('${f['code']}'))
          '${f['code']}',
    ];
    draft = current.copyWith(
      files: files,
      dataVersion: (req['dataVersion'] as num?)?.toInt(),
      identityMinCount: identityMin,
      clearIdentityMinCount: identityMin == null,
      requiredObservations: required,
    );
    unawaited(_repo.store.save(draft!));
    notifyListeners();
  }

  void edit(DoaDraft next) {
    final before = draft;
    if (fieldErrorCode != null &&
        before != null &&
        _clearsField(fieldErrorCode!, before, next)) {
      fieldErrorCode = null;
      fieldErrorText = null;
    }
    // İşletme türü değişince zorunlu gözlemler yeniden okunur (kayıttan sonra).
    if (before != null &&
        before.businessTypeCode != next.businessTypeCode &&
        next.requiredObservations.isNotEmpty) {
      next = next.copyWith(requiredObservations: const []);
    }
    draft = next;
    notifyListeners();
    if (before != null &&
        before.businessTypeCode != next.businessTypeCode &&
        geoProductFor(next) == 'DOA_MIN' &&
        geoProductFor(before) != 'DOA_MIN') {
      pendingAreaCheck = _checkMinArea(next);
    }
    _uploadNew(before, next);
    _scheduleLookup(next);
    _scheduleNearby(next);
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 300), () {
      unawaited(_repo.store.save(next));
      // Ana sayfadaki "taslağa devam et" kartı güncellensin.
      notifyListeners();
    });
  }

  /// Canlı: yeni çekilen fotoğrafı hemen yükler (rehber: "Fotoğrafı Kullan"
  /// sonrası). Başarısız olan Devam Et'te yeniden denenir.
  void _uploadNew(DoaDraft? before, DoaDraft next) {
    final l = live;
    final shipment = next.shipmentId;
    if (l == null || shipment == null) return;
    final added = <({DoaSlot slot, String path})>[
      for (final e in next.files.entries)
        if (!e.value.isRemote && before?.files[e.key]?.path != e.value.path)
          (slot: e.key, path: e.value.path),
      for (final x in next.extras.skip(before?.extras.length ?? 0))
        (slot: x.slot ?? DoaSlot.extra, path: x.path),
    ];
    for (final item in added) {
      if (item.slot == DoaSlot.idBack) {
        unawaited(_uploadAfterFront(l, shipment, item, next));
      } else {
        unawaited(_track(item.path, _upload(l, shipment, item, next)));
      }
    }
  }

  Future<bool> _track(String path, Future<bool> upload) {
    _inflight[path] = upload;
    return upload.whenComplete(() => _inflight.remove(path));
  }

  /// Arka yüz ön yüzden sonra gider (sunucuda sıra yükleme sırasıdır).
  /// Ön yüz yüklenemediyse arka yüz de bekler; Devam Et sırayla dener.
  Future<void> _uploadAfterFront(
    DoaLive l,
    String shipment,
    ({DoaSlot slot, String path}) item,
    DoaDraft d,
  ) async {
    final front = d.files[DoaSlot.idCombined];
    if (front != null && !front.isRemote) {
      final pending = _inflight[front.path];
      if (pending != null) await pending;
      if (_failedUploads.any((f) => f.path == front.path)) {
        if (!_failedUploads.any((f) => f.path == item.path)) {
          _failedUploads.add(item);
        }
        notifyListeners();
        return;
      }
    }
    await _track(item.path, _upload(l, shipment, item, d));
  }

  /// Testte bekleyen yüklemeler.
  @visibleForTesting
  Future<void> get pendingUploads => Future.wait(_inflight.values.toList());

  Future<bool> _upload(
    DoaLive l,
    String shipment,
    ({DoaSlot slot, String path}) item,
    DoaDraft d,
  ) async {
    final code = doaEvidenceCodes[item.slot]!;
    final prepared = (draft ?? d).keyedForEvidence(
      path: item.path,
      requirementCode: code,
      lat: d.lat,
      lng: d.lng,
    );
    draft = prepared;
    unawaited(_repo.store.save(prepared));
    final captured = prepared.evidenceCapturedAt[item.path];
    _uploading++;
    notifyListeners();
    try {
      await l.upload(
        shipmentId: shipment,
        requirementCode: code,
        path: item.path,
        lat: d.lat,
        lng: d.lng,
        idempotencyKey: prepared.evidenceKeys[item.path],
        capturedAt: captured == null ? null : DateTime.tryParse(captured),
      );
      _failedUploads.removeWhere((f) => f.path == item.path);
      final now = draft ?? prepared;
      draft = now.withoutEvidenceKey(item.path);
      unawaited(_repo.store.save(draft!));
      return true;
    } on DoaApiException catch (e) {
      if (!_failedUploads.any((f) => f.path == item.path)) {
        _failedUploads.add(item);
      }
      draft = _mergeIdempotency(draft ?? prepared, prepared);
      _present(e, prefix: 'Fotoğraf yüklenemedi: ');
      return false;
    } catch (_) {
      if (!_failedUploads.any((f) => f.path == item.path)) {
        _failedUploads.add(item);
      }
      draft = _mergeIdempotency(draft ?? prepared, prepared);
      lastError = 'Fotoğraf yüklenemedi. Devam Et ile tekrar denenecek.';
      return false;
    } finally {
      _uploading--;
      notifyListeners();
    }
  }

  /// "Devam Et": canlıda o adımın alanlarını sunucuya yazar. Hata varsa
  /// adım ilerlemez ve [lastError] dolar. Demoda hemen true.
  Future<bool> saveStep(int step) async {
    final l = live;
    final current = draft;
    if (l == null || current == null) return true;
    busy = true;
    notifyListeners();
    try {
      if (step >= 1 && step <= 3) {
        final res = await l.save(current, step);
        // Kullanıcı bu arada yazmaya devam ettiyse onun girdisi korunur.
        draft = (draft ?? current).copyWith(
          remoteId: res.draft.remoteId,
          shipmentId: res.draft.shipmentId,
          dataVersion: res.draft.dataVersion,
        );
        warnings = res.warnings;
        fieldErrorCode = null;
        fieldErrorText = null;
        unawaited(_repo.store.save(draft!));
        // Kayıttan sonra bu başvurunun kuralları okunur: kimlik kaç yüz,
        // hangi gözlemler zorunlu. Okunamazsa akış durmaz.
        final id = draft!.remoteId;
        if (id != null) {
          try {
            applyRequirements(id, await l.api.requirements(id));
          } catch (_) {}
        }
        if (step == 1 && !(draft?.observationsOk ?? true)) {
          lastError = 'Bu işletme için gözlem sorularını da cevapla.';
          return false;
        }
      } else if (step >= 4 && step <= 6 && _failedUploads.isNotEmpty) {
        final shipment = current.shipmentId;
        if (shipment != null) {
          for (final f in List.of(_failedUploads)) {
            await _upload(l, shipment, f, current);
          }
        }
        if (_failedUploads.isNotEmpty) return false;
      }
      return true;
    } on DoaStepException catch (e) {
      _keepAttempt(current, e.draft);
      _present(e.error);
      return false;
    } on DoaApiException catch (e) {
      _present(e);
      return false;
    } catch (_) {
      lastError = 'Kaydedilemedi. Bağlantını kontrol et.';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Bekleyen kaydı hemen yazar (sihirbaz kapanırken). Hiç değişiklik
  /// yapılmamış boş taslak kaydedilmez.
  void flushDraft() {
    _saveTimer?.cancel();
    final current = draft;
    if (current == null) return;
    if (current.checklist.every((r) => !r.ok) &&
        current.signName.trim().isEmpty) {
      return;
    }
    unawaited(_repo.store.save(current));
    notifyListeners();
  }

  void clearNotice() {
    notice = null;
    notifyListeners();
  }

  /// Demo gönderimi: yeni numara ya da mevcut açık kayıt ([notice] dolu).
  DoaApplication? submit() {
    final current = draft;
    if (current == null || !current.canSubmit) return null;
    // Bekleyen taslak kaydı gönderilen başvuruyu taslak olarak geri yazmasın.
    _saveTimer?.cancel();
    final result = _repo.submit(current);
    draft = null;
    notice = result.created
        ? null
        : 'Bu işletmenin açık kaydı var. Yeni numara açılmadı.';
    notifyListeners();
    return result.application;
  }

  /// Kontrole gönder: canlıda servis, demoda yerel. Eksik varsa null döner,
  /// [missingFields] ve [lastError] dolar.
  Future<DoaApplication?> submitAsync() async {
    final l = live;
    if (l == null) return submit();
    final current = draft;
    if (current == null) return null;
    _saveTimer?.cancel();
    busy = true;
    missingFields = const [];
    notifyListeners();
    try {
      final app = await l.submit(
        current,
        onRequirements: (req) {
          final id = current.remoteId;
          if (id != null) applyRequirements(id, req);
        },
      );
      await _repo.store.remove(current.clientId);
      _remote = [app, ..._remote.where((a) => a.id != app.id)];
      draft = null;
      notice = null;
      return app;
    } on DoaStepException catch (e) {
      _keepAttempt(current, e.draft);
      missingFields = e.error.validationErrors.isNotEmpty
          ? e.error.validationErrors
          : [?e.error.fieldCode];
      _present(e.error);
      return null;
    } on DoaApiException catch (e) {
      missingFields = e.validationErrors.isNotEmpty
          ? e.validationErrors
          : [?e.fieldCode];
      if (e.validationErrors.isNotEmpty &&
          (e.serverMessage == null || e.serverMessage!.trim().isEmpty)) {
        lastError =
            'Eksik: ${e.validationErrors.map(doaFieldLabel).join(', ')}';
        fieldErrorCode = null;
        fieldErrorText = null;
      } else {
        _present(e);
      }
      return null;
    } catch (_) {
      lastError = 'Gönderilemedi. Bağlantını kontrol et.';
      return null;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Düzeltme: işaretli belgeyi yeniden yükler.
  Future<DoaApplication?> replace({
    required String id,
    required DoaSlot slot,
    required String path,
  }) async {
    final l = live;
    if (l == null) {
      final next = _repo.replaceDocument(id: id, slot: slot, path: path);
      notifyListeners();
      return next;
    }
    final app = _remote.where((a) => a.id == id).firstOrNull;
    final issue = app?.issues.where((i) => i.slot == slot).firstOrNull;
    if (app == null || issue == null) return null;
    busy = true;
    notifyListeners();
    try {
      final fresh = await l.fix(app, issue, path);
      _remote = [for (final a in _remote) a.id == id ? fresh : a];
      return fresh;
    } on DoaApiException catch (e) {
      _present(e);
      return null;
    } catch (_) {
      lastError = 'Yüklenemedi. Bağlantını kontrol et.';
      return null;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  DoaDraft _mergeIdempotency(DoaDraft latest, DoaDraft attempt) {
    return latest.copyWith(
      visitKey: attempt.visitKey,
      visitFingerprint: attempt.visitFingerprint,
      visitedAtIso: attempt.visitedAtIso,
      appKey: attempt.appKey,
      submitKey: attempt.submitKey,
      submitFingerprint: attempt.submitFingerprint,
      evidenceKeys: attempt.evidenceKeys,
      evidenceFingerprints: attempt.evidenceFingerprints,
      evidenceCapturedAt: attempt.evidenceCapturedAt,
      remoteId: attempt.remoteId ?? latest.remoteId,
      shipmentId: attempt.shipmentId ?? latest.shipmentId,
      dataVersion: attempt.dataVersion ?? latest.dataVersion,
    );
  }

  void _keepAttempt(DoaDraft baseline, DoaDraft attempt) {
    draft = _mergeIdempotency(draft ?? baseline, attempt);
    unawaited(_repo.store.save(draft!));
  }

  void _present(DoaApiException e, {String prefix = ''}) {
    if (e.openApplication && e.isMine == true && e.applicationId != null) {
      openApplicationId = e.applicationId;
      fieldErrorCode = null;
      fieldErrorText = null;
      lastError = null;
      return;
    }
    lastError = '$prefix${e.message}';
    if (e.openApplication && e.isMine != true) {
      fieldErrorCode = 'taxNumber';
      fieldErrorText = e.message;
      return;
    }
    var leaf = e.fieldCode == null ? null : doaFieldLeaf(e.fieldCode!);
    // DOA_MIN_OUT_OF_AREA `businessType` der; alan türün altında gösterilir.
    if (leaf == 'businessType') leaf = 'businessTypeCode';
    if (leaf != null &&
        (doaFieldIsInput(leaf) ||
            leaf == 'identityCard' ||
            doaObservationFields.contains(leaf))) {
      fieldErrorCode = leaf;
      fieldErrorText = e.message;
    } else {
      fieldErrorCode = null;
      fieldErrorText = null;
    }
  }

  String _nearbyStamp = '';
  int _nearbyGen = 0;
  Timer? _nearbyTimer;

  /// Süren yakın işletme sorgusu. Test bunu bekler.
  Future<void> pendingNearby = Future<void>.value();

  /// Ziyaret açılmadan önce, konum ve tabela adı varken: aynı işletme
  /// kayıtlı mı (`locations/nearby`). Sonuç yalnız uyarıdır; kurye
  /// "farklı işletme" diyerek devam edebilir.
  void _scheduleNearby(DoaDraft next) {
    final l = live;
    if (l == null || next.remoteId != null || !next.hasLocation) return;
    final sign = next.signName.trim();
    if (sign.length < 3) return;
    final tax = next.taxId.replaceAll(RegExp(r'\D'), '');
    final taxOk = tax.length == 10 || tax.length == 11;
    final stamp =
        '${next.lat!.toStringAsFixed(4)}|${next.lng!.toStringAsFixed(4)}|'
        '${sign.toLowerCase()}|${taxOk ? tax : ''}';
    if (stamp == _nearbyStamp) return;
    _nearbyTimer?.cancel();
    _nearbyTimer = Timer(const Duration(milliseconds: 600), () {
      _nearbyStamp = stamp;
      final gen = ++_nearbyGen;
      pendingNearby = _runNearby(
        l,
        next.clientId,
        gen,
        lat: next.lat!,
        lng: next.lng!,
        sign: sign,
        tax: taxOk ? tax : null,
      );
    });
  }

  Future<void> _runNearby(
    DoaLive l,
    String clientId,
    int gen, {
    required double lat,
    required double lng,
    required String sign,
    String? tax,
  }) async {
    try {
      final items = await l.api.nearby(
        latitude: lat,
        longitude: lng,
        signName: sign,
        taxNumber: tax,
      );
      if (gen != _nearbyGen || draft?.clientId != clientId) return;
      nearbyOpen = [
        for (final i in items)
          if (i['hasOpenApplication'] == true)
            (
              signName: '${i['signName'] ?? ''}',
              distanceMeters: (i['distanceMeters'] as num?)?.toInt(),
              mine: i['myApplicationId'] is String,
            ),
      ];
      notifyListeners();
    } catch (_) {
      // Uyarı ucu; hata akışı durdurmaz.
    }
  }

  /// Süren vergi sorgusu. Test bunu bekler.
  Future<void> pendingLookup = Future<void>.value();

  void _scheduleLookup(DoaDraft next) {
    final l = live;
    if (l == null) return;
    final tax = next.taxId.replaceAll(RegExp(r'\D'), '');
    final tckn = next.taxIdType == DoaTaxIdType.tckn;
    if (tax.length != (tckn ? 11 : 10)) return;
    final point = switch (next.siteKind) {
      DoaSiteKind.branch => 'BRANCH',
      DoaSiteKind.headquarters => 'HEAD_OFFICE',
      null => '',
    };
    final branch = next.siteKind == DoaSiteKind.branch
        ? next.branchName.trim()
        : '';
    final stamp = '$tax|${tckn ? 'tckn' : 'vkn'}|$point|$branch';
    if (stamp == _lookupStamp) return;
    _lookupStamp = stamp;
    final gen = ++_lookupGen;
    final clientId = next.clientId;
    pendingLookup = _runLookup(
      l,
      tax,
      tckn ? 'tckn' : 'vkn',
      point,
      branch,
      gen,
      clientId,
    );
  }

  Future<void> _runLookup(
    DoaLive l,
    String tax,
    String taxType,
    String point,
    String branch,
    int gen,
    String clientId,
  ) async {
    try {
      final hit = await l.api.lookupApplication(
        taxNumber: tax,
        taxNumberType: taxType,
        pointTypeCode: point.isEmpty ? null : point,
        branchName: branch.isEmpty ? null : branch,
      );
      if (gen != _lookupGen || draft?.clientId != clientId || hit == null) {
        return;
      }
      _present(
        DoaApiException(
          'DOA_OPEN_APPLICATION_EXISTS',
          applicationId: hit.applicationId,
          isMine: hit.isMine,
          serverMessage: hit.message,
        ),
      );
      notifyListeners();
    } on DoaApiException catch (e) {
      if (gen != _lookupGen || draft?.clientId != clientId) return;
      if (!e.openApplication) return;
      _present(e);
      notifyListeners();
    } catch (_) {}
  }

  bool _clearsField(String code, DoaDraft a, DoaDraft b) {
    final leaf = doaFieldLeaf(code);
    return switch (leaf) {
      'taxNumber' => a.taxId != b.taxId,
      'legalTitle' => a.legalName != b.legalName,
      'signName' => a.signName != b.signName,
      'businessTypeCode' =>
        a.businessType != b.businessType ||
            a.businessTypeCode != b.businessTypeCode,
      'pointTypeCode' => a.siteKind != b.siteKind,
      'branchName' => a.branchName != b.branchName,
      'cityId' => a.cityId != b.cityId || a.city != b.city,
      'districtId' => a.districtId != b.districtId || a.district != b.district,
      'neighborhoodId' || 'neighborhoodText' =>
        a.neighborhoodId != b.neighborhoodId ||
            a.neighborhood != b.neighborhood,
      'addressLine' =>
        a.line != b.line ||
            a.street != b.street ||
            a.door != b.door ||
            a.unit != b.unit,
      'latitude' || 'longitude' => a.lat != b.lat || a.lng != b.lng,
      'firstName' => a.firstName != b.firstName,
      'lastName' => a.lastName != b.lastName,
      'phone' => a.mobile != b.mobile,
      'email' => a.email != b.email,
      'workPhone' => a.workPhone != b.workPhone,
      'identityCard' =>
        a.files[DoaSlot.idCombined] != b.files[DoaSlot.idCombined] ||
            a.files[DoaSlot.idBack] != b.files[DoaSlot.idBack],
      'employeeRange' ||
      'tableRange' ||
      'areaRange' => a.observations[leaf] != b.observations[leaf],
      _ => false,
    };
  }

  /// Canlı adres seçimi. Liste seçili işletme türünün bölgesine göre gelir.
  Future<List<({int id, String name})>> cities() async =>
      await live?.api.cities(product: geoProduct) ?? const [];
  Future<List<({int id, String name})>> districts(int cityId) async =>
      await live?.api.districts(cityId, product: geoProduct) ?? const [];
  Future<List<({int id, String name})>> neighborhoods(int districtId) async =>
      await live?.api.neighborhoods(districtId, product: geoProduct) ??
      const [];

  /// Tür MİN'e çevrildi: seçili ilçe MİN listesinde yoksa ilçe ve mahalle
  /// boşaltılır. Liste okunamazsa dokunulmaz; kuralı sunucu yine uygular.
  Future<void> _checkMinArea(DoaDraft d) async {
    final l = live;
    final city = d.cityId;
    final district = d.districtId;
    if (l == null || city == null || district == null) return;
    List<({int id, String name})> rows;
    try {
      rows = await l.api.districts(city, product: 'DOA_MIN');
    } catch (_) {
      return;
    }
    if (rows.any((r) => r.id == district)) return;
    final now = draft;
    // Bu arada tür, ilçe ya da taslak değiştiyse eski sonuç uygulanmaz.
    if (now == null ||
        now.clientId != d.clientId ||
        now.businessTypeCode != d.businessTypeCode ||
        now.districtId != district) {
      return;
    }
    edit(now.copyWith(district: '', neighborhood: '', clearDistrict: true));
  }

  @override
  void dispose() {
    _disposed = true;
    _saveTimer?.cancel();
    _nearbyTimer?.cancel();
    super.dispose();
  }

  bool _disposed = false;

  /// Arka plandaki yükleme (geçmiş, bekleyen ziyaret) oturum kapanınca
  /// biterse sessiz kalır.
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }
}
