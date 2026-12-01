# DOA Saha: UX analizi ve yeniden tasarım (1 Aralık 2026)

Kapsam: `apps/mobile/lib/doa/` (kabuk, sihirbaz, takip). Analiz; ekranların tarayıcıda telefon boyutunda gezilmesi ve kodun okunmasıyla yapıldı. Veriler hâlâ yerel demo; API bağlantısı yok.

## Bulgular (önce)

| Alan | Sorun | Etki |
|---|---|---|
| Kimlik / layout | DOA'ya girince Dijigoo başlığı kayboluyor; sadece geri oku. Sekmeler arasında başlık yüksekliği değişiyor (kayma). | Kullanıcı başka uygulamaya geçmiş gibi hissediyor. |
| Ana sayfa | 4 sayı kutusu ikon/eylem içermiyor; "+" FAB ile ilk kart aynı işi yapıyor; ekranın yarısı boş; isim boşsa "Merhaba " yazıyor. | Öncelik yok: düzeltme bekleyen işler görünmüyor. |
| Görevler | Süzgeç yok; kartta numara ve tarih yok; "5021 · …" gibi kodlar etiketin önünde; FAB son kartı örtüyor. | Ne yapacağını bulmak için tek tek açmak gerekiyor. |
| Sihirbaz | İlerleme sadece "2 / 8" yazısı; etiketsiz Material alanlar, her alanda "0/100" sayaç; seçili çip belli değil; "Devam Et" pasifken neden pasif olduğu yazmıyor. | Saha çalışanı takılıyor, neyin eksik olduğunu tahmin ediyor. |
| Adres | 8 alan alt alta; pin "Kuzey/Güney/Doğu/Batı" yazı düğmeleri. | Uzun ve eski görünüyor. |
| Fotoğraf / evrak | Önizleme yok; zorunlu/opsiyonel ayrımı yok; zayıf fotoğraf uyarısı sade bir liste. | Yanlış/okunaksız evrak riski. |
| Takip | Yapılması gereken düzeltme QR'ın altında kalıyor; süreçte tarih yok; işletme/yetkili bilgisi ve arama yok. | Asıl eylem gömülü. |
| Profil / kayıt | Profilde isim boşsa başlık boş; kayıt sorgusu sadece tam numarayla ve "Sorgula"ya basınca çalışıyor. | Bulma zor. |
| Hata | Sihirbazı kapatınca taslak ana sayfada görünmüyordu (kayıt sonrası yenileme yoktu). | "Taslağım kayboldu" algısı. |

## Yapılanlar (sonra)

- **Sabit üst bar:** geri + Dijigoo logosu + "DOA Saha" rozeti, bütün sekmelerde aynı yükseklik.
- **Ana sayfa:** karşılama kartı (isim, bugün ne bekliyor, tek ana eylem "Yeni işletme ziyareti", yarım taslağa devam), "Senden bekleyenler" bölümü (düzeltme isteyen başvurular ve sebepleri), ikonlu ve tıklanabilir özet (Süreçte / Düzeltme / Taslak / Tamamlanan → ilgili süzgeç), hızlı eylemler (Kayıt sorgula, Tüm ziyaretler, Destek hattı), son hareketler. FAB kaldırıldı.
- **Görevler:** Tümü / Düzeltme / Süreçte / Biten süzgeci (adetli); kartta durum ikonu, yer, son hareket tarihi, sade durum etiketi ve küçük form kodu (5021); düzeltme sebepleri kartta.
- **Kayıt sorgula:** yazdıkça arar (HRK no, VKN, işletme adı); boşken tüm kayıtlar.
- **Sihirbaz:** üstte "ADIM n / 8" + adım adı + parçalı ilerleme çubuğu; her adımda ikonlu giriş ve "neden soruyoruz"; dolgulu alanlar, doğrulanınca yeşil tik; sayaç yalnız sınıra yaklaşınca; VKN/TCKN hane sayacı ve sadece rakam; seçili hap tikli ve vurgulu; alt barda **"Devam için: …"** ile eksikler; adımlar arası kayma animasyonu; X = taslağı kaydet ve çık.
  - Firma tipi seçilince "Ziyarette hazır olsun" listesi (hangi evrak gerekecek).
  - Adres: harita üstte, "Konumumu kullan" ve ok düğmeleriyle pin kaydırma; İl/İlçe ve Posta/Dış/İç kapı yan yana; opsiyonel alanlar işaretli.
  - Yetkili: telefon biçimlendirme önizlemesi, e-posta doğrulama.
  - Fotoğraflar yan yana kare önizleme; evrakta Zorunlu/Opsiyonel/Yüklendi rozeti ve ilerleme; zayıf fotoğraf için alt sayfa (önce "Yeniden çek", gerekiyorsa neden).
  - Özet: işletme kartı + bilgi satırları + bölüm kontrol listesi (Düzenle ile adıma dönüş).
- **Takip:** üstte durum kartı (isim, yer, durum, kopyalanabilir işlem no, dokununca büyüyen QR); düzeltme varsa hemen altında kırmızı eylem paneli; bilgi kutuları (evrak sende, hakediş, hedefli görev); tarihli süreç adımları; işletme bilgileri ve yetkiliyi arama; hareket geçmişi. Gönderimden sonra "Başvuru alındı" kutusu.
- **Profil:** avatar, rol, ikonlu "Bilmen gerekenler", tek dokunuşla destek araması.
- **Hata düzeltmeleri:** taslak kapatınca ana sayfada görünür; X düğmesi sihirbazı kapatır (önceden bir adım geri gidiyordu); gönderimden hemen sonra bekleyen taslak kaydı başvuruyu taslak olarak geri yazamaz.

## Test

- `flutter test test/doa_test.dart`: 7/7. Tüm paket: 979/979.
- Test değişiklikleri: liste öğesine dokunmadan önce ekranın üst üçte birine kaydırma (alt gezinme çubuğu altında kalmasın), `doa.only` testinde giriş animasyonlarının bitmesini bekleme, gereksiz tür dönüşümü kaldırma.
- Tarayıcıda elle denendi: ana sayfa, sihirbaz 1-2. adım (canlı eksik ipucu, hane sayacı), kapat ve taslağa devam, görevler, takip, profil.

## Açık / sonraki

- Kamera ve PDF seçimi gerçek telefonda denenmeli (tarayıcıda farklı çalışır).
- Gerçek API (`DoaApi`) bağlanınca sayılar ve listeler sunucudan gelecek; ekranlar değişmez.
- Açık tema görünümü ayrıca kontrol edilmeli (tasarım koyu temada yapıldı, renkler tema token'larından).
