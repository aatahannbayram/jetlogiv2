import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  /// Sunucunun uyarıları (kayıt başarılı): ör. unvan vergi levhasıyla uyuşmuyor.
  List<String> warnings = const [];

  /// Kontrole gönderimde sunucunun saydığı eksikler (alan / belge kodu).
  List<String> missingFields = const [];

  /// Yüklenemeyen fotoğraflar: Devam Et'te yeniden denenir.
  final List<({DoaSlot slot, String path})> _failedUploads = [];
  int _uploading = 0;

  List<DoaApplication> _remote = const [];

  /// İşletme türleri: canlıda sunucu kataloğu, demoda sabit liste.
  List<DoaOption> businessTypes = doaDemoBusinessTypes;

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

  Future<void> refresh() async {
    await _repo.load();
    final l = live;
    if (l != null) {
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

  void startVisit() {
    // Sunucu şimdilik yalnız 10 haneli VKN kabul ediyor
    // (DOA_TCKN_NOT_ACCEPTED_YET); tür seçimi sorulmaz.
    draft = DoaDraft(
      lat: 40.986431,
      lng: 29.025327,
      taxIdType: DoaTaxIdType.vkn,
    );
    notice = null;
    missingFields = const [];
    warnings = const [];
    notifyListeners();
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
      final current = draft;
      if (current == null || current.remoteId != id) return;
      final files = Map<DoaSlot, DoaAsset>.of(current.files);
      for (final e in DoaApi.maps(req['evidence'])) {
        final slot = doaSlotForCode('${e['code']}');
        if (slot != null &&
            ((e['count'] as num?) ?? 0) > 0 &&
            !files.containsKey(slot)) {
          files[slot] = DoaAsset(path: 'remote://${e['code']}');
        }
      }
      draft = current.copyWith(
        files: files,
        dataVersion: (req['dataVersion'] as num?)?.toInt(),
      );
      notifyListeners();
    } catch (_) {}
  }

  void edit(DoaDraft next) {
    final before = draft;
    draft = next;
    notifyListeners();
    _uploadNew(before, next);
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
      unawaited(_upload(l, shipment, item, next));
    }
  }

  Future<bool> _upload(
    DoaLive l,
    String shipment,
    ({DoaSlot slot, String path}) item,
    DoaDraft d,
  ) async {
    _uploading++;
    notifyListeners();
    try {
      await l.upload(
        shipmentId: shipment,
        requirementCode: doaEvidenceCodes[item.slot]!,
        path: item.path,
        lat: d.lat,
        lng: d.lng,
      );
      _failedUploads.removeWhere((f) => f.path == item.path);
      return true;
    } on DoaApiException catch (e) {
      if (!_failedUploads.any((f) => f.path == item.path)) {
        _failedUploads.add(item);
      }
      lastError = 'Fotoğraf yüklenemedi: ${e.message}';
      return false;
    } catch (_) {
      if (!_failedUploads.any((f) => f.path == item.path)) {
        _failedUploads.add(item);
      }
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
        unawaited(_repo.store.save(draft!));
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
    } on DoaApiException catch (e) {
      if (e.code == 'DOA_OPEN_APPLICATION_EXISTS' && e.applicationId != null) {
        lastError =
            'Bu işletmede senin açık başvurun var. Başvurularım’dan devam et.';
      } else {
        lastError = e.message;
      }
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
      final app = await l.submit(current);
      await _repo.store.remove(current.clientId);
      _remote = [app, ..._remote.where((a) => a.id != app.id)];
      draft = null;
      notice = null;
      return app;
    } on DoaApiException catch (e) {
      missingFields = e.validationErrors;
      lastError = e.validationErrors.isEmpty
          ? e.message
          : 'Eksik: ${e.validationErrors.map(doaFieldLabel).join(', ')}';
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
      lastError = e.message;
      return null;
    } catch (_) {
      lastError = 'Yüklenemedi. Bağlantını kontrol et.';
      return null;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Canlı adres seçimi.
  Future<List<({int id, String name})>> cities() async =>
      await live?.api.cities() ?? const [];
  Future<List<({int id, String name})>> districts(int cityId) async =>
      await live?.api.districts(cityId) ?? const [];
  Future<List<({int id, String name})>> neighborhoods(int districtId) async =>
      await live?.api.neighborhoods(districtId) ?? const [];

  @override
  void dispose() {
    _saveTimer?.cancel();
    super.dispose();
  }
}
