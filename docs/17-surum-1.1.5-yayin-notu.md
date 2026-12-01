# Sürüm 1.1.5 (2010) yayın notu, 1 Aralık 2026

## Durum

| Kanal | Durum |
|---|---|
| Kod | `feat/doa-saha`, 857e6d3, origin'e (aatahannbayram/jetlogiv2) gönderildi. `jetdiji` deposuna gönderilmedi. |
| APK | `~/Developer/dijigoo-apk/dijigoo-1.1.5-2010.apk` |
| Firebase | Sürüm 142jddmdgo648, 8 @dijigoo.com test kullanıcısına dağıtıldı |
| Web | uygulama.dijigoo.com, 1.1.5 (2010). Disk dolduğu için ilk deneme yarıda kalmıştı; 1 Aralık'ta tamamlandı ve dosyalar derlemeyle birebir doğrulandı |
| Vercel | dijigoo-demo 1.0.1, dijigoo-saha 1.1.1. Eski sürümde kaldılar, DOA içermiyorlar, güncellenmeyecek |

## Linkler

- Android: https://appdistribution.firebase.google.com/testerapps/1:363158355056:android:843a5878ce7963b54848b5/releases/142jddmdgo648 (yalnız davetli hesaplarla açılır)
- Web: https://uygulama.dijigoo.com
- iPhone: web adresi, Safari > Paylaş > Ana Ekrana Ekle

## Ekibe giden duyuru

WhatsApp ve e-posta metinleri hazırlandı; Ata Han gönderiyor. Duyuruda DOA'nın canlı sisteme bağlı olduğu ve kayıtların silinemediği uyarısı var.

## Açık işler

- Ekipten 1.1.5 geri bildirimi
- Ruken'in yanıtları: docs/doa/DOA-Servis-Entegrasyonu.md (8 test hesabında DOA yetkisi açık mı?)
- Sıradaki DOA ekranları: ziyaret sonucu, yakındaki mükerrer işletme
- `docs/doa/` altındaki 8 dosya çalışma kopyasında silinmiş görünüyor (bu commit'e alınmadı). Hepsi 857e6d3'te duruyor; geri getirmek için `git checkout -- docs/doa`
- Disk %96 dolu; `~/.gradle/caches` 9,2 GB
- Release keystore, iOS dağıtımı, jetdiji deposuna gönderim
