# Acente ve kurye sorunları, eksik backend uçları (7 Aralık 2026)

Saha testinden gelen 5 maddelik rapor incelendi. Karşılaştırma canlı Swagger ile yapıldı: `api-mobile.dijigoo.com/swagger/branch.yaml` 1.7.0 ve `courier.yaml` 1.11.0. 5. madde (acente ekranında DOA yok) için yetki ve kapsam bölümüne bakın (D).

## Özet

| # | Sorun | Kök neden | Kimde | Durum |
|---|---|---|---|---|
| 1a | Acente bağlı kuryeyi görmüyor | `GET agency/couriers` yalnızca aktif kurye-acente atamalarını döner. Uygulamanın okuması şemayla birebir uyuşuyor. | Panel verisi (Ruken) | Doğrulama bekliyor (B1) |
| 1b | Kurye kendi acentesini görmüyor | Kurye API'sinde kuryenin bağlı olduğu acente bilgisi yok | Backend (Ruken) | Uç/alan gerekli (A1) |
| 2 | Uygulamadan kurye eklenemiyor | `POST agency/couriers/invitations` canlıda yok; uygulamada düğme "hazır değil" ekranı açıyor | Backend (Ruken) | Uç gerekli (A2) |
| 3 | Kurye zimmet listesini görmüyor | Bekleyen zimmetler çekiliyordu ama hiçbir ekranda listelenmiyordu | Mobil | **Düzeltildi** |
| 4 | Yeni acente + kurye görünmüyor | 1a ile aynı: atama kaydı eksik ya da başka birimde | Panel verisi (Ruken) | Doğrulama bekliyor (B1) |
| 5 | Acentede DOA alanı yok | DOA kurye menüsünde; `courier-doa/config` 403 dönen hesapta gizli. Acente tarafı kapsam bekliyor | Backend + kapsam | Yetki (D) |

## Mobilde yapılanlar

1.1.6 (2011) sürümüyle web ve Android'de yayında (commit 79b1be2).

- **Zimmet ekranı, Kurye sekmesi:** "Kabul bekleyen zimmet (n)" listesi eklendi (`courier-custody/pending` → `items`). Her satırda gönderi no, alıcı, kaynak acente ve devir no var. Okutulan kalem işaretlenir, "x / n okutuldu" sayacı görünür. Ana sayfadaki "Okutman gereken n gönderi var" kartı bu ekranı açar.
- **Hata görünür oldu:** Zimmet listesi alınamazsa boş liste yerine "Zimmet listesi alınamadı" ve tekrar dene gösterilir. Önceden 401 dışındaki hatalar sessizce yutuluyordu.
- **Liste her açılışta yenilenir:** Acentenin yeni zimmeti, kurye ekranı açtığında görünür.
- **Acente > Kurye detayı:** `GET agency/couriers/{courierId}` canlıya geldiği için bayrak açıldı. Plaka, araç, son cihaz ve izinler canlı veriyle gelir.

## A. Canlıda olmayan uçlar (Ruken'den istenecek)

### Bu raporla doğrudan ilgili

**A1. Kuryenin bağlı olduğu acente (madde 1b)**
Öneri: `GET courier-profile` yanıtına alan eklensin.

```json
"agencies": [
  {"id": "uuid", "name": "Güney Acente", "code": "AC-12", "phone": "+90…", "isPrimary": true, "validFrom": "2026-12-01T00:00:00Z"}
]
```

Kurye birden fazla acenteye bağlı olabileceği için liste öneriyoruz. Alan gelince mobilde Profil ve ana sayfaya "Bağlı olduğum iş ortağı" kartı eklenecek (küçük iş).

**A2. Uygulamadan kurye ekleme (madde 2)**
`POST agency/couriers/invitations`, yetki `manage`, `Idempotency-Key` zorunlu.

```json
{"fullName": "Ali Veli", "phone": "+905…", "vehicleType": "MOTORCYCLE", "plate": "06 ABC 123"}
```

Beklenen davranış: kuryeye SMS ile kayıt bağlantısı gider ve **kurye bu acenteye aktif atamayla bağlanır**. Kayıtlı telefonda `409 COURIER_EXISTS` döner. Mobil istemci hazır; uç yayımlanınca yalnızca `BF_COURIER_CREATE` bayrağı açılacak. Alternatif: panelin kurye oluşturma ucu acente oturumuna açılsın, mobil ona uyarlanır.

### Daha önce önerilmiş, hâlâ canlıda yok (docs/15)

| Uç | Ekran | Bayrak | Mobil |
|---|---|---|---|
| `POST branch/compliance/cards` (`renew: true`) ve `POST branch/compliance/cards/revoke` | Kart yenile / iptal | `BF_CARD_RENEW` | Ekran hazır |
| `GET branch/end-of-day`, `POST branch/end-of-day/close` | Gün sonu kapatma | `BF_EOD_CLOSE` | Ekran hazır |
| `GET/POST branch/distribution-plans` | Dağıtım planlama talebi | `BF_DISTRIBUTION_PLANNING` | Ekran hazır |
| `POST branch/shipments/product-match` | Toplu ürün eşleştirme | `BF_PRODUCT_MATCH` | Ekran hazır |

Uç duruyor, içerik boş (yeni yol açmaya gerek yok):

| Ne | Durum | Bayrak |
|---|---|---|
| `GET branch/invoices` | `schemaReady: false`, liste hep boş | `BF_INVOICES` |
| `GET branch/compliance` sözleşme ve iş ortağı evrakı | Kalemler `NOT_AVAILABLE` | `BF_PARTNER_DOCUMENTS` |
| `agency-auth/session` → `agency.supportPhone` | Alan boşsa destek hattı beklemede kalır | `SUBE_SUPPORT_PHONE` yedek |

Sonra (ekran henüz yok): gönderiye bağlı olmayan merkez transferi. Öneri `transfers/outgoing` gövdesine `items: [{kind: EQUIPMENT|DOCUMENT|CARD, description, quantity}]`. Bayrak `BF_FREE_TRANSFER`. Uç kesinleşince ekran yazılacak.

## B. Uç değil, veri kontrolü (madde 1a ve 4)

**B1.** Panelden oluşturulan test kuryesinin, test acentesine **aktif** kurye-acente ataması var mı? `GET agency/couriers` yalnızca aktif atamaları döndürüyor.

Ruken'e sorulacaklar:
1. Panelde kurye oluşturulurken atama kaydı otomatik oluşuyor mu, yoksa ayrı bir "acenteye bağla" adımı mı var?
2. Atama hangi durumda (`statusCode`) listeye düşüyor? Onay bekleyen atama görünmüyor mu?
3. Acente kullanıcısı, kuryenin bağlandığı birimle aynı birimde mi?

Cihazda hızlı ayrım: test acentesiyle girip Kuryeler sekmesini açın. Liste boşsa atama yok. Hata şeridi varsa yetki ya da birim sorunu.

## C. Canlıya gelmiş, mobilde henüz açılmamış (takip)

Şema karşılaştırması yapılıp ayrı bir işte açılacak:

| Uç | Bayrak |
|---|---|
| `GET branch/stock-summary` | `BF_STOCK_COUNTERS` |
| `GET branch/dispatch?date=` | `BF_SHIPMENT_DATE` |
| `GET branch/performance?range=custom&from&to` | `BF_CUSTOM_RANGE` |

## D. Öncelik, DOA yetkisi ve ekranda kontrol

Öncelik: 1) B1 atama kaydı, 2) A2 kurye daveti, 3) A1 bağlı acente, 4) DOA yetkisi.

**DOA (madde 5):** DOA Saha uygulamada var ve canlı servise bağlı; kurye menüsünde, acente girişinde yok. Girişten sonra `GET courier-doa/config` çağrılır: 200 menüyü açar, `403 DOA_NOT_ENABLED` gizler. Test kurye hesaplarında yetki açılmalı. Acente tarafı, Muhammed Bey ile kapsam netleşince ayrıca iletilecek.

| İş | Uygulamada nereden bakılır |
|---|---|
| B1, A1 detay | İş Ortağı girişi > Kuryeler. Kuryeye dokununca plaka, araç, cihaz (`agency/couriers/{id}`) |
| A2 | İş Ortağı > Kuryeler > Kurye Ekle. Bugün "hazırlanıyor", uç gelince form |
| A1 | Kurye girişi > Profil ve ana sayfa: "Bağlı olduğum iş ortağı" |
| Zimmet | Acente zimmetler; Kurye > ana sayfa "Okutman gereken n gönderi var" ya da Zimmet > Kurye. `shipmentNumber`, `recipientName`, `unitName`, `transferNumber` dolu gelmeli |
| DOA | Kurye girişi > Menü > DOA Saha. Kayıtlar canlıya düşer, silinemez |
