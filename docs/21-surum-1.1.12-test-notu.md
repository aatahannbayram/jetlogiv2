# Dijigoo 1.1.12 (2017) test notu

15 Aralık 2026. Dal `feat/doa-saha`. Kod henüz commit'lenmedi; testten sonra commit'lenecek.

## Nereden açılır

| Kanal | Adres |
|---|---|
| Web | https://uygulama.dijigoo.com |
| Android, herkese açık | https://uygulama.dijigoo.com/indir/dijigoo-kurye.apk (sayfa: https://uygulama.dijigoo.com/indir/index.html) |
| Android, Firebase | Release 1mde0rgiobke8, 8 @dijigoo.com test kullanıcısına gönderildi |
| APK dosyası | `~/Developer/dijigoo-apk/dijigoo-1.1.12-2017.apk` (1.1.11'in üstüne, silmeden kurulur) |

Not: `https://uygulama.dijigoo.com/indir/` (sonunda index.html olmadan) sunucu ayarı yüzünden web uygulamasını açıyor. Ruken'in Caddy ayarında düzeltilmeli.

## Test hesapları

Şifreler bu dosyaya yazılmaz (repoya girer); ayrıca paylaşılır.

| Hesap | Tip | Ne için |
|---|---|---|
| demosube@dijigoo.com | İş ortağı (acente DEMOSUBE) | Madde 4, Kurye Ekle |
| demokurye1@dijigoo.com, demokurye2@dijigoo.com, demokurye3@dijigoo.com | Kurye | Kurye akışı; DOA yetkisi açıksa madde 1, 2, 3, 5 |

Bu hesaplar 19 Kasım 2026'da açıldı ve bu sürümle yeniden denenmedi. DOA yetkisinin açık olduğu doğrulanmadı. DOA menüsü görünmüyorsa hesapta yetki kapalıdır (Ruken açar).

## Dikkat

- Canlı ortamdır. DOA ziyaretleri ve başvuruları silinemez. Tabela adına `TEST` yazın.
- Kurye Ekle gerçek SMS daveti gönderir. Kendi numaranızı kullanın.
- Ziyaret saati en fazla 48 saat geriye kabul edilir. İnternetsiz kayıtları aynı gün içinde gönderin.

## Bu sürümde neler var

### 1. İl, ilçe, mahalle araması (1.1.11'de geldi)

Türkçe harfe duyarsız. İ ve I düz i sayılır.

1. DOA Saha > Yeni ziyaret > adres adımı.
2. İl kutusunda `ista` yazın. Beklenen: İstanbul çıkar.
3. İlçe ve mahallede de deneyin (ör. `cey` > Ceyhan).

### 2. Telefon biçimi (1.1.11'de geldi)

1. Yetkili adımında Cep telefonuna 15 hane yazmayı deneyin. Beklenen: 11 hanede durur.
2. `05` ile başlayan 11 hane: yeşil tik ve `(0532) 123 45 67` önizlemesi çıkar.
3. `0323...` gibi 11 hane: tik çıkmaz.
4. İşyeri telefonu boş bırakılabilir. Doluysa aynı kural.

### 3. Mahalle listesi takılmıyor (1.1.11'de geldi)

1. Mahallesi olmayan bir ilçe seçin. Beklenen: mahalle elle yazılır.
2. Sonra Adana > Ceyhan seçin. Beklenen: mahalle yeniden listeden seçilir.

### 4. Kurye Ekle (1.1.11'de geldi)

1. İş ortağı girişi > Kuryeler > Kurye Ekle. Beklenen: form açılır.
2. Kendi numaranızla davet gönderin. Beklenen: "Davet gönderildi", yeni kurye listede görünür.
3. Aynı numarayla tekrar deneyin. Beklenen: sunucunun hata cümlesi görünür, "Merkez bağlantısı bekleniyor" yazmaz.

### 5. Ziyaret edildi, üyelik yapılamadı (yeni)

Başvuru alınmayan işletme ziyareti artık bir nedenle ve tabela fotoğrafıyla kaydedilir. Neden listesi sunucudan gelir (9 neden).

1. DOA Saha > Yeni ziyaret. İlk adımın altındaki "Ziyaret edildi, üyelik yapılamadı" düğmesine basın.
2. Tabela adını yazın, bir neden seçin.
3. "İşletme kapalı", "Yetkili yok", "Evrak hazır değil" seçilince Tekrar ziyaret günü istenir (Yarın, 3 gün sonra, 1 hafta sonra ya da tarih).
4. "Diğer" seçilince not zorunlu olur.
5. Tabela fotoğrafını çekin. Fotoğraf olmadan kayıt olmaz.
6. Ziyareti Kaydet. Beklenen: "Ziyaret ve tabela fotoğrafı kaydedildi."
7. Ana sayfada "Ziyaretlerim" bölümünde kayıt, nedeni ve fotoğraf durumuyla görünür. "Tümü" ile geçmiş açılır.

İnternetsiz deneme:

1. Uçak modunda aynı akışı tamamlayın. Beklenen: "Ziyaret ve fotoğraf telefonda kayıtlı, bağlantı gelince gönderilecek."
2. İnterneti açın, uygulamaya dönün. Beklenen: önce ziyaret, sonra fotoğraf gider; "bekliyor" uyarısı kalkar.

Fotoğraf eksik ziyaret (panelde fotoğrafsız görünen kayıt varsa):

1. Ana sayfada "N ziyarette tabela fotoğrafı eksik" uyarısı çıkar.
2. Ziyaretlerim > kart > Fotoğraf ekle. Beklenen: "Tabela fotoğrafı var" olur. Ziyaretten 7 gün geçtiyse düğme çıkmaz.

## Geri bildirim

Sorunları ekran görüntüsü, hesap tipi ve saatle birlikte iletin.
