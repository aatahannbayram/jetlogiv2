# DOA servis entegrasyonu (1 Aralık 2026)

Kaynak: Ruken'in rehberi `https://api-mobile.dijigoo.com/swagger/courier-guide.html#doa` ve `courier.yaml` → 15 · DOA Üyelik Başvurusu.

## Nasıl çalışıyor

- Girişten sonra `GET courier-doa/config` çağrılır (`SessionController.checkDoaAccess`).
  - 200 → `doaLive = true`, menüde "DOA Saha" görünür, ekranlar servise bağlanır, işletme türleri katalogdan gelir.
  - 403 `DOA_NOT_ENABLED` → menü gizli (debug derlemede demo için açık kalır, yerel demo veriyle).
- Kod: `lib/doa/doa_api.dart` (uçlar), `lib/doa/doa_live.dart` (eşleme ve akış), `lib/doa/doa_controller.dart` (canlı/demo seçimi).

| Ekran | Çağrı |
|---|---|
| Ana sayfa / Görevler | `GET courier-doa/applications` + `GET courier-doa/corrections` (düzeltme gerekçeleri kartta) |
| Sihirbaz 2. adım "Devam Et" (ilk kez) | `POST courier-doa/visits` (outcome APPLICATION, Idempotency-Key `doa-visit-{taslak}`) → `POST courier-doa/applications` → `PATCH` (company + location) |
| 3. adım Adres | `geography/cities`, `…/districts`, `…/neighborhoods` seçimleri → `PATCH location` (listede yoksa `neighborhoodText`) |
| 4. adım Yetkili | `PATCH contact` (telefon `05XXXXXXXXX`) |
| Fotoğraf / evrak / EK-B | Çekilince hemen `POST courier-tasks/{shipmentId}/evidence` (`evidenceType=PHOTO`, `requirementCode`). Başarısız olan "Devam Et"te yeniden denenir. "Sayfa Ekle" aynı kodla ayrı yüklenir. |
| Özet "Başvuruyu Gönder" | `GET …/requirements` → eksik varsa ilgili adıma götürür → `POST …/submit` (yeni Idempotency-Key) |
| Takip | Açılışta ve aşağı çekince `GET …/applications/{id}`; `timeline[]` çizilir, `rejection.reason` gösterilir; taslaksa "Başvuruya devam et" |
| Eksik evrak | İşaretli belge `evidence` ucuna yüklenir; hepsi karşılanınca `submit` |

- `dataVersion` her yanıttan saklanır; `DOA_VERSION_CONFLICT` olursa detay okunup bir kez yeniden denenir.
- Uyarılar (`DOA_TAX_TITLE_MISMATCH`, `DOA_COMPANY_SHARED`) sihirbaz altında gösterilir, kayıt durmaz.
- TCKN seçeneği kaldırıldı (servis şimdilik yalnız 10 haneli VKN kabul ediyor).
- Belge kodu eşlemesi: tabela `signboardPhoto`, giriş `entrancePhoto`, vergi levhası `taxCertificate`, kimlik `identityCard`, imza sirküleri `signatureCircular`, ticaret sicil `tradeRegistryGazette`, EK-B `annexB`, şube listesi `branchList`, ek evrak ve faaliyet belgesi `additionalDocument`.

## Test

- `test/doa_live_test.dart`: sözleşmedeki örnek yanıtlarla sahte sunucu (6 test): detay eşlemesi, ziyaret + taslak + PATCH sırası ve gövdeleri, adres/yetkili alanları, eksikle durma ve gönderim, kanıt yükleme formu, liste + düzeltmeler, 403 yetki.
- Canlı API ile deneme yapılmadı: rehbere göre DOA şu an yalnız canlıda ve kayıtlar gerçek, silinemez.

## Ruken'e sorulacaklar / eksikler

1. **Test ortamı:** preprod DOA'yı ne zaman alıyor? Canlıda deneme kaydı silinemiyor. DOA yetkili bir test hesabı ve temizlenebilir bir ortam lazım.
2. **Numara formatı:** API `DOA-2611-000421` dönüyor; DOA revizyon notunda (F-01) `HRK-yymm-######` yazıyor. Hangisi geçerli?
3. **Barkod (F-02):** revizyon notundaki `barcodePayload` submit yanıtında yok. Evrak zarfı için QR/barkod gerekecek mi?
4. **Fiziksel form (5021–5025) ve hakediş:** API'de bu durumlar yok; "Evrak Transferi" adımı henüz ilerlemiyor. Kuryede muhafaza ve hakediş başlangıcı (5022) uygulamada nasıl görünecek?
5. **Faaliyet belgesi:** `requirementCode` listesinde yok; şimdilik `additionalDocument` gönderiyoruz. Ayrı kod açılacak mı?
6. **Gözlemler (çalışan, masa, alan aralığı):** `requirements.fields` bunları zorunlu sayarsa gönderim takılır. Hangi türlerde zorunlu? Ekrana ekleyelim mi?
7. **Kaşesiz şahıs işletmesi:** `signature.stampMissingReason` için ekran eklememiz gerekiyor mu, yoksa şimdilik kaşeli varsayalım mı?
8. **Yalnız DOA hesapları:** config yalnız yetkiyi söylüyor. Kurye görevi olmayan saha satış hesabını nasıl ayırt edelim (açılışta doğrudan DOA)?
9. **TCKN:** ne zaman kabul edilecek?
10. **Bildirim:** durum değişince push planı var mı? Şimdilik ekran açılınca ve aşağı çekince yeniliyoruz.
11. **Mahalle listesi yanıtı:** `geography/districts/{id}/neighborhoods` yanıt biçimini (data dizi mi, items mı) teyit edelim.

## Önerilerimiz

- **Ziyaret sonucu ekranı:** API "İstemiyor / Kapalı / Yetkili yok" sonuçlarını da alıyor. Başvuru almadan biten ziyaretleri tek dokunuşla kaydetmek saha verisini çok iyileştirir; şu an uygulama yalnız başvurulu ziyareti kaydediyor.
- **Mükerrer uyarısı:** `locations/nearby` ile işletme bilgisi girilirken "bu işletme kayıtlı, açık başvurusu var" uyarısı. Uç hazır, ekranı eklemek kısa iş.
- **Örnek verideki kuralları sadeleştirme:** Cursor'un demo verisindeki HRK numarası, 5021 kodları, "kuryede muhafaza" ve hakediş metinleri API'de karşılığı olmadığı için canlıda gösterilmiyor. Ruken netleştirene kadar demodan da kaldırmak kafa karışıklığını önler.
- **Çevrimdışı:** rehberde `courier-sync/batch` ile `DOA_VISIT` kuyruğu var. V1 çevrimiçi; saha bağlantısı zayıfsa sonraki adım.
