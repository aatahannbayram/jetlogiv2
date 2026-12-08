# Solveline devir notu (Ruken)

**Tarih:** 02.12.2026 (güncelleme 08.12.2026)
**Kapsam:** Solveline'ı biz çağırırız (giden yön). Sesli asistanın bizi çağırması (AI agent) ve anket sonucu bu notun dışında. İkisi Hande'nin kararını bekliyor.

## Durum

Canlı mobil API `api-mobile.dijigoo.com` Ruken'in backend'i. Uygulama aramayı ve OTP'yi buraya gönderir:

- `POST /courier-tasks/{id}/call`: maskeli arama
- `POST /courier-tasks/{id}/otp` (`channel` SMS ya da IVR): teslim kodu

Bu yüzden Solveline'a giden istekler Ruken'in backend'inden çıkar. Bizim `apps/api` canlıda değil. Aşağıdaki format ve değerler 02.12.2026'da Solveline'a karşı denendi.

| Test | Sonuç |
|---|---|
| Token | Kabul edildi |
| Maskeli arama (OUTBOUND), 0212 hattı | İki telefon bağlandı (uniqueid 111-66975992382504.1) |
| 994 sesli OTP (DYNAMIC) | Telefon çalıyor, açılınca kapanıyor. Solveline'a soruldu |

## Ortam

```
SOLVELINE_CALL_BASE_URL=https://capi.ncvav.com
SOLVELINE_CALL_TOKEN=<Solveline'ın verdiği 32 karakter>
SOLVELINE_CALLER_ID=902129458966
SOLVELINE_FIRMA_ID=1
SOLVELINE_SMS_BASE_URL=https://smslogin.nac.com.tr:9588
SOLVELINE_SMS_USER / SOLVELINE_SMS_PASSWORD
SMS gönderen başlığı: JETLOGI
```

Numaralar 90 ile başlar, `+` yoktur. Token git'e yazılmaz. Sunucunun çıkış IP'si yurt dışındaysa Solveline'ın allowlist'ine bildirilmelidir.

## 1. Maskeli arama

`POST https://capi.ncvav.com/call/call`, header `token: <SOLVELINE_CALL_TOKEN>`

```json
{
  "application": "OUTBOUND",
  "destination": "<alıcı GSM>",
  "callerid": "902129458966",
  "responseurl": "<çağrı bitiş webhook adresi>",
  "variable": "<kendi oturum id'niz>",
  "vmdetect": "0",
  "caller": { "1": "<kurye GSM>" }
}
```

Önce kurye aranır. Kurye açınca alıcı aranır. Alıcının ekranında 0212 945 89 66 görünür. Başarılı yanıtta `callinfo[0].status` değeri `"1"` olur ve `uniqueid` döner; bu değeri oturuma kaydedin. Uygulama yanıtta `mode: ORIGINATED` bekler. Bu modda `tel:` açmaz ve yanıtta alıcının numarası olmamalıdır. Gövdede başka alan gönderilmez (`priority` yok).

## 2. Teslim kodu (OTP)

- **SMS:** `POST https://smslogin.nac.com.tr:9588/sms/create`, Basic auth. Gövde: `type: 1`, `sendingType: 0`, `number: 90…`, `sender: JETLOGI`.
- **Sesli (IVR 994):** Aynı `/call/call` isteği gönderilir. `application: "DYNAMIC"`, `destination: "994"`, `caller.1`: yalnızca alıcı (kurye bağlanmaz), `variable: "1@tr@<kod>"`, örneğin `1@tr@123456`.
  - Şu an Solveline tarafında kapanıyor. Düzelene kadar IVR başarısız olursa SMS ile gönderilmesi önerilir.
  - **08.12 güncelleme:** `apps/api/src/services/otp.ts` içindeki `deliverOtpCode` bunu yapar. `/call/call` hata verirse ya da `SOLVELINE_FIRMA_ID` boşsa aynı kod SMS ile gider. Kayıttaki `channel` `sms` olarak düzeltilir ve yanıtta `channel: "sms"` döner (alan isteğe bağlı, eski istemci etkilenmez). Testi `apps/api/test/otp-fallback.test.ts`.
  - Sınır: bugünkü arızada Solveline aramayı kabul ediyor (`status: "1"`), telefon çalıyor, açılınca kapanıyor. İstek anında hata olmadığı için otomatik düşüş bunu yakalamaz. Kurye bu durumda uygulamadan SMS ile yeniden ister. Kalıcı çözüm Solveline'ın 994 yönlendirmesini düzeltmesi.

## 3. Randevu bildirimi (IVR 993)

`application: "DYNAMIC"`, `destination: "993"`, `variable: "1@tr@<tarih>@<il / ilçe>"`

Örnek: `1@tr@22 Aralık 2026 Pazartesi@MALATYA / YESILYURT`. Boş alan ASCII `-` ile doldurulur. 911, 991 ve 992 kullanılmaz.

## 4. Çağrı bitişi ve ses kaydı

- Solveline, `responseurl`'e `originateresult` gövdesini POST eder. Alanlar: `uniqueid`, `variable`, `status`, `callduration`, `application`.
  - Adrese bir gizli `?token=` ekleyin ve gelen istekte bu token'ı kontrol edin.
  - Eşleştirmeyi `uniqueid` ile yapın. Aynı bildirim iki kez gelebilir; ikinci gelişte kayıt tekrar yazılmamalı.
- `status: ANSWER` ve `application: OUTBOUND` ise ses kaydını alın: `POST https://capi.ncvav.com/reports/getrecording`. Gövde: `{ startdate, enddate, uniqueid, recordingfile: "" }`. `startdate` ve `enddate` aramanın yapıldığı gün olmalı (İstanbul saati, YYYY-AA-GG). Yanıt `recording.recordurl` ve `lifetime` (dakika) içerir. Link süreli olduğu için kaydı hemen kendi depolamanıza kopyalayın.
- DYNAMIC (993/994) aramalarının kaydı kopyalanmaz.
- Kayıt dinleme ve saklama süresi KVKK onayı gelene kadar panelde açılmaz.

## Kontrol

Ekteki `apps/api/scripts/solveline-check.mjs` sunucuda çalıştırılır:

```
SOLVELINE_CALL_TOKEN=… SOLVELINE_CALLER_ID=902129458966 SOLVELINE_FIRMA_ID=1 node solveline-check.mjs
```

Script önce ayarları kontrol eder, sonra token'ı arama yapmadan doğrular. `TEST_GSM=905…` eklenirse o numaraya tek bir 994 test araması yapar. Ardından uygulamadan iki canlı test yapılır:

1. Bir görevde **Ara** düğmesine basılır. Önce kurye telefonu, sonra alıcı 0212 hattından çalmalı ve görüşme kaydı depolamaya düşmeli.
2. Teslim kodu SMS ile istenir. SMS JETLOGI başlığıyla gelmeli.

## Bu notun dışında (Hande)

Gelen yön Ruken'in santral API'sindedir: `https://api-ivr.dijigoo.com/api/ivr/v1` (sözleşme `/swagger/santral.yaml`). Tokensız istek 401 döner (08.12'de tekrar doğrulandı). Bu repodaki `apps/api` `/v1/ivr/*` uçları eski taslaktır, kullanılmaz.

- **AI agent:** `POST /calls/{callId}/handoff` ve `/outcome`. Açık kararlar `docs/10-jetlogi-ai-santral-kararlar.md` dosyasında.
- **Anket:** `POST /calls/{callId}/survey`. Soru seti ve cevaptan sonra ne olacağı belli değil.
