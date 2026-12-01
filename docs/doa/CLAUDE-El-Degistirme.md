# Claude — DOA Saha el değiştirme (1 Aralık 2026)

## Workspace (zorunlu)

- Path: `/Users/macbookpro/Developer/Dijigoo-v11`
- Dal: `feat/dijigoo-v11-giris`
- Sürüm: `apps/mobile` **1.1.4+2009**
- **Değil:** `Desktop/Dijigo` / `feat/dijigoo-marka-eski-taban` / 1.0.x

Kod yazmadan önce: `pwd`, `git rev-parse --abbrev-ref HEAD`, `grep '^version:' apps/mobile/pubspec.yaml`.

## Bu oturumda yapılanlar

DOA saha modülü v11’e taşındı ve kaynak boşlukları uygulandı:

- `apps/mobile/lib/doa/` — shell, wizard, tracking, controller, repository, store, api, media
- Menü: **DOA Saha** (`session.doaField`); `doa.only` → kurye kabuğu yok (`AppPhase.doaMain` / shift|main override)
- **F-01** işlem no: `HRK-yymm-######` (eski `DOA-2026-…` kaldırıldı)
- **F-02** takipte QR (`barcodePayload`)
- **taxIdType** VKN/TCKN + hane doğrulama
- **Sayfa Ekle** (evrak slotunda, `extras`)
- Issue: `wrong_document`, `data_mismatch`
- **digitalApproved** durumu
- **Kuryede muhafaza** (fiziksel 5021 öncesi)
- Self Servis notu (saha SMS atmaz); hedefli ziyaret mock (`DoaVisitKind.targetedFix`)
- `file_picker` yalnız DOA PDF için
- Test: `flutter test test/doa_test.dart` → **7/7 geçti**

Plan: `~/.cursor/plans/doa_saha_modülü_e56f575c.plan.md` (todos güncel).  
API notu: `docs/doa/DOA-Saha-API-Revizyon-Notu.md` + HTML sözleşme.

## Bilinçli sınırlar / sonraki iş

- Gerçek API/Dio çağrıları henüz mock; `DoaApi` iskelet
- Panel/DBYS/SMS gönderimi Ruken’de — sahada yok
- Offline foto kuyruğu (K-05) V1 değil
- Chrome/PhoneShell manuel smoke istenirse: menü → DOA Saha → sihirbaz + takip
- Commit yapılmadı (istenirse ayrıca)

## Kurallar

- Kurye outbox’a DOA event yazma; `SessionController`’a DOA form state koyma
- MİN/HORECA UI seçimi yok (K-01)
- Hakediş yalnız **5022**
