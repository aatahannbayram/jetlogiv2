# Solveline SMS / CALL / IVR

Cift yonlu entegrasyon. Biz Solveline'i SMS, click-to-call, DYNAMIC IVR ve
kayit icin cagiririz; sesli asistan gonderi sorgu ve ticket icin santral
API'sini (`api-ivr.dijigoo.com`) cagirir.

Canlida giden istekler Ruken'in backend'inden (`api-mobile.dijigoo.com`,
`courier-tasks/{id}/call` ve `/otp`) cikar. Asagidaki `apps/api` yollari ayni
format icin referanstir. Ruken devir notu: `docs/18-solveline-ruken-devir.md`.

Secret, Postman koleksiyonu ve canli token git'e girmez. Degerler yalniz
ortam degiskeninde (`.env`). Yerel/demo varsayilan saglayici `mock`.

## Outbound (biz -> Solveline)

| Is | Host | Auth |
|---|---|---|
| SMS `/sms/create` | `smslogin.nac.com.tr:9588` | HTTP Basic (`SOLVELINE_SMS_USER` / `SOLVELINE_SMS_PASSWORD`) |
| CALL `/call/call`, kayit `/reports/getrecording` | `capi.ncvav.com` | header `token` (`SOLVELINE_CALL_TOKEN`) |

Gonderen basligi **JETLOGI**, DID **902129458966**.

### SMS / OTP

`SMS_PROVIDER=solveline` iken `OtpService` ayni `SmsProvider.send` yolunu kullanir.
Govde: `type:1`, `sendingType:0`, `number` = 90… (arti yok), `sender` env'deki
`SMS_SENDER_ID`.

### Click-to-call (`POST /v1/tasks/:id/call`)

Kurye **Ara** der.

- `caller.1` = kurye GSM (ilk bacak)
- `destination` = alici GSM (kurye acinca)
- `callerid` = arayan hat (0212 945 89 66)
- `variable` = `masked_call_sessions.id`
- `responseurl` = `SOLVELINE_CALL_WEBHOOK_URL` (+ `token` query)

Anlik yanit `callinfo[0].uniqueid`, `status: "1"` = kuyruga alindi. Degilse
`UPSTREAM_UNAVAILABLE` (503). `uniqueid` oturuma yazilir.

Mobil sozlesme: `mode: originated`. Uygulama `tel:` acmaz; snackbar
"Sizi ve aliciyi ariyoruz". Alici MSISDN elsete hicbir zaman donmez.
`MASKED_CALL_PROVIDER=mock` iken `mode: dial` (eski `tel:` yolu).

### Webhook ve kayit

`POST /v1/webhooks/solveline/call?token=…` (`SOLVELINE_WEBHOOK_SECRET`).
HMAC yok. Eslesme: `uniqueid` veya `variable`. Idempotent.

Ses kaydi yalniz cift tarafli diyalog: kurye click-to-call (OUTBOUND) ve
AI gorusmesi. `application=DYNAMIC` (993/994) icin `getrecording` yok;
Solveline CDR/log tutar, ses dosyasi yok. 993/994 metninde "kaydedilir"
denmez.

OUTBOUND `status: ANSWER` sonrasi `getrecording`: `uniqueid` **ve**
`startdate` = `enddate` = cagri gunu (Europe/Istanbul). Azami aralik 1 ay.
Donen URL sureli; hemen S3'e kopyalanir. Kayit kurye uygulamasina gitmez.

Webhook URL bos olsa bile originate calisir; bitis o zaman bu kanaldan
gelmez. IVR orneklerinde `responseurl` bos; biz kendi webhook'umuzu
yine gonderebiliriz (log), ses kopyalanmaz.

### DYNAMIC IVR (993 / 994)

Solveline acti (2026-09). `caller.1` **yalniz alici**. Kurye koprulenmez.
Ayraç `@`. Destination **993** randevu, **994** kapi OTP (dogrulama kodu).
**911 / 991 / 992'ye dokunulmaz.**

JetLogi hesabinda `firmaId=1` (Solveline verdi). Eski paylasilan listede
1=vodafone idi; bu hesapta JetLogi=1. Dest 911 kullanilmaz.

**993 randevu** `1@tr@{tarih}@{il / ilce}`

*Merhaba, JetLogi. {tarih} tarihinde {il ilce} bolgesine teslimatimiz var.
Kuryemiz yola ciktiginda sizi arayacagiz. Iyi gunler.*

Ornek `variable`: `1@tr@22 Nisan 2026 Pazartesi@MALATYA / YESILYURT`

**994 kapi OTP** `1@tr@{kod}`

*Merhaba, JetLogi teslimat kodunuz. Kod: {rakam rakam}. Bu kodu kuryenizle
paylasin.*

Ornek `variable`: `1@tr@123456`

`callerid` `902129458966`. Bos slot ASCII tire `-` (U+2014 yok).
993 kendi GSM ile test edilebilir.

`SOLVELINE_FIRMA_ID` bossa IVR kapalidir (canlida `1`). OTP kanal `ivr`
bu client'i cagirir. Firma id yoksa 503.

### Santral anonsu (inbound)

Numara arandiginda arayana bu kayit dinletilir: `docs/audio/jetlogicmgiris.wav` cagri merkezi, `docs/audio/jetlogimerkezgrs.wav` merkez. `docs/12-santral-anons.md` yalniz ne dendiginin notu. 993 / 994 `variable` ve `shouldCopyRecording` degismez. DYNAMIC IVR sesi yine kopyalanmaz.

## Inbound (Solveline -> Dijigoo): santral API

Sesli asistan ve IVR artik **Ruken'in santral API'sine** baglanir. Bu repodaki
`apps/api` icindeki `/v1/ivr/*` uclari (`kurye.dijigoo.com/api/mobile`) eski
taslaktir, canlida yoktur ve kullanilmaz.

| Ortam | Taban |
|---|---|
| Canli | `https://api-ivr.dijigoo.com/api/ivr/v1` |

Sozlesme: `https://api-ivr.dijigoo.com/swagger/` (`santral.yaml`, 02.12.2026'da
v1.3.2) ve `santral-guide.html`. Alan ve kural detayi icin tek kaynak orasidir;
burada kopyasi tutulmaz.

Kimlik: her istekte `Authorization: Bearer <token>`. Token'i Dijigoo (Ruken)
uretir ve Solveline'a git disi kanaldan verir; istenirse santral cikis IP'leri
izin listesine alinir. Tokensiz istek `401` JSON doner (yayin kontrolu).

| Uc | Is | Durum |
|---|---|---|
| `GET /shipments?phone=` | Numaraya kayitli gonderiler (acik olanlar once, en fazla 10) | |
| `GET /shipments/{reference}` | Gonderi detayi; `callerPhone` / `verifyName` / `verifyDistrict` ile dogrulama seviyesi | |
| `POST /shipments/{reference}/tickets` | Talep: `expedite`, `support`, `complaint`, `delivery_issue`, `address`, `redelivery`, `cancel` | |
| `POST /calls/{callId}/handoff` | Canli temsilciye devir ozeti | AI agent, Hande karari bekliyor |
| `POST /calls/{callId}/outcome` | AI gorusme sonucu | AI agent, Hande karari bekliyor |
| `POST /calls/{callId}/survey` | Gorusme sonu anketi | Anket, Hande karari bekliyor |
| `POST /contact-preferences` | Beni aramayin | |

Ilkeler (sozlesmede ayrintili): kurye telefonu, alicinin telefonu, adi ve
ilcesi donmez; `slotEndAt` kesin saat degil son tarihtir; dogrulama seviyesi
yetmezse detay donmez (`detailHidden: true`).

## Tokenlar

Degerler git'e, dokumana ve sohbete yazilmaz; yalniz sunucu env'inde durur.

| Token | Yon | Kim uretir / nerede | Durum |
|---|---|---|---|
| `SOLVELINE_CALL_TOKEN` | Biz -> Solveline (`capi.ncvav.com`, header `token`) | Solveline verir; Ruken'in backend env'i | 02.12.2026 yenilendi (32 karakter). Aramasiz dogrulandi; 0212 hattiyla OUTBOUND test basarili |
| Santral Bearer | Solveline -> Dijigoo (`api-ivr.dijigoo.com`) | Dijigoo (Ruken) uretir, Solveline'a verir | api-ivr tarafinda; bu repoda yok |
| `SOLVELINE_WEBHOOK_SECRET` | Solveline -> cagri bitis webhook'u (`?token=`) | Biz uretiriz | Webhook'u isleyen backend'de |
| SMS Basic (`SOLVELINE_SMS_USER` / `_PASSWORD`) | Biz -> Solveline SMS | Solveline verir | Degismedi |

Token dogrulama (arama yapmaz): `node apps/api/scripts/solveline-check.mjs`.
Sahte uniqueid ile `getrecording`: dogru token `File not found`, yanlis token
`Auth Error` doner.

## Ortam

| Degisken | Rol |
|---|---|
| `SMS_PROVIDER` / `MASKED_CALL_PROVIDER` | `mock` (varsayilan) veya `solveline` |
| `SMS_SENDER_ID` | Canlida `JETLOGI` |
| `SOLVELINE_SMS_*` | SMS host + Basic |
| `SOLVELINE_CALL_TOKEN` | Ses token (prod, suresiz; 02.12.2026 yenilendi) |
| `SOLVELINE_CALL_WEBHOOK_URL` / `SOLVELINE_WEBHOOK_SECRET` | Bitis POST |
| `SOLVELINE_CALLER_ID` | `902129458966` |
| `SOLVELINE_FIRMA_ID` | Canlida `1` (Solveline). Bos = IVR kapali |
| `SOLVELINE_IVR_APPOINTMENT_DEST` / `SOLVELINE_IVR_OTP_DEST` | 993 / 994 |
| `SOLVELINE_INBOUND_TOKEN` | Eski `apps/api` inbound Bearer (canli santral token'i api-ivr tarafinda) |
| `SOLVELINE_INBOUND_CIDRS` | Solveline cikis IPv4/CIDR (virgul). Bos = IP kontrolu yok |

**IP allowlist (iki yon):**
- Onlar bizi cagirir: canlida api-ivr izin listesi; eski `apps/api` icin `SOLVELINE_INBOUND_CIDRS`.
- Biz onlari cagiririz (SMS/CALL, yurt disi IP): **prod ve staging cikis IP'lerimizi Solveline'a bildirin.** Token suresiz; TR IP serbest, yurt disi allowlist sart. Deger bu repoda tutulmaz.

P0 contract: `packages/contracts/test/ivr-guardrails.test.ts` (T02, T04, T11).

JetLogi karar listesi: [`docs/10-jetlogi-ai-santral-kararlar.md`](10-jetlogi-ai-santral-kararlar.md).

Kod: `packages/core/src/solveline-sms.ts`, `solveline-call.ts`;
`apps/api/src/routes/task.ts` (originate), `solveline-webhook.ts`, `ivr.ts`.

## Bilincli disarida

- Postman secret'lari
- Netgsm silmek
- Gelen SMS is kurali
- Prod token ile rastgele musteri aramak (yalniz kendi GSM)
- Destination `911` / `991` / `992` ile JetLogi prod IVR
- IVR (993/994) icin `getrecording` / S3 ses
- Metin ve `variable` icinde U+2014
- WebRTC; panel kayit oynatici (S3 yeterli)

Acik: 993 kendi GSM test; AI gorusmesinde kayit + bildirim (Hande M10).
