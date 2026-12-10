import 'package:flutter/widgets.dart';

import 'models.dart';

/// Türkçe "i" → "İ". Dart [String.toUpperCase] Unicode varsayılanıyla "IADE" üretir.
String localeUpper(String value, String locale) {
  if (locale.startsWith('tr')) {
    return value.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();
  }
  return value.toUpperCase();
}

class L10n {
  const L10n(this.code);

  final String code;

  bool get isEn => code == 'en';

  String _t(String tr, String en) => isEn ? en : tr;

  static L10n of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<L10nScope>()?.l10n ??
        const L10n('tr');
  }

  String greeting(int hour) {
    if (hour < 6) return _t('İyi geceler', 'Good night');
    if (hour < 12) return _t('Günaydın', 'Good morning');
    if (hour < 18) return _t('İyi günler', 'Good afternoon');
    return _t('İyi akşamlar', 'Good evening');
  }

  String stepOf(int current, int total) =>
      _t('Adım $current/$total', 'Step $current/$total');
  String get skip => _t('Atla', 'Skip');
  String get continueLabel => _t('Devam', 'Continue');
  String get done => _t('Tamam', 'Done');
  String get cancel => _t('Vazgeç', 'Cancel');
  String get send => _t('Gönder', 'Send');
  String get usePhoto => _t('Kullan', 'Use');
  String get retake => _t('Tekrar çek', 'Retake');
  String get clear => _t('Temizle', 'Clear');
  String get call => _t('Ara', 'Call');
  String get photo => _t('Foto', 'Photo');
  String get signature => _t('İmza', 'Signature');
  String get all => _t('Tümü', 'All');

  String get onboard1Kicker =>
      _t('Duraklar', 'Stops');
  String get onboard1Title =>
      _t('Sıradaki durağın hep en üstte.', 'Your next stop is always on top.');
  String get onboard1Body =>
      _t('Kartta alıcının adı, adresi ve teslim saati yazar.', 'The card shows the recipient, the address and the delivery time.');
  String get onboard2Kicker =>
      _t('Rota', 'Route');
  String get onboard2Title =>
      _t('Durakları haritada sırayla gör.', 'See your stops in order on the map.');
  String get onboard2Body =>
      _t('Yol tarifine dokun, telefonunun haritası açılsın.', 'Tap Directions to open your phone\'s maps.');
  String get onboard3Kicker =>
      _t('Teslim', 'Delivery');
  String get onboard3Title =>
      _t('Fotoğraf ve kodla teslim et.', 'Deliver with a photo and a code.');
  String get onboard3Body =>
      _t('Kapının fotoğrafını çek, alıcının kodunu gir. Bunlar olmadan teslim bitmez.', 'Take a door photo and enter the recipient\'s code. Without them the delivery can\'t be closed.');
  String get onboard4Kicker =>
      _t('Zimmet', 'Pickup');
  String get onboard4Title =>
      _t('Paketleri okutarak teslim al.', 'Scan parcels to take them over.');
  String get onboard4Body =>
      _t('İş ortağında barkodları okut. Eksik ya da fazla paket varsa uygulamaya yaz.', 'Scan the barcodes at the partner. If a parcel is missing or extra, note it in the app.');
  String get onboard5Kicker =>
      _t('Vardiya', 'Shift');
  String get onboard5Title =>
      _t('Giriş yapınca işe hazırsın.', 'Sign in and you\'re ready to work.');
  String get onboard5Body =>
      _t('Günü ana sayfadaki Gün sonu düğmesiyle bitir.', 'Finish the day with End day on the home screen.');
  String get subeOnboard1Kicker =>
      _t('İş Ortağı', 'Partner');
  String get subeOnboard1Title =>
      _t('Günün işi tek ekranda.', 'Today\'s work on one screen.');
  String get subeOnboard1Body =>
      _t('Dağıtılacak, zimmetteki ve stoktaki paketleri ayrı kutularda görürsün.', 'To-deliver, assigned and stock parcels each have their own box.');
  String get subeOnboard2Kicker =>
      _t('Zimmet', 'Assign');
  String get subeOnboard2Title =>
      _t('Gönderiyi kuryeye ver.', 'Hand shipments to a courier.');
  String get subeOnboard2Body =>
      _t('Gönderileri seç, müsait kuryeyi ata. Kurye kabul edince zimmet geçer.', 'Select shipments and pick an available courier. Custody moves once they accept.');
  String get subeOnboard3Kicker =>
      _t('Stok', 'Stock');
  String get subeOnboard3Title =>
      _t('Stok ayrı tutulur.', 'Stock is kept separate.');
  String get subeOnboard3Body =>
      _t('Sayım ve koliler iş ortağı stoğu içindir, kuryeye giden gönderilerle karışmaz.', 'Counts and parcels are partner stock and never mix with courier shipments.');
  String get tipHomeTitle => _t('Bugünün özeti', 'Today at a glance');
  String get tipHomeBody => _t('Kartlarda elindeki paketler ve teslimatların var. Barkod okutmak için alttaki düğmeyi kullan.', 'Cards show the parcels you hold and your deliveries. Use the button below to scan.');
  String get tipGotIt => _t('Anladım', 'Got it');
  String get kpiOnMe => _t('Üzerime', 'On me');
  String get kpiDone => _t('Tamamlanan', 'Done');
  String get kpiFailed => _t('Olmadı', 'Failed');
  String get kpiLeft => _t('Kalan', 'Left');
  String get kpiLeftHint => _t('kalan durak', 'stops left');
  String get kpiAppt => _t('Randevu', 'Booked');
  String get kpiReturn => _t('İade', 'Return');
  String get kpiSla => _t('Geciken', 'Late');
  String get eodTitle => _t('Gün sonu', 'End of day');
  String get eodOpen => _t('Açık görev', 'Open tasks');
  String get eodReturn => _t('Geri teslim', 'Return to partner');
  String get eodSync => _t('Bekleyen kayıt', 'Waiting to send');
  String get eodClose => _t('Vardiyayı bitir', 'Finish shift');
  String get acceptCustody => _t('Zimmeti kabul et', 'Accept custody');
  String get discrepancy => _t('Uyuşmazlık', 'Discrepancy');
  String get discrepancyNote => _t('Eksik / fazla notu', 'Missing / extra note');
  String get discrepancySave => _t('Uyuşmazlığı kaydet', 'Save discrepancy');
  String get sos => _t('SOS', 'SOS');
  String get sosHint => _t('Acil durum. Bağlantı yoksa telefonla ara.', 'Emergency. If offline, call by phone.');
  String get sosCall => _t('Acil ara', 'Call emergency');
  String get availableStatus => _t('Müsait', 'Available');
  String get assignToCourier => _t('Kuryeye zimmetle', 'Assign to courier');
  String get pickCourier => _t('Kurye seç', 'Pick courier');
  String get confirmAssign => _t('Zimmeti oluştur', 'Create assignment');
  String get reassign => _t('Kurye değiştir', 'Change courier');
  String get reason => _t('Neden', 'Reason');
  String get stockIn => _t('Giriş', 'Receive');
  String get stockToCourier => _t('Kuryeye ver', 'To courier');
  String get stockFromCourier => _t('Geri al', 'Take back');
  String get addUncoded => _t('Barkodsuz ekle', 'Add without barcode');
  String get newPackage => _t('Yeni koli', 'New parcel');
  String get closePackage => _t('Koliyi kapat', 'Close parcel');
  String get dispatchNow => _t('Sevk et', 'Dispatch');
  String get startCount => _t('Sayımı başlat', 'Start count');
  String get pauseCount => _t('Duraklat', 'Pause');
  String get countDiff => _t('Fark', 'Difference');
  String get branchEodTitle => _t('İş ortağı gün sonu', 'Partner close-out');
  String get scanAction => _t('Barkod Okut', 'Scan');
  String get filterWaiting => _t('Zimmet Bekleyen', 'Awaiting assign');
  String get filterOut => _t('Dağıtımda', 'In field');
  String get filterFailed => _t('Teslim Edilemedi', 'Failed');
  String get filterBooked => _t('Randevulu', 'Appointment');
  String get filterReturn => _t('İade Bekleyen', 'Return pending');
  String get filterSla => _t('Gecikme riski', 'At risk');
  String get kpiToday => _t('Bugün dağıtılacak', 'Due today');
  String get kpiAssigned => _t('Zimmetlenen', 'Assigned');
  String get kpiWaiting => _t('Zimmet bekleyen', 'Unassigned');
  String get kpiInField => _t('Dağıtımda', 'In field');
  String get kpiCompleted => _t('Tamamlanan', 'Completed');
  String get kpiDelivered => _t('Teslim', 'Delivered');
  String get kpiUndelivered => _t('Teslim edilemedi', 'Failed');
  String get kpiOpen => _t('Açık', 'Open');
  String get kpiReturnPend => _t('İade bekleyen', 'Return pending');
  String get kpiSlaRisk => _t('Gecikme riski', 'At risk');
  String get kpiActiveCouriers => _t('Aktif kurye', 'Active couriers');
  String get kpiBranchStock => _t('İş ortağı stoğu', 'Partner stock');
  String get perfInstant => _t('Anlık', 'Now');
  String get perfDay => _t('Günlük', 'Daily');
  String get perfMonth => _t('Aylık', 'Monthly');
  String get inQueue => _t('Sırada', 'Queued');
  String get fourStops => _t('4 durak', '4 stops');
  String get doorPhoto => _t('Kapı fotoğrafı', 'Door photo');

  String get startShiftCta => _t('Vardiyaya başla', 'Start shift');
  String get showActivation => _t('Aktivasyonu göster', 'Show activation');
  String get courierLoginCta => _t('Kurye girişi', 'Courier sign in');
  String get subeLoginCta => _t('İş ortağı girişi', 'Partner sign in');
  String get openDemo => _t('Demoyu aç', 'Open demo');
  String get updateApp => _t('Uygulamayı güncelle', 'Update the app');
  String get todayStopsGuney => _t('Bugünün durakları Güney’de.', 'Today’s stops are in Güney.');
  String get todayFieldHint => _t(
    'Telefonunu doğrula; bugünün durakları sunucudan gelir.',
    'Verify your phone; today’s stops come from the server.',
  );
  String openStops(int n) => _t('$n açık durak', '$n open stops');
  String openInQueue(int n, String name) =>
      _t('$n açık · sırada $name', '$n open · next $name');
  String get panelSessionOn => _t('Giriş yapıldı', 'Signed in');
  String get panelSessionOff =>
      _t('Oturumun kapandı, tekrar giriş yap', 'Signed out, sign in again');
  String get retryNow => _t('Yeniden dene', 'Try again');
  String get panelTasksFailed =>
      _t('Görevler alınamadı.', 'Could not load tasks.');
  String get stopGone => _t('Bu durak artık listede yok.', 'This stop is no longer on the list.');

  String get welcomeShift => _t('Vardiyana hoş geldin', 'Welcome to your shift');
  String get guestTitle => _t('Hoş geldin', 'Welcome');
  String get guestHint =>
      _t('Kendi hesabınla giriş yap', 'Sign in with your own account');
  String get welcomeBody => _t(
    'Telefonunla giriş yap, vardiyayı aç ve rotan hazır olsun.',
    'Sign in with your phone, open the shift, and your route is ready.',
  );
  String get loginTagline =>
      _t('Dijital Teslimat Yönetimi', 'Digital Delivery Management');
  String get loginIdentifierHint =>
      _t('Telefon No / E-posta', 'Phone / Email');
  String get smsLogin => _t('SMS kodu ile gir', 'Sign in with SMS');
  String get passwordLogin => _t('Şifre ile gir', 'Sign in with password');
  String get loginSmsTile => _t('SMS Kodu', 'SMS code');
  // Teslim v1.1 giriş ekranı (referans/app-*.png)
  String get sloganLead => _t('Dijital çağın ', 'The logistics power ');
  String get sloganAccent => _t('lojistik gücü', 'of the digital age');
  String get roleLabel => _t('Giriş türü', 'Sign-in type');
  String get rolePartner => _t('İş Ortağı', 'Partner');
  String get roleCourier => _t('Kurye', 'Courier');
  String get phoneOrEmail => _t('Telefon veya e-posta', 'Phone or email');
  String get loginSmsMethod => _t('SMS kodu', 'SMS code');
  String get loginBiometricMethod => _t('Biyometrik giriş', 'Biometric');
  String get loginQrMethod => _t('QR kod', 'QR code');
  String get loginMethodSoon => _t(
    'Bu giriş yöntemi yakında açılacak. Şimdilik şifre ile giriş yapın.',
    'This sign-in method is coming soon. Use your password for now.',
  );
  String get loginSmsPartnerOff => _t(
    'SMS kodu ile giriş yalnız kurye hesaplarında açık.',
    'SMS sign-in is available for courier accounts only.',
  );
  String get usePasswordInstead => _t('Şifre ile giriş', 'Use password');
  String get secureLogin => _t('Güvenli giriş', 'Secure sign-in');
  String get loginSignIn => _t('Giriş yap', 'Sign in');
  String get rememberMeShort => _t('Beni hatırla', 'Remember me');
  String get forgotPasswordShort => _t('Şifremi unuttum', 'Forgot password');
  String get resetTitle => _t('Şifre yenileme', 'Reset password');
  String get resetBody => _t(
    'İş ortağı hesabının e-posta adresini yaz. Kayıtlıysa şifre yenileme bağlantısı gönderilir. Bağlantı 30 dakika geçerli; yeni şifreyi açılan sayfada belirleyip buradan giriş yaparsın.',
    'Enter your partner account email. If it is registered, a reset link is sent. The link is valid for 30 minutes; set the new password on the page it opens, then sign in here.',
  );
  String get resetSend => _t('Bağlantı gönder', 'Send link');
  String get resetEmailOnly => _t(
    'Şifre yenileme yalnız e-posta adresiyle yapılır. Telefon numarası kabul edilmiyor.',
    'Password reset works with an email address only, not a phone number.',
  );
  String get resetEmailInvalid =>
      _t('Geçerli bir e-posta adresi yaz.', 'Enter a valid email address.');
  String get resetSentFallback => _t(
    'Bu e-posta kayıtlıysa şifre yenileme bağlantısı gönderildi.',
    'If this email is registered, a reset link has been sent.',
  );
  String get courierResetBody => _t(
    'Kayıtlı telefonunu ya da e-postanı yaz. Kayıtlı telefonuna 6 haneli kod gönderilir; kodla yeni şifreni belirlersin.',
    'Enter your registered phone or email. A 6 digit code is sent to your registered phone; use it to set a new password.',
  );
  String get courierResetSendCode => _t('Kod gönder', 'Send code');
  String courierResetCodeSent(String? maskedPhone) => maskedPhone == null
      ? _t(
          'Hesap kayıtlıysa kayıtlı telefonuna kod gönderildi.',
          'If the account is registered, a code was sent to its phone.',
        )
      : _t(
          'Kod $maskedPhone numarasına gönderildi.',
          'Code sent to $maskedPhone.',
        );
  String get courierResetCode => _t('6 haneli kod', '6 digit code');
  String get courierResetSave => _t('Şifreyi yenile', 'Reset password');
  String get courierResetNewCode => _t('Yeni kod iste', 'Request a new code');
  String get courierResetCodeShape =>
      _t('Kod 6 haneli olmalı.', 'The code must be 6 digits.');
  String get courierResetDone => _t(
    'Şifren yenilendi. Yeni şifrenle giriş yapabilirsin.',
    'Your password was reset. Sign in with the new password.',
  );
  String get resetFailed => _t(
    'Bağlantı gönderilemedi. Biraz sonra tekrar dene.',
    'The link could not be sent. Try again shortly.',
  );
  String get loginPasswordTile => _t('Şifre', 'Password');
  String get signInCta => _t('Giriş Yap', 'Sign in');
  String get forgotPassword => _t('Şifremi Unuttum?', 'Forgot password?');
  String get rememberMe => _t('Beni Hatırla', 'Remember me');
  String get idKindPhone => _t('Telefon', 'Phone');
  String get idKindEmail => _t('E-posta', 'Email');
  String get secureLoginSsl => _t('Güvenli Giriş (SSL)', 'Secure sign-in (SSL)');
  String get goToPermissions => _t('İzinlere geç', 'Continue to permissions');
  String get otherAccount => _t('Başka hesapla gir', 'Use another account');
  String get enterPanel => _t('Panele gir', 'Sign in to panel');
  String get signingIn => _t('Giriş…', 'Signing in…');
  String get sendCode => _t('Doğrulama kodu gönder', 'Send verification code');
  String get verifyCode => _t('Kodu doğrula', 'Verify code');
  String get phoneNumber => _t('Telefon numarası', 'Phone number');
  String get rememberDevice => _t('Bu cihazı hatırla', 'Remember this device');
  String get askFourDigit =>
      _t('Alıcıdan 6 haneli kodu isteyin', 'Ask the recipient for the 6-digit code');
  String get signHere => _t('Parmağınla imzala', 'Sign with your finger');
  String get codeNotDelivery => _t(
    'Kod sizin telefonunuza gider. Teslim kodu değil.',
    'The code goes to your phone. It is not the delivery code.',
  );
  String get panelReadyHint => _t(
    'İzinlere geç, sonra vardiyayı aç.',
    'Continue to permissions, then open the shift.',
  );
  String get loginFieldsRequired => _t(
    'Telefon veya e-posta ile şifreni gir.',
    'Enter your phone or email and password.',
  );
  String get loginPhoneRequired =>
      _t('Telefon numaranı gir.', 'Enter your phone number.');
  /// Tanınmayan giriş hatası: sunucu mesajı ya da genel metin, koduyla.
  String loginFailedWith(String message, String? code) =>
      code == null || code.isEmpty ? message : '$message ($code)';
  String get loginFailed => _t(
    'Giriş olmadı. Bilgileri kontrol et.',
    'Sign-in failed. Check the details.',
  );

  /// Sunucunun giriş hata koduna göre metin; tanınmayan kodda [fallback].
  String loginError(
    String? code, {
    int? remainingAttempts,
    DateTime? lockedUntil,
    required String fallback,
  }) {
    switch (code) {
      case 'ACCOUNT_TEMPORARILY_LOCKED':
        if (lockedUntil == null) {
          return _t(
            'Çok fazla hatalı deneme. 15 dakika sonra tekrar dene.',
            'Too many failed attempts. Try again in 15 minutes.',
          );
        }
        final at = lockedUntil.toLocal();
        final time =
            '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
        return _t(
          'Çok fazla hatalı deneme. Saat $time\'den sonra tekrar dene.',
          'Too many failed attempts. Try again after $time.',
        );
      case 'INVALID_CREDENTIALS':
        if (remainingAttempts == null) return fallback;
        return _t(
          'Bilgiler hatalı. $remainingAttempts deneme hakkın kaldı.',
          'Wrong details. $remainingAttempts attempts left.',
        );
      case 'ACCOUNT_NOT_ACTIVATED' || 'PASSWORD_NOT_SET':
        return _t(
          'Hesabın henüz açılmamış. E-postana gelen bağlantıyla şifreni belirle.',
          'Your account is not set up yet. Use the link in your email to set a password.',
        );
      case 'ACCOUNT_NOT_ACTIVE':
        return _t(
          'Hesabın kapalı. Yetkilinle görüş.',
          'Your account is inactive. Contact your manager.',
        );
      case 'NO_ACTIVE_AGENCY_ACCESS' || 'AGENCY_ACCESS_DENIED':
        return _t(
          'Bu iş ortağına yetkin yok.',
          'You have no access to this partner.',
        );
      default:
        return fallback;
    }
  }

  String get panelUnavailable =>
      _t('Panel şu an ulaşılmıyor.', 'The panel is unavailable right now.');
  String get codeMismatch =>
      _t('Kod eşleşmedi. Yeniden deneyin.', 'Code did not match. Try again.');
  String get activationSendFailed => _t(
    'Kod gönderilemedi. Numarayı kontrol et.',
    'Could not send the code. Check the number.',
  );
  String get waitToResend => _t(
    'Yeni kod için biraz bekle.',
    'Wait a moment before requesting a new code.',
  );
  String waitToResendIn(int seconds) => _t(
    'Yeni kodu $seconds sn sonra isteyebilirsin.',
    'You can request a new code in $seconds s.',
  );
  String get proofPhotoRequired => _t(
    'Bu gerekçe için kapı fotoğrafı zorunlu.',
    'A door photo is required for this reason.',
  );
  String get supportHint => _t(
    'Sorun mu var? İş ortağı yöneticine ulaş',
    'Need help? Contact the partner manager',
  );

  String get devicePermissions => _t('Cihaz izinleri', 'Device permissions');
  String get permissionsIntro => _t('Vardiya ancak bunlar tamamsa açılır.', 'The shift opens only when these are ready.');
  String readyOf(int n, int total) => _t('$n / $total hazır', '$n / $total ready');
  String get permLocation => _t('Konum', 'Location');
  String get permLocationHint => _t('Adrese vardığını doğrulamak ve teslimatta konumunu paylaşmak için.', 'To confirm you arrived and share your location during deliveries.');
  String get permCamera => _t('Kamera', 'Camera');
  String get permCameraHint => _t('Barkod okutmak ve teslim fotoğrafı çekmek için. Galeri kapalı.', 'For scanning barcodes and delivery photos. Gallery stays off.');
  String get permPush => _t('Bildirim', 'Notifications');
  String get permPushHint => _t('Yeni görev ve zorunlu güncelleme.', 'New tasks and required updates.');
  String get grantAllThree => _t('Üç izni de ver', 'Allow all three');
  String get grantAll => _t('İzinleri ver', 'Allow all');
  String get goToShift => _t('Vardiyaya geç', 'Go to shift');
  String get noRecipientPhone =>
      _t('Alıcı telefonu yok.', 'Recipient phone is missing.');
  String get numberHidden => _t('Numara gizli', 'Number hidden');
  String get cardDelivery => _t('Kart teslimatı', 'Card delivery');
  String get cardNoNeighbor => _t(
    'Kart komşuya bırakılmaz. Kimlik kontrolü gerekir.',
    'A card cannot be left with a neighbor. Identity check is required.',
  );
  String get bankBranch => _t('Banka şubesi', 'Bank branch');
  String get identityNeeded => _t(
    'Kart tesliminde kimlik kontrolü tamamlanmalı.',
    'Card delivery needs the identity check.',
  );
  String get noStopLocation => _t(
    'Bu durağın konumu yok.',
    'This stop has no location.',
  );
  String get stopsWithoutLocation => _t(
    'Konumu olmayan duraklar',
    'Stops without a location',
  );
  String get dictateBarcode => _t('Sesle barkod', 'Speak the barcode');
  String get dictateFailed => _t(
    'Mikrofon kullanılamadı. Barkodu okut ya da numarayı yaz.',
    'Microphone is unavailable. Type the code.',
  );
  String get dashAwaiting => _t('Teslim Bekleyen', 'Awaiting delivery');
  String get dashAppointment => _t('Randevulu', 'By appointment');
  String get dashFaultyShort => _t('Eksik / Hatalı', 'Missing / faulty');
  String get dueLabel => _t('Teslim', 'Due');
  String get tomorrow => _t('Yarın', 'Tomorrow');
  String get logoutShiftOpenBody => _t(
    'Vardiyan hâlâ açık. Çıkmadan önce kapatmak ister misin?',
    'Your shift is still open. Close it before signing out?',
  );
  String get logoutKeepShift => _t('Açık bırak', 'Keep open');
  String get logoutCloseShift => _t('Kapat ve çık', 'Close and sign out');
  String get visitStepsFailed =>
      _t('Ziyaret adımları yüklenemedi', 'Visit steps could not load');
  String get visitStepsFailedBody => _t(
    'İnternet bağlantını kontrol edip yeniden dene.',
    'Check your connection and try again.',
  );
  String pendingCustodyTitle(int n) =>
      _t('Okutman gereken $n gönderi var', '$n parcels waiting for your scan');
  String get pendingCustodyBody => _t(
    'İş ortağından alırken barkodları okut, görevlerine eklensin.',
    'Scan them at the partner to add them to your tasks.',
  );
  String get checkIn => _t('Check-in yap', 'Check in');
  String get serviceLabel => _t('Hizmet', 'Service');
  String get dashOverdue => _t('Geciken', 'Overdue');
  String get dashToBranch =>
      _t('İş Ortağına Getirilecek', 'Return to partner');
  String get dashShowAll => _t('Tüm liste', 'Full list');
  String get homeHello => _t('Merhaba', 'Hello');
  String get permSkipDemo =>
      _t('İzinsiz devam et (demo)', 'Continue without permissions (demo)');
  String get permLocationWebHelp => _t(
    'Konum izni alınamadı. Adres çubuğundaki konum simgesinden izin verin; Mac\'te Sistem Ayarları > Gizlilik > Konum Servisleri\'nde tarayıcıya izin verin. Sonra tekrar deneyin.',
    'Location was not granted. Allow it from the location icon in the address bar (on a Mac also in System Settings > Privacy > Location Services), then try again.',
  );
  String get permLocationHelp => _t(
    'Konum izni alınamadı. Telefon ayarlarından Dijigoo için konumu açıp tekrar deneyin.',
    'Location was not granted. Turn on location for Dijigoo in phone settings and try again.',
  );
  String get mapLayer => _t('Harita katmanı', 'Map layer');
  String get mapStreet => _t('Sokak', 'Street');
  String get mapDark => _t('Koyu', 'Dark');
  String get mapSatellite => _t('Uydu', 'Satellite');
  String get otpRateLimited => _t(
    'Çok fazla kod istendi. Biraz bekleyip tekrar deneyin.',
    'Too many codes requested. Wait a moment and try again.',
  );
  String get otpIvrDown => _t(
    'Sesli arama şu an kullanılamıyor. SMS ile deneyin.',
    'Voice call is unavailable. Try SMS.',
  );
  String get otpSendFailed =>
      _t('Kod gönderilemedi. Tekrar deneyin.', 'Could not send the code.');
  String get otpByVoice => _t('Sesli arama ile gönder', 'Send by voice call');
  String get otpNotRequired =>
      _t('Bu teslimatta OTP gerekmiyor.', 'No OTP needed for this delivery.');
  String get otpNoPhone => _t(
    'Alıcının telefonu kayıtlı değil; OTP adımı atlandı.',
    'Recipient has no phone; OTP step skipped.',
  );
  String get signatureNeeded => _t(
    'Bu teslimatta alıcı imzası zorunlu.',
    'Recipient signature is required for this delivery.',
  );
  String get earningsNotLinked => _t(
    'Hakediş ve prim bilgisi henüz sisteme bağlı değil. Ödeme detayları için İş Ortağınıza danışın.',
    'Earnings and bonus data are not linked yet. Ask your partner for payment details.',
  );
  String get reqTitle => _t('Zorunlu Adımlar', 'Required steps');
  String reqDone(int a, int b) => _t('$a / $b tamamlandı', '$a / $b done');
  String get reqLocation => _t('Konum Kontrolü', 'Location check');
  String get reqStart => _t('İşleme Başla', 'Start');
  String get reqOtp => _t('OTP Doğrulama', 'OTP check');
  String get reqProof => _t('Kanıt Fotoğrafı', 'Proof photo');
  String get reqResult => _t('Sonuç Tamamla', 'Complete result');
  String get callFirst => _t(
    'Bu neden için önce alıcıyı santral üzerinden arayın.',
    'For this reason, call the recipient through the exchange first.',
  );
  String get callRecipient => _t('Müşteriyi Ara', 'Call customer');
  String get callNeedsExchange => _t(
    'Arama santral üzerinden yapılmalı. Santral bağlantısı kurulamadı, Merkez Destek’i arayın.',
    'Calls must go through the exchange. It could not connect; call central support.',
  );
  String get deliveryTitle => _t('Teslim İşlemi', 'Delivery');
  String get deliverySubtitle => _t(
    'Güvenli teslimat için alıcı doğrulaması yapın.',
    'Verify the recipient for a secure delivery.',
  );
  String get stepLocation => _t('Konum', 'Location');
  String get stepRecipient => _t('Teslim Alan', 'Recipient');
  String get stepOtp => _t('OTP', 'OTP');
  String get stepProof => _t('Kanıt', 'Proof');
  String get stepResult => _t('Sonuç', 'Result');
  String get rcvSelf => _t('Kendisi', 'Recipient');
  String get rcvRelative => _t('Yakını', 'Relative');
  String get rcvAuthorized => _t('Yetkili', 'Authorized');
  String get rcvSecretary => _t('Sekreter', 'Secretary');
  String get rcvSecurity => _t('Güvenlik', 'Security');
  String get rcvInstitution => _t('Banka / Kurum', 'Bank / Institution');
  String get rcvOther => _t('Diğer', 'Other');
  String get otherName => _t('Ad soyad', 'Full name');
  String get otherRelation => _t('İlişki / unvan', 'Relation / title');
  String get otherNote => _t('Açıklama', 'Note');
  String get otherFieldsNeeded => _t(
    'Diğer seçildi: ad soyad, ilişki/unvan ve açıklama zorunlu.',
    'Other: full name, relation/title and a note are required.',
  );
  String get otpTitle => _t('OTP Doğrulaması', 'OTP verification');
  String get otpBody => _t(
    'Alıcıya 6 haneli doğrulama kodu gönderin ve teslimat için doğrulayın.',
    'Send a 6-digit code to the recipient and verify it.',
  );
  String get otpSend => _t('OTP Gönder', 'Send OTP');
  String get otpResend => _t("OTP'yi Tekrar Gönder", 'Resend OTP');
  String get otpVerify => _t('Doğrula', 'Verify');
  String get otpVerified => _t('Doğrulandı', 'Verified');
  String get otpLimit => _t(
    'Gönderim hakkı doldu. Merkez desteği arayın.',
    'No resends left. Call central support.',
  );
  String get callCenterSupport => _t('Merkez Destek', 'Central support');
  String get otpSafety => _t(
    'Doğrulama kodu yalnızca alıcı ile paylaşılmalıdır. Dijigoo personeli sizden kod talep etmez.',
    'Only the recipient should share the code. Dijigoo staff never ask for it.',
  );
  String get otpNeeded =>
      _t('Önce OTP doğrulamasını tamamlayın.', 'Verify the OTP first.');
  String get completeDelivery => _t('Teslimi Tamamla', 'Complete delivery');
  String get noteRequired =>
      _t('Kısa açıklama zorunlu', 'A short note is required');
  String routeTasksCount(int n) => _t('$n Görev', '$n tasks');
  String get routeDistance => _t('Mesafe', 'Distance');
  String get geofenceOk => _t('Geofence uygun', 'Inside geofence');
  String geofenceFar(String d) => _t('Hedefe $d', '$d to stop');
  String get nextStopTitle => _t('Sıradaki Durak', 'Next stop');
  String get detailShort => _t('Detay', 'Details');
  String get setOff => _t('Yola Çık', 'Set off');
  String get standardDelivery => _t('Standart Teslimat', 'Standard delivery');
  String get allStops => _t('Tüm duraklar', 'All stops');
  String homeHelloName(String name) => _t('Merhaba, $name', 'Hello, $name');
  String get homeSubtitle =>
      _t('Bugün harika işler başaracaksın!', 'Great work ahead today!');
  String get homeActive => _t('Aktif', 'Active');
  String get homePassive => _t('Pasif', 'Inactive');
  String get homeQuick => _t('Hızlı İşlemler', 'Quick actions');
  String get homeMyTasks => _t('Görevlerim', 'My tasks');
  String get homeSupport => _t('Destek', 'Support');
  String get homeTraining => _t('Eğitim', 'Training');
  String get callOpening => _t('Aranıyor…', 'Calling…');
  String get callConnecting =>
      _t('Sizi ve alıcıyı arıyoruz', 'Calling you and the recipient');
  String get callExchangeDown => _t(
    'Santral aramayı başlatamadı. Biraz sonra tekrar dene.',
    'The exchange could not start the call. Try again shortly.',
  );
  String get callNoCourierPhone => _t(
    'Maskeli arama için kayıtlı cep numaran yok.',
    'Masked calling needs your registered mobile number.',
  );
  String get callFailed => _t(
    'Arama başlatılamadı.',
    'The call could not be started.',
  );

  String get startShiftTitle => _t('Vardiya başlat', 'Start shift');
  String get shiftSelfieHint => _t('Bu fotoğraf yalnız vardiyaya başladığını gösterir. Yüz aranmaz.', 'This photo only shows you started your shift. Faces are not searched.');
  String get faceInFrame => _t('Yüzünüz kadrajda olsun.', 'Keep your face in frame.');
  String get proofTaken => _t('Fotoğraf alındı', 'Photo taken');
  String get openShift => _t('Vardiyayı aç', 'Open shift');
  String get takePhoto => _t('Fotoğraf çek', 'Take photo');
  String get selfieIntro => _t(
    'Kimlik kontrolü için tek selfie. Fotoğraf sadece vardiya kaydına eklenir.',
    'One selfie for identity check. The photo is added only to the shift record.',
  );
  String get faceAlign => _t('Yüzünü çerçeveye ortala, gözlük ve kask çıkarılmalı.', 'Center your face. Remove glasses and helmet.');
  String get faceOk => _t('Yüz doğrulandı. Vardiyayı başlatabilirsin.', 'Face confirmed. You can start the shift.');

  String get home => _t('Ana sayfa', 'Home');
  String get route => _t('Rota', 'Route');
  String get scan => _t('Tara', 'Scan');
  String get notifications => _t('Bildirimler', 'Notifications');
  String get menu => _t('Menü', 'Menu');
  String get nextStop => _t('Sıradaki durak', 'Next stop');
  String get seeRoute => _t('Rotayı gör', 'See route');
  String get youOnMap => _t('Sen', 'You');
  String get fleetOnMap => _t('Kuryeler', 'Couriers');
  String get optimizedRoute => _t('Optimize rota', 'Optimized route');
  String get approxRoute => _t('Yaklaşık rota', 'Approximate route');
  String get recenterRoute => _t('Rotayı ortala', 'Center route');
  String get routeComputing => _t('Rota hesaplanıyor', 'Calculating route');
  String get youToNext => _t('Konumundan', 'From you');
  String get routeFinished => _t('Rota bitti', 'Route finished');
  String etaMinutesLabel(int n) => _t('$n dk', '$n min');
  /// Mesafe etiketi: 1 km altı metre, yürüme mesafesinde süre yerine
  /// "yürüyerek".
  String travelLabel(int meters, int? minutes, {bool walking = false}) {
    final dist = meters < 1000
        ? '${meters < 20 ? meters : (meters / 10).round() * 10} m'
        : '${(meters / 1000).toStringAsFixed(meters >= 10000 ? 0 : 1)} km';
    if (walking) return '$dist · ${_t('yürüyerek', 'on foot')}';
    if (minutes == null) return dist;
    return '$dist · $minutes ${_t('dk', 'min')}';
  }

  String routeKmMin(String km, int minutes) =>
      _t('$km km · $minutes dk', '$km km · $minutes min');
  String get startDelivery => _t('Teslime başla', 'Start delivery');
  String get directions => _t('Yol tarifi', 'Directions');
  String get arrivedHere => _t('Vardım', 'I arrived');
  String get appointment => _t('Randevu', 'Appointment');
  String minutesLeft(int n) => _t('$n dk kaldı', '$n min left');
  String get timeIsUp => _t('süresi doldu', 'time is up');
  String minutesLate(int n) => _t('$n dk gecikti', '$n min late');
  String stopIndexOf(int i, int n) => '$i / $n';
  String get moreActions => _t('Daha fazla', 'More');
  String get itemsSheetTitle => _t('Kalemler', 'Items');
  String get shipment => _t('Gönderi', 'Shipment');
  String get shipmentNo => _t('Gönderi no', 'Shipment no');
  String get type => _t('Tür', 'Type');
  String get deliveryWindow => _t('Teslim aralığı', 'Delivery window');
  String get custody => _t('Zimmet', 'Custody');
  String itemsCount(int n) => _t('$n kalem', '$n items');
  String get deliveryCode => _t('Teslim kodu', 'Delivery code');
  String get required => _t('Gerekli', 'Required');
  String get note => _t('Not', 'Note');
  String get queue => _t('Bekleyenler', 'Waiting');
  String get order => _t('Sıra', 'Order');
  String get openStop => _t('Açık durak', 'Open stops');
  String get next => _t('Sonraki', 'Next');
  String get none => _t('Yok', 'None');
  String get sync => _t('Gönderim', 'Sending');
  String get clean => _t('Hepsi gönderildi', 'All sent');
  String pendingRecords(int n) => _t('$n kayıt bekliyor', '$n records waiting');
  String get shipmentAndQueue => _t('Gönderi ve bekleyenler', 'Shipment and waiting');
  String get fieldOn => _t('Müsait', 'Available');
  String get onBreak => _t('Mola', 'Break');
  String get syncTitle => _t('Gönderilecekler', 'To send');
  String get syncCleanBody => _t('Tüm kayıtlar merkeze iletildi.', 'All records were sent to the hub.');
  String syncPendingBody(int n) => _t(
    '$n kayıt bekliyor. İnternet gelince kendiliğinden gider.',
    '$n records are queued offline and will send when you are online.',
  );
  String pendingChip(int n) => _t('$n bekliyor', '$n waiting');
  String get noNotifications => _t('Yeni bildirim yok', 'No new notifications');
  String get markAllRead => _t('Tümü okundu', 'Mark all read');
  String get notifUnread => _t('Yeni', 'New');
  String get notifAlerts => _t('Uyarı', 'Alerts');
  String unreadLeft(int n) => _t('$n okunmamış', '$n unread');
  String get allCaughtUp => _t('Hepsi okundu', 'You\'re all caught up');
  String get noUnreadTitle => _t('Okunmamış yok', 'Nothing unread');
  String get noUnreadBody =>
      _t('Yeni bildirim kalmadı.', 'No unread notifications.');
  String get noAlertNotifs => _t('Uyarı yok', 'No alerts');
  String get noAlertNotifsBody => _t(
    'Başarısız gönderim ve iptaller burada.',
    'Failed sends and cancellations show here.',
  );
  String get notifHide => _t('Gizle', 'Hide');
  String get notifMarkedRead => _t('Okundu', 'Read');
  String get notifMarkedUnread => _t('Okunmadı', 'Unread');
  String get notifHidden => _t('Bildirim gizlendi', 'Notification hidden');
  String get undo => _t('Geri al', 'Undo');
  String get today => _t('Bugün', 'Today');
  String get earlier => _t('Daha eski', 'Earlier');
  String get notifStopGone =>
      _t('Bu durak artık listede yok.', 'That stop is no longer on your list.');
  String get shiftStatus => _t('VARDİYA DURUMU', 'SHIFT STATUS');
  String get closed => _t('Kapalı', 'Closed');
  String get shiftSelfieNeeded => _t('Vardiyayı başlatmak için selfie doğrulaması gerekir.', 'A selfie check is required to start the shift.');
  String get shiftOpen => _t('Vardiya açık', 'Shift open');
  String get shiftClosed => _t('Vardiya kapalı', 'Shift closed');
  String get endShiftTitle => _t('Vardiyayı kapat', 'End shift');
  String get endShiftBody =>
      _t('Vardiya kapanınca sıradaki durak gizlenir.', 'Ending the shift hides the next stop.');
  String sinceFrom(String time) => _t("$time’dan beri", 'since $time');
  String shiftDayLine(String time, String km) =>
      _t('$time’dan beri · $km km', 'since $time · $km km');
  String get delivered => _t('Teslim', 'Delivered');
  String get distance => _t('Mesafe', 'Distance');
  String get noNextStop => _t('Sıradaki durak yok', 'No next stop');
  String get window => _t('Aralık', 'Window');
  String get time => _t('Saat', 'Time');

  String get distribution => _t('Dağıtım', 'Dispatch');
  String openTab(int n) => _t('Açık $n', 'Open $n');
  String deliveredTab(int n) => _t('Teslim $n', 'Delivered $n');
  String returnedTab(int n) => _t('İade $n', 'Returned $n');
  String sameAddressCount(int n) =>
      _t('Aynı adres · $n gönderi', 'Same address · $n shipments');
  String get deliverTogether => _t('Birlikte teslim', 'Deliver together');

  String get myCustody => _t('Zimmetim', 'My custody');
  String get branchHandover => _t('İş ortağına teslim', 'Partner handover');
  String get returnToBranchTab => _t('Geri Teslim', 'Return to partner');
  String get branchHandoverHint => _t(
    'Bu durağın kalemini iş ortağına fiziksel olarak teslim ettiğinde onayla.',
    'Confirm once you have physically handed this stop\'s item to the partner.',
  );
  String get branchHandoverNotFound => _t(
    'Bu durak için zimmetinde bir kalem bulunamadı.',
    'No custody item found for this stop.',
  );
  String get branchHandoverConfirm => _t('İş ortağına teslim ettim', 'Handed to partner');
  String get depotPickup => _t('Depodan alım', 'Depot pickup');
  String get supportTicket => _t('Destek talebi', 'Support ticket');
  String get sendData => _t('Verileri gönder', 'Send data');
  String get myInventory => _t('Ürün envanterim', 'My inventory');
  String get myPerformance => _t('Performansım', 'My performance');
  String get identityCheck => _t('Kimlik doğrulama', 'Identity check');
  String get trainingTitle => _t('Eğitim', 'Training');
  String get trainingCompleted => _t('Tamamlandı', 'Completed');
  String get trainingMarkComplete =>
      _t('Tamamlandı olarak işaretle', 'Mark as completed');
  String get trainingEmpty =>
      _t('Şu an atanmış bir eğitim yok.', 'No training assigned right now.');
  String get fieldWork => _t('SAHA İŞLERİ', 'FIELD');
  String get menuDaily => _t('Günlük işler', 'Daily work');
  String get menuOther => _t('Diğer', 'Other');
  String get account => _t('HESAP', 'ACCOUNT');
  String get deliveredShort => _t('teslim', 'done');
  String get openShort => _t('açık', 'open');
  String get returnShort => _t('iade', 'return');

  String get scanHint => _t('Zimmet almak veya teslim etmek için barkod okut.', 'Scan a barcode to take or hand over custody.');
  String get courierCustody => _t('Kurye Zimmet', 'Courier custody');
  String get courierCustodyHint => _t('İş ortağından üzerine alacağın paketleri okut', 'Scan parcels you are taking from the partner');
  String get branchCustody => _t('İş Ortağı Zimmet', 'Partner custody');
  String get branchCustodyHint => _t('İş ortağına teslim ettiğin paketleri okut', 'Scan parcels you are handing to the partner');
  String get courier => _t('Kurye', 'Courier');
  String get branch => _t('İş Ortağı', 'Partner');
  String get bringBarcode => _t('Barkodu okut', 'Scan the barcode');
  String get typeCode => _t('Barkod numarasını yaz', 'Type the barcode number');
  String get typeCodeSend => _t('Barkod numarasını yaz', 'Type the barcode number');
  String get scanTypeKeys => _t('Yaz', 'Type');
  String get scanDictate => _t('Sesle söyle', 'Dictate');
  String get scanListening => _t('Dinliyorum, barkod numarasını söyle…', 'Listening, say the barcode number…');
  String get cameraFailed => _t('Kamera açılamadı. Barkod numarasını yaz ya da sesle söyle.', 'Camera failed. Type the barcode number or dictate it.');
  String get openCameraHint => _t('Barkodu okut, numarayı yaz ya da sesle söyle.', 'Scan the barcode, type the number or dictate it.');
  String readCount(int n) => _t('$n okundu', '$n read');
  String get beep => _t('Bip', 'Beep');
  String get noScansYet => _t('Henüz taranan gönderi yok', 'No scanned shipments yet');
  String awaitingCustodyTitle(int n) =>
      _t('Kabul bekleyen zimmet ($n)', 'Custody awaiting acceptance ($n)');
  String get pendingCustodyHint => _t(
    'İş ortağının sana zimmetlediği gönderiler. Her birini okutup kabul et.',
    'Shipments your partner assigned to you. Scan each one to accept it.',
  );
  String get pendingCustodyEmpty =>
      _t('Kabul bekleyen zimmet yok', 'No custody awaiting acceptance');
  String pendingCustodyScanned(int done, int total) =>
      _t('$done / $total okutuldu', '$done / $total scanned');
  String get custodyLoadFailed =>
      _t('Zimmet listesi alınamadı', 'Could not load custody list');
  String get complete => _t('Tamamla', 'Complete');
  String get handoverFailed => _t('Devir gönderilemedi, tekrar deneyin.', 'Handover failed. Try again.');
  String get branchHandoverDoneTitle =>
      _t('Zimmet iş ortağına teslim edildi', 'Custody handed over to partner');
  String branchHandoverDoneBody(int count) => _t(
    '$count gönderi iş ortağına teslim edildi.',
    '$count parcels handed over to the partner.',
  );
  String get returnToCourierWork =>
      _t('Kurye Görevlerime Dön', 'Back to my courier tasks');

  String get support => _t('Destek', 'Support');
  String get openTicket => _t('Talep aç', 'Open a ticket');
  String get subject => _t('Konu', 'Subject');
  String get whatHappened => _t('Ne oldu?', 'What happened?');
  String get myRecords => _t('Kayıtlarım', 'My records');
  String get noTickets => _t('Henüz destek talebin yok.', 'You have no support tickets yet.');

  String get earnings => _t('Kazanç & Prim', 'Earnings & bonus');
  String get thisWeek => _t('Bu hafta', 'This week');
  String get deliveredCaps => _t('TESLİM', 'DONE');
  String get openCaps => _t('AÇIK', 'OPEN');
  String get returnCaps => _t('İADE', 'RETURN');
  String get packagesDeliveredToday =>
      _t('Bugün teslim edilen paket', 'Packages delivered today');
  String get dispatchToday => _t('Bugün dağıtım', 'Dispatched today');
  String get todaysEarningsLabel => _t('Bugünkü kazanç', "Today's earnings");
  String get pendingCaps => _t('BEKLEYEN', 'PENDING');
  String get failedCaps => _t('BAŞARISIZ', 'FAILED');

  String get inventoryTitle => _t('Ürün Envanterim', 'My inventory');
  String get addByCode => _t('Kod ile ekle', 'Add by code');

  String get depotTitle => _t('Depodan Alım', 'Depot pickup');
  String get iPickedUp => _t('Teslim aldım', 'I picked them up');

  String get waiting => _t('Bekliyor', 'Waiting');
  String get sending => _t('Gönderiliyor…', 'Sending…');
  String get queueEmpty => _t('Bekleyen yok', 'Nothing waiting');
  String get pushData => _t('Şimdi gönder', 'Send now');

  String get whoReceived => _t('Paketi kim aldı?', 'Who received the package?');
  String get recipientSelf => _t('Alıcının kendisi', 'The recipient');
  String get familyMember => _t('Aile bireyi', 'Family member');
  String get neighbor => _t('Komşu', 'Neighbor');
  String get workplace => _t('İş yeri / resepsiyon', 'Workplace / reception');
  String get recipient => _t('Teslim alan', 'Received by');
  String get pickRecipient => _t('Teslim alan kişiyi seçin.', 'Choose who received it.');
  String get proofNeeded => _t('Kapı fotoğrafı veya alıcı imzası gerekli.', 'A door photo or recipient signature is required.');
  String get sendCodeCta => _t('Kodu gönder', 'Send code');
  String get verifyAndDeliver => _t('Doğrula ve teslim et', 'Verify and deliver');
  String get couldNotDeliver => _t('Teslim edemedim', 'Could not deliver');
  String get deliveredOk => _t('Teslim edildi', 'Delivered');
  String get returnRecorded => _t('İade kaydedildi', 'Return recorded');
  String get nextStopCta => _t('Sıradaki durak', 'Next stop');
  String get backToList => _t('Listeye dön', 'Back to list');
  String get declaration => _t(
    'Yukarıda belirtilen gönderiyi eksiksiz ve hasarsız teslim aldığımı beyan ederim.',
    'I confirm I received the shipment above complete and undamaged.',
  );
  String get doorAndParcel => _t('Kapıyı ve paketi kadraja alın.', 'Frame the door and the parcel.');
  String get doorProof => _t('Kapı / teslim fotoğrafı', 'Door / delivery photo');
  String get codeRequired => _t('Kod gerekli', 'Code required');

  String get whyFailed => _t('Neden teslim edilemedi?', 'Why could it not be delivered?');
  String get whyFailedBody => _t(
    'Seçtiğin neden merkeze anında iletilir, gönderi iadeye düşer.',
    'The reason is sent to the hub immediately and the shipment is returned.',
  );
  String get optionalNote => _t('İsteğe bağlı açıklama', 'Optional note');
  String get closeAsReturn => _t('İade olarak kapat', 'Close as return');
  String get reasonAddressNotFound => _t('Adres bulunamadı', 'Address not found');
  String get reasonRecipientAbsent => _t('Alıcı adreste yok', 'Recipient not home');
  String get reasonRefused => _t('Alıcı teslim almadı', 'Recipient refused');
  String get reasonWrongAddress => _t('Adres hatalı', 'Wrong address');
  String get reasonNoAccess => _t('Siteye giriş izni yok', 'No site access');

  String get goToThisStop => _t('Bu durağa git', 'Go to this stop');
  String remainingStopsHint(int n) =>
      _t('$n durak kaldı', '$n stops left');
  String stopsCount(int n) => _t('$n durak', '$n stops');
  String get slideToDeliver => _t('Teslim etmek için kaydır', 'Slide to deliver');
  String get deliveryWindowLeft => _t('Kalan süre', 'Time left');
  String get callShort => _t('Ara', 'Call');
  String get routeShort => _t('Yol', 'Map');

  String get appearance => _t('Görünüm', 'Appearance');
  String get darkTheme => _t('Koyu tema', 'Dark theme');
  String get lightTheme => _t('Açık tema', 'Light theme');
  String get language => _t('Dil', 'Language');
  String get languageTr => _t('Türkçe', 'Turkish');
  String get languageEn => _t('İngilizce', 'English');
  String get appSection => _t('Uygulama', 'App');
  String get myPartnerSection =>
      _t('Bağlı olduğum iş ortağı', 'My partner');
  String get primaryPartner => _t('Birincil', 'Primary');
  String get barcodeBeep => _t('Sesli barkod onayı', 'Barcode beep');
  String get onBeep => _t('Açık · bip + titreşim', 'On · beep + haptic');
  String get off => _t('Kapalı', 'Off');
  String get newStopAlerts => _t('Yeni durak bildirimi', 'New stop alerts');
  String get onNotify => _t('Açık · titreşim + ses', 'On · haptic + sound');
  String get notifyDenied =>
      _t('Bildirim izni verilmedi.', 'Notification permission was denied.');
  String get notifyBlocked => _t(
    'Bildirim izni kapalı. Sistem ayarlarından aç.',
    'Notifications are blocked. Enable them in system settings.',
  );
  String get notifyNeedOs =>
      _t('İzin kapalı · Ayarlardan aç', 'Permission off · Open settings');
  String get openSettings => _t('Ayarlar', 'Settings');
  String get logout => _t('Çıkış yap', 'Sign out');
  String get logoutPanelBody => _t(
    'Oturumun da kapanacak. Tekrar giriş yapman gerekecek.',
    'The panel session will also close. You will need to sign in again.',
  );
  String get logoutBody => _t(
    'Oturumun kapatılacak, tekrar giriş yapman gerekecek.',
    'Your session will close and you will need to sign in again.',
  );
  String shiftCityHint(String district, String city, bool open) => open
      ? _t('$district / $city · açık', '$district / $city · open')
      : _t('$district / $city · yeni durak atanmaz', '$district / $city · no new stops');
  String get plate => _t('PLAKA', 'PLATE');

  String get statusDelivered => _t('Teslim', 'Delivered');
  String get statusFailed => _t('İade', 'Returned');
  String get statusQueued => _t('Gönderilmeyi bekliyor', 'Waiting to send');
  String get statusInProgress => _t('Dağıtımda', 'Out for delivery');
  String get statusAssigned => _t('Bekliyor', 'Waiting');
  String get statusCancelled => _t('İptal', 'Cancelled');
  String get lateStop => _t('Gecikti', 'Late');

  String get kindDelivery => _t('Teslimat', 'Delivery');
  String get kindPickup => _t('Alım', 'Pickup');
  String get kindDocument => _t('Evrak', 'Document');

  String get weekdayMon => _t('Pzt', 'Mon');
  String get weekdayTue => _t('Sal', 'Tue');
  String get weekdayWed => _t('Çar', 'Wed');
  String get weekdayThu => _t('Per', 'Thu');
  String get weekdayFri => _t('Cum', 'Fri');
  String get weekdaySat => _t('Cmt', 'Sat');
  String get weekdaySun => _t('Paz', 'Sun');

  String get nfcRead => _t('Kimliği telefona okut', 'Tap ID to phone');
  String get verified => _t('Doğrulandı', 'Verified');
  String get calling => _t('Aranıyor…', 'Calling…');
  String get openingDirections => _t('Yol tarifi açılıyor…', 'Opening directions…');
  String get kycTitle => _t('Kimlik doğrulama', 'Identity check');
  String get kycLead => _t(
    'Belgeyi seç, fotoğrafını çek, kimliği telefona yaklaştır.',
    'Pick a document, take a photo, then hold the ID to the phone.',
  );
  String get kycDocsKicker => _t('BELGE', 'DOCUMENT');
  String get kycPhotoKicker => _t('FOTOĞRAF', 'PHOTO');
  String get kycChipKicker => _t('KİMLİĞİ OKUT', 'TAP ID');
  String get kycMrzKicker => _t('KİMLİK BİLGİLERİ', 'ID DETAILS');
  String get kycPhotoHint =>
      _t('Belgenin fotoğrafını çek', 'Take a photo of the document');
  String get kycPhotoTaken => _t('Fotoğraf alındı', 'Photo captured');
  String get kycScanning => _t('Kimlik okunuyor…', 'Reading ID…');
  String kycDocAt(int i) => switch (i) {
    0 => _t('Yeni kimlik ön yüz', 'New ID front'),
    1 => _t('Yeni kimlik arka yüz', 'New ID back'),
    _ => '',
  };

  String get notifNewStop => _t('Yeni durak atandı', 'New stop assigned');
  String get notifCustody => _t('Zimmet onaylandı', 'Custody confirmed');
  String get notifCustodyTaken => _t('Zimmet size geçti', 'Custody transferred to you');
  String get notifSyncFail => _t('Kayıt gönderilemedi', 'Record not sent');
  String get notifBonus => _t('Prim güncellendi', 'Bonus updated');
  String get notifShift => _t('Vardiya hatırlatması', 'Shift reminder');
  String get notifShiftBody =>
      _t('Yarın 09:00 vardiyası atanmıştır.', 'A 09:00 shift is assigned tomorrow.');
  String get notifStopPulled => _t('Durak çekildi', 'Stop pulled');
  String get notifStopCancelled => _t('Durak iptal', 'Stop cancelled');
  String get notifSlaRisk => _t('Teslimat gecikiyor', 'Delivery running late');
  String get notifSlaExtended => _t('Süre uzatıldı', 'Time extended');
  String get yesterday => _t('Dün', 'Yesterday');

  String get proof => _t('Fotoğraf', 'Photo');
  String get photoFull => _t('Fotoğraf', 'Photo');
  String get recipientName => _t('Alıcı', 'Recipient');
  String get date => _t('Tarih', 'Date');
  String get signedOnField =>
      _t('İmza kaydı · Sahada imzalandı', 'Signed on site');
  String get otpSentToRecipient => _t(
    'Kod, alıcının telefonuna SMS ile gönderildi. Kodu görmeden teslim etme.',
    'The code was sent to the recipient by SMS. Do not deliver without seeing it.',
  );
  String get otpWillSend => _t(
    'Alıcının telefonuna tek kullanımlık bir kod göndereceğiz.',
    'We will send a one-time code to the recipient.',
  );
  String get resendCode => _t('Kod gelmedi mi? Yeniden gönder', 'No code? Send again');
  String get verifyWithId =>
      _t('Kod alınamıyor · kimlik ile doğrula', 'No code · verify with ID');
  String whoTook(String who) => _t('Kim aldı: $who', 'Received by: $who');
  String get sent => _t('Gönderildi', 'Sent');
  String get waitingOnDevice => _t('Cihazda bekliyor', 'Waiting on device');
  String get deliveryRecordSent =>
      _t('Teslim kaydı gönderildi.', 'Delivery record sent.');
  String get returnRecordSent =>
      _t('İade kaydı merkeze gönderildi.', 'Return record sent to the hub.');
  String get recordOnDevice => _t(
    'Kayıt cihazda. İnternet gelince gönderilecek.',
    'Saved on the device. It will send when you are online.',
  );
  String get extraNote => _t('EK NOT', 'NOTE');
  String get emailOrPhone => _t('E-posta veya telefon', 'Email or phone');
  String get password => _t('Şifre', 'Password');
  String get subeLoginTitle => _t('İş Ortağı Girişi', 'Partner sign in');
  String get subeLoginHint =>
      _t('İş ortağı personeli telefon ya da e-posta ile giriş yapar', 'Partner staff sign in with phone or email');
  String get email => _t('E-posta', 'Email');
  String get subeSelectAgency =>
      _t('Birden fazla iş ortağına bağlısınız, birini seçin', 'You belong to more than one partner — pick one');
  String get subeLoginFailed =>
      _t('Giriş yapılamadı. E-posta/şifreyi kontrol edin.', 'Sign in failed. Check email/password.');
  String get subeCourierLinks => _t('Kurye', 'Couriers');
  String get subeCurrentShipments => _t('Aktif gönderim', 'Active shipments');
  String get subeShipmentsTitle => _t('Gönderiler', 'Shipments');
  String get subeCouriersTitle => _t('Kuryeler', 'Couriers');
  String get subeStockTitle => _t('Stok & Zimmet', 'Stock & custody');
  String get subeCountTitle => _t('Sayım', 'Stock count');
  String get subeDispatchTitle => _t('Merkeze Sevk', 'Dispatch to HQ');
  String get subeComingSoon =>
      _t('Bu modül yakında bağlanacak', 'This module is coming soon');
  String get subeHome => _t('Ana Sayfa', 'Home');
  String get subeOpsTitle => _t('İşlemler', 'Operations');
  // Backend durum kodları ekranda ham hâliyle gösterilmez.
  String transferStatus(String code) => switch (code) {
    'DISPATCHED' => _t('Yolda', 'On the way'),
    'ACCEPTANCE_PENDING' => _t('Kabul bekliyor', 'Awaiting acceptance'),
    'ACCEPTED' => _t('Teslim alındı', 'Received'),
    'PARTIALLY_ACCEPTED' => _t('Eksik teslim alındı', 'Partly received'),
    'REJECTED' => _t('Reddedildi', 'Rejected'),
    _ => code,
  };
  String smsStatus(String code) => switch (code) {
    'SENT' || 'DELIVERED' => _t('Gönderildi', 'Sent'),
    'QUEUED' || 'PENDING' => _t('Sırada', 'Queued'),
    'SKIPPED' => _t('Atlandı', 'Skipped'),
    'FAILED' => _t('Gönderilemedi', 'Failed'),
    _ => code,
  };
  String get newAnnouncement => _t('Yeni duyuru', 'New announcement');
  String get announceTitle => _t('Başlık', 'Title');
  String get announceBody => _t('Duyuru metni', 'Announcement text');
  String get announceToCouriers => _t('Kuryelere', 'To couriers');
  String get announceToAll => _t('Herkese', 'To everyone');
  String get announceRequiresAck =>
      _t('"Okudum, anladım" onayı iste', 'Require acknowledgement');
  String get announceImportant => _t('Önemli', 'Important');
  String get publish => _t('Yayımla', 'Publish');
  String get announcePublished => _t('Duyuru yayımlandı', 'Announcement published');
  String get smsHistoryTitle => _t('Gönderim geçmişi', 'Send history');
  String get subeTrainingTitle => _t('Kurye eğitimleri', 'Courier trainings');
  String get newTraining => _t('Yeni eğitim', 'New training');
  String get trainingContent => _t('Eğitim içeriği', 'Training content');
  String get trainingMandatory => _t('Zorunlu eğitim', 'Mandatory training');
  String get trainingCreated => _t('Eğitim yayımlandı', 'Training published');
  String trainingProgress(int done, int all) =>
      _t('$all kuryeden $done tamamladı', '$done of $all completed');
  String get subeComplianceTitle => _t('Kurye evrakları', 'Courier documents');
  String get docsComplete => _t('Tamam', 'Complete');
  String get docsInReview => _t('İncelemede', 'In review');
  String docsMissing(int n) => _t('$n evrak eksik', '$n documents missing');
  String get docsNoPackage => _t('Evrak paketi yok', 'No document package');
  String get operationReady => _t('Sahaya hazır', 'Ready for field');
  String get countManual => _t('Elle adet gir', 'Enter quantity');
  String get countApprove => _t('Sayımı onayla', 'Approve count');
  String get countCancel => _t('Sayımı iptal et', 'Cancel count');
  String get countApproveHint => _t(
    'Onayla stok hareketleri oluşur; geri alınamaz.',
    'Approval posts stock movements and cannot be undone.',
  );
  String get barcodeLabel => _t('Barkod', 'Barcode');
  String get brandTagline =>
      _t('Dijital çağın lojistik gücü', 'The logistics power of the digital age');
  // Alt menü etiketleri kısa tutulur: beş sekme 390 pt genişlikte tek
  // satıra sığmalı.
  String get subeTabHome => _t('Ana Sayfa', 'Home');
  String get rangeTooLong =>
      _t('En fazla 92 günlük aralık seçebilirsin.', 'Pick a range of 92 days at most.');
  String get subeTabShipments => _t('Gönderiler', 'Parcels');
  String get subeTabCouriers => _t('Kuryeler', 'Couriers');
  String get subeTabStock => _t('Stok', 'Stock');
  String get subeTabOps => _t('İşlemler', 'Operations');
  String get subeTabProfile => _t('Profil', 'Profile');

  // ---- Şube final: dashboard, işlemler hub, profil ----
  String get dashTotal => _t('Toplam gönderi', 'Total parcels');
  String get dashToday => _t('Bugün', 'Today');

  // ---- Görsel sistem v2 (mockup) ----
  String get courierOut => _t('Dağıtımda', 'Out');
  String get courierFree => _t('Müsait', 'Available');
  String get countExpected => _t('Beklenen', 'Expected');
  String get countRead => _t('Okunan', 'Scanned');
  String get countMissing => _t('Eksik', 'Missing');
  String get countExtra => _t('Fazla', 'Extra');
  String get countDamaged => _t('Hasarlı', 'Damaged');
  String get pendingBackendTitle =>
      _t('Merkez bağlantısı bekleniyor', 'Waiting for HQ integration');
  String get pendingBackendBody => _t(
    'Bu bölüm JetDiji tarafındaki servis hazır olunca dolacak.',
    'This section fills in once the JetDiji service is ready.',
  );
  String pendingBackendBodyFor(String what) => _t(
    '$what JetDiji tarafındaki servis hazır olunca burada görünecek.',
    '$what will appear here once the JetDiji service is ready.',
  );
  String get searchShipmentsHint =>
      _t('Gönderi no, alıcı veya adres ara…', 'Search number, recipient, address…');
  String get searchCouriersHint => _t('Kurye ara…', 'Search couriers…');
  String get filterDate => _t('Tarih', 'Date');
  String get filterDistrict => _t('İlçe', 'District');
  String get filterStatus => _t('Durum', 'Status');
  String get filterCourier => _t('Kurye', 'Courier');
  String get bulkActions => _t('Toplu İşlemler', 'Bulk actions');
  String get dashOut => _t('Dağıtımda', 'Out for delivery');
  String get dashDelivered => _t('Teslim Edilen', 'Delivered');
  String get dashAwaitCourier =>
      _t('Kurye ataması bekleyen', 'Awaiting courier');
  String get dashFaulty => _t('Hatalı / eksik işlem', 'Faulty / incomplete');
  String get dashAwaitReturn => _t('Kurye dönüş bekleyen', 'Awaiting return');
  String get dashLiveOps => _t('Canlı operasyon', 'Live operations');
  String get dashActiveCouriers => _t('Aktif kurye', 'Active couriers');
  String get dashCouriersOut => _t('Dağıtımdaki kurye', 'Couriers out');
  String get dashToCenter =>
      _t('Merkeze transfer bekleyen', 'Awaiting transfer to HQ');
  String get dashQuick => _t('Hızlı işlemler', 'Quick actions');
  String get quickAssign => _t('Kurye ata', 'Assign courier');
  String get quickReturn => _t('Kurye dönüş', 'Courier return');
  String get quickTransfer => _t('Transfer', 'Transfer');
  String get transferIncoming => _t('Gelen transfer kabul', 'Accept incoming');
  String get transferOutgoing => _t('Merkeze transfer', 'Transfer to HQ');
  String dashDeliveredOf(int done, int total) =>
      _t('$done / $total teslim', '$done / $total delivered');

  // ---- P3: operasyon ekranları (mockup 1–6) ----
  String get dashBranch => _t('İş Ortağı', 'Partner');
  String monthName(int month) => const [
    ['Ocak', 'January'],
    ['Şubat', 'February'],
    ['Mart', 'March'],
    ['Nisan', 'April'],
    ['Mayıs', 'May'],
    ['Haziran', 'June'],
    ['Temmuz', 'July'],
    ['Ağustos', 'August'],
    ['Eylül', 'September'],
    ['Ekim', 'October'],
    ['Kasım', 'November'],
    ['Aralık', 'December'],
  ][(month - 1) % 12][isEn ? 1 : 0];
  String dashBranchCode(String code) => _t('Kod: $code', 'Code: $code');
  String get dashFailed => _t('Teslim Edilemeyen', 'Not delivered');
  String get dashLiveTrack => _t('Canlı operasyon takip', 'Live operations');
  String get seeDetails => _t('Detaylı gör', 'See details');
  String get quickCount => _t('Sayım', 'Count');
  String get courierOnBreak => _t('Molada', 'On break');
  String get filterQueue => _t('Kabul Bekleyen', 'Awaiting accept');
  String get selectAll => _t('Tümünü seç', 'Select all');
  String get clearSelection => _t('Seçimi temizle', 'Clear selection');
  String get bulkAssign => _t('Kurye ata', 'Assign courier');
  String get bulkChange => _t('Kurye değiştir', 'Change courier');
  String get bulkPrint => _t('Evrak yazdır', 'Print documents');
  String get bulkProductMatch => _t('Ürün eşleştir', 'Match products');
  String bulkAssignHint(int n) => n == 0
      ? _t('Seçimde zimmet bekleyen gönderi yok', 'No unassigned parcel selected')
      : _t('$n gönderi kuryeye zimmetlenir', '$n parcels will be assigned');
  String bulkChangeHint(int n) => n == 0
      ? _t('Seçimde kabul bekleyen gönderi yok', 'No parcel awaiting accept')
      : _t('$n zimmet başka kuryeye çevrilir', '$n assignments will move');
  String get bulkChangeFieldNote => _t(
    'Dağıtımdaki gönderi tek tek, gönderi detayından değiştirilir.',
    'Parcels already out are changed one by one from the detail screen.',
  );
  String bulkPrintHint(int n) =>
      _t('$n gönderinin etiketi hazırlanır', 'Labels for $n parcels');
  String get dateFilterPending => _t('Tarihe göre süzme', 'Date filtering');
  String get filterAny => _t('Hepsi', 'Any');
  String get shipmentDetailTitle => _t('Gönderi Detayı', 'Shipment detail');
  String get shipmentNotHere =>
      _t('Gönderi bu iş ortağında bulunamadı.', 'Shipment not found at this partner.');
  String get secRecipient => _t('Alıcı bilgileri', 'Recipient');
  String get secProduct => _t('Ürün bilgileri', 'Product');
  String get secAppointment => _t('Randevu', 'Appointment');
  String get secCustomer => _t('Müşteri ve SLA', 'Customer & SLA');
  String get secHistory => _t('İşlem geçmişi', 'History');
  String get secSuggestions => _t('Kurye önerileri', 'Suggested couriers');
  String get fieldName => _t('Ad soyad', 'Name');
  String get fieldAddress => _t('Adres', 'Address');
  String get fieldPhone => _t('Telefon', 'Phone');
  String get fieldProduct => _t('Ürün', 'Product');
  String get fieldProductCode => _t('Ürün kodu', 'Product code');
  String get fieldPackages => _t('Paket', 'Packages');
  String get fieldWeight => _t('Ağırlık', 'Weight');
  String get fieldPackageType => _t('Paket tipi', 'Package type');
  String get fieldAttempts => _t('Dağıtım denemesi', 'Delivery attempts');
  String get fieldCourier => _t('Kurye', 'Courier');
  String get fieldWindow => _t('Teslim aralığı', 'Delivery window');
  String get fieldPlanned => _t('Planlanan teslim', 'Planned delivery');
  String get noAppointment => _t('Randevu yok', 'No appointment');
  String get phoneHidden => _t(
    'Alıcı telefonu iş ortağı uygulamasına açık değil.',
    'Recipient phone is not shared with the partner app.',
  );
  String get fieldCustomer => _t('Müşteri', 'Customer');
  String get slaContract => _t('Sözleşme', 'Contract');
  String get slaOrder => _t('Sipariş no', 'Order no');
  String get slaReference => _t('Referans no', 'Reference no');
  String get slaBreached => _t('SLA aşıldı', 'SLA breached');
  String get customerSlaWhat => _t('Müşteri, SLA ve not', 'Customer, SLA and note');
  String get historyEmpty => _t('Henüz hareket yok', 'No activity yet');
  String regionFit(String fit) => switch (fit) {
    'MATCH' => _t('Bölgesinde', 'In region'),
    'PARTIAL' => _t('Yakın bölge', 'Nearby'),
    _ => _t('Bölge dışı', 'Out of region'),
  };
  String activeJobs(int n) => _t('$n aktif iş', '$n active');
  String etaMinutes(int n) => _t('~$n dk', '~$n min');
  String get evHandover => _t('Kuryeye zimmetlendi', 'Assigned to courier');
  String get evAccepted => _t('Kurye teslim aldı', 'Courier accepted');
  String get evHandoverCancelled => _t('Zimmet iptal edildi', 'Assignment cancelled');
  String get evCourierChanged => _t('Kurye değişti', 'Courier changed');
  String get evReturned => _t('İş ortağına döndü', 'Returned to partner');
  String get evArrived => _t('Kurye adrese vardı', 'Courier arrived');
  String get evCalled => _t('Alıcı arandı', 'Recipient called');
  String get evDelivered => _t('Teslim edildi', 'Delivered');
  String get evFailed => _t('Teslim edilemedi', 'Not delivered');
  String get evReceived => _t('İş ortağına ulaştı', 'Arrived at partner');
  String get assignTitle => _t('Kurye Atama', 'Assign courier');
  String get changeTitle => _t('Kurye Değiştir', 'Change courier');
  String get tabList => _t('Liste', 'List');
  String get tabMap => _t('Harita', 'Map');
  String selectedShipments(int n) => _t('$n gönderi seçildi', '$n selected');
  String assignConfirm(int n) => _t('Kuryeye ata ($n)', 'Assign ($n)');
  String changeConfirm(int n) => _t('Kuryeyi değiştir ($n)', 'Change ($n)');
  String get noLocation => _t('Konum yok', 'No location');
  String get pickCourierFirst => _t('Önce bir kurye seçin', 'Pick a courier first');
  String get back => _t('Geri', 'Back');
  String get returnStepCourier => _t('Kurye', 'Courier');
  String get returnStepScan => _t('Okut', 'Scan');
  String get returnStepCheck => _t('Kontrol', 'Review');
  String get returnPickCourier =>
      _t('Dönüş yapan kuryeyi seçin', 'Pick the returning courier');
  String returnExpected(int n) =>
      _t('$n gönderi dönüş bekliyor', '$n parcels expected back');
  String get returnAnyCourier =>
      _t('Kurye seçmeden okut', 'Scan without picking');
  String get returnScanHint =>
      _t('Kuryeden dönen gönderiyi okutun', 'Scan the returned parcel');
  String get returnGroupOk => _t('Teslim alındı', 'Received');
  String get returnGroupQueued => _t('Kuyrukta', 'Queued');
  String get returnGroupBad => _t('Hatalı', 'Rejected');
  String get returnGroupMissing => _t('Okutulmadı', 'Not scanned');
  String get returnComplete => _t('Dönüşü tamamla', 'Complete return');
  String returnDone(int n) =>
      _t('$n gönderi iş ortağına alındı', '$n parcels received');
  String returnQueued(int n) => _t(
    '$n okutma kuyrukta; bağlantı gelince gönderilecek.',
    '$n scans queued; they will be sent once online.',
  );
  String get returnNothing =>
      _t('Henüz okutma yok', 'Nothing scanned yet');
  String get courierMapTitle => _t('Kurye Haritası', 'Courier map');

  // ---- P4: kuryeler (mockup 7, 14–18) ----
  String get couriersActiveTab => _t('Aktif', 'Active');
  String get couriersPassiveTab => _t('Pasif', 'Inactive');
  String couriersCount(int n) => _t('$n kurye', '$n couriers');
  String get newCourier => _t('Yeni kurye', 'New courier');
  String get newCourierWhat => _t('Yeni kurye daveti', 'Courier invitations');
  String get showOnMap => _t('Haritada gör', 'Show on map');
  String vehicleType(String code) => switch (code) {
    'MOTORCYCLE' => _t('Motosiklet', 'Motorcycle'),
    'CAR' => _t('Otomobil', 'Car'),
    'BICYCLE' => _t('Bisiklet', 'Bicycle'),
    'VAN' || 'PANELVAN' => _t('Panelvan', 'Van'),
    'ON_FOOT' || 'WALKING' => _t('Yaya', 'On foot'),
    _ => code,
  };
  String poolStatus(String code) => switch (code) {
    'AVAILABLE' => _t('Müsait', 'Available'),
    'WORKING' => _t('Çalışıyor', 'Working'),
    'PASSIVE' || 'INACTIVE' => _t('Pasif', 'Inactive'),
    'SUSPENDED' => _t('Askıda', 'Suspended'),
    'ON_LEAVE' => _t('İzinde', 'On leave'),
    _ => code,
  };
  String get primaryBranch => _t('Birincil iş ortağı', 'Primary partner');
  String get courierDetailTitle => _t('Kurye Detayı', 'Courier detail');
  String get tabGeneral => _t('Genel', 'General');
  String get tabCard => _t('Kart', 'Card');
  String get tabDocs => _t('Evraklar', 'Documents');
  String get tabDevice => _t('Cihaz', 'Device');
  String get fieldCode => _t('Kurye kodu', 'Courier code');
  String get fieldVehicle => _t('Araç', 'Vehicle');
  String get fieldWorkModel => _t('Çalışma şekli', 'Work model');
  String get fieldRegion => _t('Bölge', 'Region');
  String get fieldAssignedSince => _t('İş ortağında', 'At partner since');
  String get fieldStatus => _t('Durum', 'Status');
  String get fieldShift => _t('Vardiya', 'Shift');
  String get fieldOnHand => _t('Üzerinde', 'On hand');
  String get secLive => _t('Canlı durum', 'Live status');
  String get secPerformance => _t('Performans', 'Performance');
  String get secContact => _t('İletişim', 'Contact');
  String get cardHint => _t(
    'Kart QR\'ı kuryenin iş ortağı bağlantısını ve evrak durumunu doğrular.',
    'The card QR verifies the courier\'s partner link and documents.',
  );
  String get cardRenew => _t('Yenile', 'Renew');
  String get cardCancelAction => _t('İptal et', 'Revoke');
  String get cardRenewWhat => _t('Kart yenileme ve iptal', 'Card renew and revoke');
  String docsSummary(int approved, int required) =>
      _t('$approved / $required belge onaylı', '$approved / $required approved');
  String consentsSummary(int accepted, int total) =>
      _t('$accepted / $total onay verildi', '$accepted / $total consents');
  String branchDocStatus(String code) => switch (code) {
    'APPROVED' => _t('Onaylı', 'Approved'),
    'IN_REVIEW' || 'PENDING' => _t('İncelemede', 'In review'),
    'MISSING' || 'NOT_UPLOADED' => _t('Eksik', 'Missing'),
    'REJECTED' => _t('Reddedildi', 'Rejected'),
    'EXPIRED' => _t('Süresi doldu', 'Expired'),
    _ => code,
  };
  String docExpires(String date) => _t('Son geçerlilik $date', 'Expires $date');
  String get deviceWhat => _t(
    'Cihaz modeli, izinler ve uygulama sürümü',
    'Device model, permissions and app version',
  );
  String get perfEodTitle => _t('Gün sonu', 'End of day');
  String perfEodOpen(int n) =>
      _t('$n gönderinin sonucu bekleniyor', '$n parcels awaiting result');
  String get perfEodReport => _t('Gün sonu raporu', 'End-of-day report');
  String get customRangeWhat => _t('Tarih aralığı', 'Date range');
  String get eodCloseDay => _t('Günü kapat', 'Close the day');
  String get eodCloseWhat => _t('Gün sonu kapatma', 'Day close-out');
  String get perfCourierAll => _t('Tüm kuryeler', 'All couriers');

  // ---- P5: stok & zimmet (mockup 8–12) ----
  String get stockIncomingTab => _t('Gelen transfer', 'Incoming');
  String get stockIncomingShort => _t('Gelen', 'Incoming');
  String get stockHandoverTab => _t('Zimmet', 'Custody');
  String get stockReturnTab => _t('Dönüş', 'Returns');
  String get stockOpenCount => _t('Açık sayım', 'Open count');
  String get stockCountersWhat =>
      _t('İş ortağı stok sayaçları', 'Partner stock counters');
  String get stockStartReturn => _t('Kurye dönüşü başlat', 'Start courier return');
  String get reconcileTitle => _t('Sayım Mutabakatı', 'Count reconciliation');
  String get reconcileActive => _t('Aktif', 'Active');
  String get reconcilePending => _t('Bekleyen', 'Pending');
  String get reconcileDone => _t('Tamamlanan', 'Completed');
  String countStatus(String code) => switch (code) {
    'DRAFT' => _t('Taslak', 'Draft'),
    'IN_PROGRESS' => _t('Sayılıyor', 'Counting'),
    'REVIEW' => _t('İncelemede', 'In review'),
    'POSTED' => _t('Onaylandı', 'Posted'),
    'CANCELLED' => _t('İptal', 'Cancelled'),
    _ => code,
  };
  String varianceLines(int n) => n == 0
      ? _t('Fark yok', 'No variance')
      : _t('$n farklı kalem', '$n variances');
  String get reconcileSend =>
      _t('Onayla ve merkeze gönder', 'Approve and send to HQ');
  String get reconcileEmpty => _t('Bu sekmede sayım yok', 'No counts here');
  String get reconcileManagerOnly => _t(
    'Onay ve iptal iş ortağı yöneticisi yetkisi ister.',
    'Approving or cancelling needs partner manager rights.',
  );
  String get stepScan => _t('Okut', 'Scan');
  String get stepAccept => _t('İçeri al', 'Take in');
  String get stepConfirm => _t('Onayla', 'Confirm');
  String acceptAll(int n) => _t('Tümünü zimmetle ($n)', 'Take all in ($n)');
  String get countStepWarehouse => _t('Depo', 'Warehouse');
  String get countStepReview => _t('İncele', 'Review');
  String get countStepPost => _t('Onay', 'Approve');
  String get dispatchLabelHint => _t(
    'Barkodsuz ekipman ya da evrak için önce Etiket ekranından iç barkod üretin.',
    'For unlabelled equipment or documents, create an internal barcode in Labels first.',
  );
  String get openLabels => _t('Etiket üret', 'Create labels');
  String get dispatchSentTitle =>
      _t('Transfer merkeze gönderildi', 'Transfer sent to HQ');
  String get newTransfer => _t('Yeni transfer', 'New transfer');
  String draftCount(int n) => _t('$n kalem okutuldu', '$n items scanned');

  // ---- P6: eğitim, fatura, iş ortaklığı, bildirim, hızlı gönder, profil ----
  String get trainingCenterTitle => _t('Eğitim Merkezi', 'Training centre');
  String trainingTab(String code) => switch (code) {
    'BRANCH' => _t('İş Ortağı', 'Partner'),
    'COURIER' => _t('Kurye', 'Courier'),
    'CUSTOMER_PROCESS' => _t('Müşteri', 'Customer'),
    _ => code,
  };
  String get trainingFilterVideo => _t('Video', 'Video');
  String get trainingFilterPdf => _t('PDF', 'PDF');
  String get trainingFilterLive => _t('Canlı', 'Live');
  String trainingDoneOf(int done, int total) =>
      _t('$done / $total tamamlandı', '$done / $total completed');
  String trainingMandatoryPending(int n) =>
      _t('$n zorunlu eğitim bekliyor', '$n mandatory pending');
  String trainingStatus(String code) => switch (code) {
    'NOT_STARTED' => _t('Başlanmadı', 'Not started'),
    'IN_PROGRESS' => _t('Devam ediyor', 'In progress'),
    'COMPLETED' => _t('Tamamlandı', 'Completed'),
    'EXPIRED' => _t('Süresi doldu', 'Expired'),
    _ => code,
  };
  String get trainingMandatoryPill => _t('Zorunlu', 'Mandatory');
  String trainingMinutes(int n) => _t('$n dk', '$n min');
  String trainingLessons(int n) => _t('$n ders', '$n lessons');
  String get trainingOpen => _t('İçeriği aç', 'Open content');
  String get trainingComplete => _t('Tamamladım', 'Mark as done');
  String get trainingCompletedMsg => _t('Eğitim tamamlandı', 'Training completed');
  String trainingDue(String date) => _t('Son tarih $date', 'Due $date');
  String get trainingFaqTitle => _t('Sıkça sorulan sorular', 'FAQ');
  String trainingLearners(int done, int total) =>
      _t('$done / $total kurye tamamladı', '$done / $total couriers done');
  String get trainingTabEmpty =>
      _t('Bu sekmede eğitim yok', 'No trainings here');
  String get trainingNoContent =>
      _t('Bu eğitimin içerik bağlantısı yok.', 'This training has no link.');
  String get trainingManage => _t('Kurye eğitimlerini yönet', 'Manage courier trainings');
  String get invoiceTabList => _t('Faturalar', 'Invoices');
  String get invoiceTabSupport => _t('Destek talepleri', 'Support requests');
  String get invoicesWhat => _t('Faturalar ve hakediş', 'Invoices and earnings');
  String get invoiceDetailTitle => _t('Fatura Detayı', 'Invoice detail');
  String get invoiceNo => _t('Fatura no', 'Invoice no');
  String get invoicePeriod => _t('Dönem', 'Period');
  String get invoiceAmount => _t('Tutar', 'Amount');
  String get invoiceVat => _t('KDV', 'VAT');
  String get invoiceTotal => _t('Toplam', 'Total');
  String get invoiceDue => _t('Vade', 'Due date');
  String get invoiceLines => _t('Kalemler', 'Lines');
  String invoiceStatus(String code) => switch (code) {
    'PAID' => _t('Ödendi', 'Paid'),
    'PENDING' || 'ISSUED' => _t('Bekliyor', 'Pending'),
    'OVERDUE' => _t('Gecikmiş', 'Overdue'),
    'DRAFT' => _t('Taslak', 'Draft'),
    _ => code,
  };
  String get earningsThisMonth => _t('Bu ay hakediş', 'Earnings this month');
  String get earningsPaid => _t('Ödenen', 'Paid');
  String get earningsOpen => _t('Bekleyen', 'Outstanding');
  String get partnerDocsTitle => _t('İş Ortaklığı Evrakları', 'Partner documents');
  String get secContracts => _t('Sözleşmeler', 'Contracts');
  String get secBranchDocs => _t('İş ortağı evrakları', 'Partner documents');
  String contractType(String code) => switch (code) {
    'PARTNERSHIP' => _t('İş ortaklığı sözleşmesi', 'Partnership agreement'),
    'KVKK' => _t('KVKK taahhütnamesi', 'Data protection undertaking'),
    'SLA' => _t('Hizmet seviyesi (SLA)', 'Service level (SLA)'),
    _ => code,
  };
  String branchDocType(String code) => switch (code) {
    'IDENTITY' => _t('Yetkili kimliği', 'Authorised person ID'),
    'TAX_PLATE' => _t('Vergi levhası', 'Tax certificate'),
    'AUTHORIZATION' => _t('Yetki belgesi', 'Authorisation'),
    'SIGNATURE_CIRCULAR' => _t('İmza sirküleri', 'Signature circular'),
    'BRANCH_PHOTO' => _t('İş ortağı fotoğrafı', 'Partner photo'),
    _ => code,
  };
  String partnerDocStatus(String code) => switch (code) {
    'NOT_AVAILABLE' => _t('Bekleniyor', 'Pending'),
    'SIGNED' => _t('İmzalı', 'Signed'),
    'APPROVED' => _t('Onaylı', 'Approved'),
    'IN_REVIEW' => _t('İncelemede', 'In review'),
    'PENDING' => _t('İmza bekliyor', 'Awaiting signature'),
    'MISSING' => _t('Eksik', 'Missing'),
    'EXPIRED' => _t('Süresi doldu', 'Expired'),
    _ => code,
  };
  String get partnerDocsWhat =>
      _t('Sözleşme ve evrak durumu', 'Contract and document status');
  String get distributionPlanTitle => _t('Dağıtım planlama', 'Distribution planning');
  String get distributionPlanWhat =>
      _t('Dağıtım planlama talebi', 'Distribution planning requests');
  String get inboxUnread => _t('Okunmamış', 'Unread');
  String inboxCategory(String code) => switch (code) {
    'HANDOVER' => _t('Zimmet', 'Custody'),
    'COUNT' => _t('Sayım', 'Count'),
    'SLA' => _t('SLA', 'SLA'),
    'OPERATION' => _t('Operasyon', 'Operations'),
    'TRAINING' => _t('Eğitim', 'Training'),
    'ANNOUNCEMENT' => _t('Duyuru', 'Announcement'),
    'TRANSFER' => _t('Transfer', 'Transfer'),
    'SYSTEM' => _t('Sistem', 'System'),
    '' => _t('Genel', 'General'),
    _ => code,
  };
  String get inboxEmpty => _t('Bildirim yok', 'No notifications');
  String get offlineTitle => _t('Hızlı Gönder', 'Quick send');
  String offlinePending(int n) =>
      _t('$n işlem gönderilmeyi bekliyor', '$n actions waiting to send');
  String get offlineAllSent => _t('Bekleyen işlem yok', 'Nothing waiting');
  String offlineLastSync(String time) =>
      _t('Son eşitleme $time', 'Last sync $time');
  String get offlineNeverSynced => _t('Henüz eşitlenmedi', 'Not synced yet');
  String get offlineSendNow => _t('Hemen gönder', 'Send now');
  String syncOpLabel(String wire) => switch (wire) {
    'BRANCH_COUNT_SCAN' => _t('Sayım okutması', 'Count scan'),
    'BRANCH_RETURN_SCAN' => _t('Kurye dönüş okutması', 'Courier return scan'),
    _ => wire,
  };
  String syncStatus(String code) => switch (code) {
    'pending' => _t('Bekliyor', 'Waiting'),
    'applied' => _t('Gönderildi', 'Sent'),
    'rejected' => _t('Reddedildi', 'Rejected'),
    _ => code,
  };
  String get offlineHistory => _t('Son işlemler', 'Recent actions');
  String offlineStill(int n) => _t(
    '$n işlem hâlâ bekliyor; bağlantıyı kontrol edin.',
    '$n actions still waiting; check your connection.',
  );
  String get offlineHint => _t(
    'Okutmalar önce telefona kaydedilir, bağlantı gelince sırayla gönderilir.',
    'Scans are saved on the phone first and sent in order once online.',
  );
  String get profileTitle => _t('Profilim', 'My profile');
  String get profileSupport => _t('Yardım & destek', 'Help & support');
  String get profileCallSupport => _t('Destek ekibini ara', 'Call support');
  String get supportLineWhat =>
      _t('İş ortağı destek hattı numarası', 'The partner support line number');
  String get profilePartnerDocs => _t('İş ortaklığı evrakları', 'Partner documents');
  String get profileInvoices => _t('Fatura & hakediş', 'Invoices & earnings');
  String get profileOffline => _t('Hızlı gönder', 'Quick send');

  // ---- Eğitim oynatıcı (kurye + şube) ----
  String get trainingPreviewNote => _t(
    'Önizleme: ilerleme kaydedilmez, sınav gönderilmez.',
    'Preview: progress is not saved, quizzes are not submitted.',
  );
  String trainingLessonsDone(int done, int total) =>
      _t('$done / $total ders tamamlandı', '$done / $total lessons done');
  String lessonType(String code) => switch (code) {
    'VIDEO' || 'EMBED' => _t('Video', 'Video'),
    'LIVE' => _t('Canlı oturum', 'Live session'),
    'PDF' => _t('PDF', 'PDF'),
    'DOCUMENT' => _t('Belge', 'Document'),
    'LINK' => _t('Bağlantı', 'Link'),
    'QUIZ' => _t('Sınav', 'Quiz'),
    _ => _t('Metin', 'Text'),
  };
  String get lessonLocked => _t('Kilitli', 'Locked');
  String get lessonComplete => _t('Dersi tamamla', 'Complete lesson');
  String get lessonCompleted => _t('Ders tamamlandı', 'Lesson completed');
  String get liveJoin => _t('Oturuma katıl', 'Join session');
  String liveStarts(String date) => _t('Başlangıç: $date', 'Starts: $date');
  String get quizSubmit => _t('Sınavı gönder', 'Submit quiz');
  String get quizRetry => _t('Tekrar dene', 'Try again');
  String quizScore(int score, int? pass) => pass == null
      ? _t('Puan: $score', 'Score: $score')
      : _t('Puan: $score (geçme: $pass)', 'Score: $score (pass: $pass)');
  String get quizPassed => _t('Geçtiniz', 'Passed');
  String get quizFailed => _t('Geçemediniz', 'Not passed');
  String get quizMultiple => _t('Birden çok seçenek', 'Multiple choice');
  String get quizUnavailable => _t(
    'Sınav soruları açılamadı. Merkeze bildirin.',
    'Quiz questions could not be loaded. Tell HQ.',
  );
  String get trainingFinish => _t('Eğitimi tamamla', 'Finish training');
  String get trainingPreview => _t('Önizle', 'Preview');
  String get trainingEdit => _t('Düzenle', 'Edit');
  String get trainingBumpVersion => _t(
    'İçerik değişti, herkes yeniden tamamlasın',
    'Content changed, everyone completes again',
  );
  String get trainingUpdated => _t('Eğitim güncellendi', 'Training updated');
  String minViewHint(int minutes) =>
      _t('En az $minutes dk izlenmeli', 'Watch at least $minutes min');
  String get courierDetail => _t('Detay', 'Details');
  String mapShipmentsTitle(int n) =>
      _t('Üzerindeki gönderiler ($n)', 'Parcels on hand ($n)');
  String locationAge(int minutes) => minutes < 1
      ? _t('Konum şimdi', 'Location now')
      : _t('Konum $minutes dk önce', 'Location $minutes min ago');
  String get opsGroupField => _t('Saha', 'Field');
  String get opsGroupStock => _t('Stok & zimmet', 'Stock & custody');
  String get opsGroupComms => _t('İletişim & eğitim', 'Comms & training');
  String get opsGroupBranch => _t('İş Ortağı', 'Partner');
  String get courierReturnTitle => _t('Kurye dönüş', 'Courier return');
  String get profileUser => _t('Kullanıcı bilgileri', 'User details');
  String get profileBranch => _t('İş ortağı bilgileri', 'Partner details');
  String get profileRole => _t('Rol / yetki', 'Role / permissions');
  String get profileCanOperate => _t('Operasyon', 'Operate');
  String get profileCanManage => _t('Yönetim', 'Manage');
  String get profileSettings => _t('Uygulama ayarları', 'App settings');
  String get profileTheme => _t('Koyu tema', 'Dark theme');
  String get profileMotion => _t('Hareket', 'Motion');
  String get motionAuto => _t('Otomatik', 'Auto');
  String get motionFull => _t('Tam', 'Full');
  String get motionReduced => _t('Azaltılmış', 'Reduced');
  String get profileLanguage => _t('Dil', 'Language');
  String get profileNotifications => _t('Bildirim ayarları', 'Notifications');
  String get profileHelp => _t('Yardım & destek', 'Help & support');
  String get profileAbout => _t('Hakkında', 'About');
  String get profileEmail => _t('E-posta', 'Email');
  String get subeInboxTitle => _t('Bildirimler', 'Notifications');
  String get subeAnnouncements => _t('Duyurular', 'Announcements');
  String get subeAlerts => _t('Operasyon uyarıları', 'Operational alerts');
  String get subeShiftsTitle => _t('Vardiya & İzin', 'Shifts & leave');
  String get subeShiftsTab => _t('Vardiya', 'Shifts');
  String get subeLeavesTab => _t('İzin istekleri', 'Leave requests');
  String get subeSmsTitle => _t('SMS', 'SMS');
  String get onShiftNow => _t('Vardiyada', 'On shift');
  String get plannedNotStarted => _t('Başlamadı', 'Not started');
  String get onLeaveLabel => _t('İzinli', 'On leave');
  String get plannedLabel => _t('Planlı', 'Planned');
  String get noPlanLabel => _t('Plan yok', 'No plan');
  String get offLabel => _t('Kapalı', 'Off');
  String shiftFlag(String code) => switch (code) {
    'PLANNED_NOT_STARTED' => _t('Planlı, başlamadı', 'Planned, not started'),
    'OUT_OF_PLAN' => _t('Plan dışı', 'Out of plan'),
    'WORKED_ON_LEAVE' => _t('İzinliyken çalıştı', 'Worked on leave'),
    'AUTO_CLOSED' => _t('Otomatik kapandı', 'Auto-closed'),
    _ => code,
  };
  String get approve => _t('Onayla', 'Approve');
  String get reject => _t('Reddet', 'Reject');
  String get rejectReason => _t('Ret nedeni', 'Rejection reason');
  String get leaveApproved => _t('İzin onaylandı', 'Leave approved');
  String get leaveRejected => _t('İzin reddedildi', 'Leave rejected');
  String get leaveHoliday => _t('Tatil', 'Holiday');
  String get leaveLeave => _t('İzin', 'Leave');
  String get smsTemplate => _t('Şablon', 'Template');
  String get smsToRecipients => _t('Gönderi alıcılarına', 'Shipment recipients');
  String get smsToCouriers => _t('Kuryelere', 'Couriers');
  String get smsSearchHint =>
      _t('Gönderi no veya alıcı adı', 'Shipment no or recipient');
  String get smsPreview => _t('Önizle', 'Preview');
  String smsSendN(int n) => _t('$n alıcıya gönder', 'Send to $n');
  String get smsQueued => _t('SMS kuyruğa alındı', 'SMS queued');
  String smsReach(int ok, int all) =>
      _t('$all alıcıdan $ok tanesine ulaşılabilir', '$ok of $all reachable');
  String get smsNoPhone => _t('Telefon yok', 'No phone');
  String get smsNoTemplates => _t('Tanımlı şablon yok', 'No templates defined');
  String mandatoryTrainingPending(int n) => _t(
    '$n zorunlu eğitim bekliyor. Eğitim menüsünden tamamlayın.',
    '$n mandatory trainings pending. Complete them from Training.',
  );
  String get mandatoryLabel => _t('Zorunlu', 'Mandatory');
  // Kuryeye dönük yalın durum cümleleri: tek bakışta "bir şey yapmam
  // gerekiyor mu?" sorusunu yanıtlar.
  String get allSentTitle => _t('Her şey gönderildi', 'Everything is sent');
  String get allSentBody =>
      _t('Yapman gereken bir şey yok.', 'Nothing for you to do.');
  String waitingToSend(int n) =>
      _t('$n kayıt gönderilmeyi bekliyor', '$n records waiting to send');
  String get waitingOnlineBody => _t(
    'İnternet var. Birazdan kendiliğinden gider.',
    'You are online. They will send on their own shortly.',
  );
  String get waitingOfflineBody => _t(
    'İnternet yok. Bağlantı gelince kendiliğinden gider.',
    'No internet. They will send when you are back online.',
  );
  String notSentTitle(int n) =>
      _t('$n kayıt gönderilemedi', '$n records could not be sent');
  String get notSentBody => _t(
    'İş ortağını ara ya da destek talebi aç.',
    'Call your partner or open a support request.',
  );
  String get autoSend => _t('Otomatik gönder', 'Send automatically');
  String get waitingList => _t('Bekleyen kayıtlar', 'Waiting records');
  String doneLine(int delivered, int failed) => failed == 0
      ? _t('$delivered teslim edildi', '$delivered delivered')
      : _t(
          '$delivered teslim edildi · $failed olmadı',
          '$delivered delivered · $failed failed',
        );
  String doneOf(int done, int total) => total == 0
      ? _t('Bugün için durak yok', 'No stops today')
      : _t('$done / $total bitti', '$done / $total done');
  String apptCount(int n) => _t('$n randevulu', '$n by appointment');
  String lateCount(int n) => _t('$n acil', '$n urgent');
  String toBranchCount(int n) =>
      _t('$n iş ortağına dönecek', '$n to return to partner');
  String get breakStart => _t('Molaya çık', 'Start break');
  String get breakEnd => _t('Moladan dön', 'End break');
  String get mockLocationWarning => _t(
    'Sahte konum uygulaması algılandı; konumunuz paylaşılmıyor.',
    'Mock location detected; your location is not being shared.',
  );
  String get syncBranchCount => _t('Sayım okutması', 'Count scan');
  String get syncBranchReturn =>
      _t('Kurye dönüşü okutması', 'Courier return scan');
  String get kpiCancelled => _t('Bugün iptal', 'Cancelled today');
  String get kpiPendingOps => _t('Bekleyen işlem', 'Pending actions');
  String get kpiReturnToCenter => _t('Merkeze iade', 'Return to HQ');
  String get kpiUrgent => _t('Acil', 'Urgent');
  String get kpiAwaitAccept =>
      _t('Kurye kabulü bekleyen', 'Awaiting courier accept');
  String get kpiAwaitReturn => _t('Dönüş bekleyen', 'Awaiting return');
  String lastSyncAt(String time) => _t('Son güncelleme $time', 'Updated $time');
  String get stageIncoming => _t('Geliyor', 'Incoming');
  String get stageAwaiting => _t('Zimmet bekliyor', 'Unassigned');
  String get stageInQueue => _t('Kabul bekliyor', 'Awaiting accept');
  String get filterPriority => _t('Öncelikli', 'Priority');
  String get filterLate => _t('Geciken', 'Late');
  String get cancelHandover => _t('Zimmeti iptal et', 'Cancel assignment');
  String get pickReason => _t('Neden seç', 'Pick a reason');
  String get noteOptional => _t('Not (isteğe bağlı)', 'Note (optional)');
  String get outOfRegion => _t('Bölge dışı', 'Out of region');
  String get dispatchNotReady => _t(
    'Gönderi dağıtıma hazır değil; atama reddedilebilir.',
    'Shipment is not ready for dispatch; assignment may be rejected.',
  );
  String selectedCount(int n) => _t('$n seçili', '$n selected');
  String get handoverCreated => _t(
    'Zimmet oluşturuldu. Kurye okutup kabul edince kesinleşir.',
    'Assignment created. It is final once the courier scans and accepts.',
  );
  String get courierChanged => _t(
    'Kurye değişikliği kaydedildi. Yeni kurye kabul edince geçerli olur.',
    'Courier change saved. It applies once the new courier accepts.',
  );
  String get handoverCancelled => _t(
    'Zimmet iptal edildi; gönderi iş ortağında.',
    'Assignment cancelled; shipment stays at partner.',
  );
  String get noCouriersToPick =>
      _t('Seçilebilecek kurye yok', 'No courier available');
  String get emptyShipments =>
      _t('Bugün için gönderi yok', 'No shipments for today');
  String get emptyCouriers => _t('Bağlı kurye yok', 'No couriers linked');
  String get noPermission =>
      _t('Bu işlem için yetkiniz yok', 'You are not allowed to do this');
  String get liveActive => _t('Aktif', 'Active');
  String get liveBreak => _t('Mola', 'Break');
  String get liveOffline => _t('Çevrimdışı', 'Offline');
  String holdingCount(int n) => _t('Üzerinde $n paket', 'Holding $n');
  String overdueCount(int n) => _t('$n geciken', '$n overdue');
  String lastSeenAt(String time) => _t('Son görülme $time', 'Last seen $time');
  String get awaitingAcceptTitle =>
      _t('Kurye kabulü bekleyenler', 'Awaiting courier accept');
  String get courierReturnsTitle => _t('Kurye dönüşleri', 'Courier returns');
  String get scanCourierReturn =>
      _t('Kurye dönüşü okut', 'Scan courier return');
  String get incomingTransfersTitle =>
      _t('Gelen transferler', 'Incoming transfers');
  String get scanIncoming => _t('Gelen kalemi okut', 'Scan incoming item');
  String get confirmTransfer => _t('Transferi onayla', 'Confirm transfer');
  String get confirmTransferHint => _t(
    'Okutulmayan kalemler eksik olarak kapatılır.',
    'Items not scanned are closed as missing.',
  );
  String get nothingWaiting => _t('Bekleyen yok', 'Nothing waiting');
  String get pickWarehouse => _t('Depo seç', 'Pick a warehouse');
  String get noCountWarehouse =>
      _t('Stok yönetimli depo tanımlı değil', 'No stock-managed warehouse');
  String get resumeCount => _t('Devam et', 'Resume');
  String get finishCount => _t('Sayımı tamamla', 'Finish count');
  String get countInReview => _t('İncelemede', 'In review');
  String get countInReviewHint => _t(
    'Sayım tamamlandı. Farklı satırlara neden girin; onay merkezde yapılır.',
    'Count finished. Add reasons to variance lines; approval happens at HQ.',
  );
  String get countSystem => _t('Sistem', 'System');
  String get countCounted => _t('Sayılan', 'Counted');
  String get countNoVariance => _t('Fark yok', 'No variance');
  String get uncountedAsZero =>
      _t('Sayılmayanları sıfır say', 'Treat uncounted as zero');
  String pendingScans(int n) =>
      _t('$n okutma gönderilmeyi bekliyor', '$n scans waiting to send');
  String get recentScansTitle => _t('Son okutmalar', 'Recent scans');
  String get transferTypeLabel => _t('Transfer türü', 'Transfer type');
  String get transferCenter => _t('Merkez', 'Destination');
  String get sendTransfer => _t('Transferi gönder', 'Send transfer');
  String get draftEmpty => _t(
    'Okutarak gönderi veya koli ekleyin.',
    'Scan to add shipments or parcels.',
  );
  String get transferSent =>
      _t('Transfer merkeze sevk edildi', 'Transfer dispatched to HQ');
  String get recentTransfers => _t('Son transferler', 'Recent transfers');
  String get parcelLabel => _t('Koli', 'Parcel');
  String get eodAwaitingResult => _t('Sonuç bekleyenler', 'Awaiting result');
  String get eodOverdueTitle => _t('Gecikenler', 'Overdue');
  String get resultMissing => _t('Sonuç girilmemiş', 'No result entered');
  String get scanDone => _t('Bitti', 'Done');
  String get subeLabelsTitle => _t('Etiket', 'Labels');
  String get subePerformanceTitle => _t('Performans', 'Performance');
  String get labelType => _t('Etiket türü', 'Label type');
  String get labelQuantity => _t('Adet', 'Quantity');
  String get labelShipmentRef =>
      _t('Gönderi no (isteğe bağlı)', 'Shipment no (optional)');
  String get labelShipmentRefHint => _t(
    'Boş bırakılırsa gönderiye bağlı olmayan koli / iç barkod üretilir.',
    'Leave empty for a standalone parcel / internal barcode.',
  );
  String get generateLabels => _t('Etiket üret', 'Generate labels');
  String get printerAddress => _t('Yazıcı adresi (IP)', 'Printer address (IP)');
  String get printerHint => _t(
    'Aynı ağdaki Zebra yazıcı, örn. 192.168.1.50',
    'Zebra printer on the same network, e.g. 192.168.1.50',
  );
  String printLabelsN(int n) => _t('$n etiketi yazdır', 'Print $n labels');
  String get printLabel => _t('Yazdır', 'Print');
  String get labelsPrinted => _t('Yazıcıya gönderildi', 'Sent to printer');
  String webLabelsReady(int n) => _t('$n etiket hazır', '$n labels ready');
  String get webPrintHint => _t(
    'Açılan menüden Yazdır\'ı seçin; etiket AirPrint yazıcıdan 100×75 mm basılır.',
    'Choose Print in the menu; the label prints 100×75 mm on an AirPrint printer.',
  );
  String get webPrintNow => _t('Yazdır', 'Print');
  String get webPrinterNote => _t(
    'Web sürümünde yazıcı ayarı yok: etiketler telefonun yazdırma menüsüyle (AirPrint) basılır.',
    'No printer setup on the web: labels print through the phone\'s print menu (AirPrint).',
  );
  String get newLabels => _t('Yeni etiketler', 'New labels');
  String get recentLabels => _t('Son etiketler', 'Recent labels');
  String printedTimes(int n) => _t('$n kez basıldı', 'Printed $n times');
  String get notPrinted => _t('Basılmadı', 'Not printed');
  String labelTypeName(String code) => switch (code) {
    'CASE' => _t('Koli', 'Case'),
    'PACKAGE' => _t('Paket', 'Package'),
    'ITEM' => _t('Ürün', 'Item'),
    _ => code,
  };
  String get rangeToday => _t('Bugün', 'Today');
  String get range7d => _t('7 gün', '7 days');
  String get range30d => _t('30 gün', '30 days');
  String get perfDeliveryRate => _t('Teslim oranı', 'Delivery rate');
  String get perfFirstAttempt => _t('İlk denemede', 'First attempt');
  String get perfAvgMinutes => _t('Ort. süre (dk)', 'Avg. minutes');
  String get perfSla => _t('Zamanında teslim', 'On-time delivery');
  String get perfAttempted => _t('Denenen gönderi', 'Attempted');
  String get perfFailed => _t('Başarısız deneme', 'Failed attempts');
  String get perfTruncated => _t(
    'Kayıt sınırı aşıldı; rakamlar eksik olabilir.',
    'Record limit exceeded; figures may be partial.',
  );
  String get perfByCourier => _t('Kurye bazında', 'By courier');
  String get perfDaily => _t('Günlük', 'Daily');
  String get acceptScanned => _t('İçeri al', 'Take in');
  String acceptScannedN(int n) => _t('İçeri al · $n', 'Take in · $n');
  String remainingItems(int n) =>
      _t('$n kalem okutulmadı', '$n items not scanned');
  String transferLineState(String code) => switch (code) {
    'IN' => _t('İçeride', 'In'),
    'SCANNED' => _t('Okundu', 'Scanned'),
    'PENDING' => _t('Bekliyor', 'Pending'),
    'MISSING' => _t('Eksik', 'Missing'),
    'EXCEPTION' => _t('Sorunlu', 'Exception'),
    _ => code,
  };
  String transferTypeName(String code) => switch (code) {
    'RETURN' => _t('İade', 'Return'),
    'EQUIPMENT' => _t('Ekipman', 'Equipment'),
    'PHYSICAL_DOCUMENT' => _t('Evrak', 'Documents'),
    'CARD_RETURN' => _t('Kart iadesi', 'Card return'),
    'BRANCH_TRANSFER' => _t('İş ortağı transferi', 'Partner transfer'),
    'OTHER' => _t('Diğer', 'Other'),
    _ => code,
  };
  String countReasonName(String code) => switch (code) {
    'MISCOUNT' => _t('Sayım hatası', 'Miscount'),
    'DAMAGE' => _t('Hasar', 'Damage'),
    'LOSS' => _t('Kayıp', 'Loss'),
    'RECORD_ERROR' => _t('Kayıt hatası', 'Record error'),
    'FOUND' => _t('Bulundu', 'Found'),
    'RETURN_PENDING' => _t('İade bekliyor', 'Return pending'),
    'OTHER' => _t('Diğer', 'Other'),
    _ => code,
  };
  String get subeLogout => _t('Çıkış yap', 'Sign out');
  // ---- Giriş akışı (mockup 01–03) ----
  String get loginRoleCourier => _t('Kurye', 'Courier');
  String get loginRoleBranch => _t('İş Ortağı', 'Partner');
  String get loginOr => _t('veya', 'or');
  String get identifierLabel => _t('Telefon / E-posta', 'Phone / Email');
  String get phoneHint => _t('0 5XX XXX XX XX', '0 5XX XXX XX XX');
  String get noAccount => _t('Hesabınız yok mu?', 'No account?');
  String get getSupport => _t('Destek alın', 'Get support');
  String get smsVerifyTitle => _t('SMS Doğrulama', 'SMS verification');
  String smsSentTo(String phone) => _t(
    '$phone numarasına gönderilen kodu giriniz.',
    'Enter the code sent to $phone.',
  );
  String get smsSentGeneric =>
      _t('Telefonunuza gönderilen kodu giriniz.', 'Enter the code we sent you.');
  String get resendNow => _t('Kodu tekrar gönder', 'Send the code again');
  String get passwordTile => _t('Şifre', 'Password');

  String get openProfile => _t('Profili aç', 'Open profile');
  String get fieldAppVersion => _t(
    'v${const String.fromEnvironment('FLUTTER_BUILD_NAME', defaultValue: '1.1.4')} · Dijigoo',
    'v${const String.fromEnvironment('FLUTTER_BUILD_NAME', defaultValue: '1.1.4')} · Dijigoo',
  );
  String get demoCodesHint =>
      _t('Giriş 123456  ·  Teslim 482913', 'Login 123456  ·  Delivery 482913');
  String get storageLockedTitle =>
      _t('Güvenli depo açılamadı', 'Secure storage could not be opened');
  String get storageLockedBody => _t(
    'Saha verisi bu cihazda şifrelenemiyor. Cihazı yeniden başlatıp tekrar deneyin. Sorun sürerse operasyona bildirin.',
    'Field data cannot be encrypted on this device. Restart the device and try again. If it continues, contact operations.',
  );
  String get otpMismatchAsk =>
      _t('Kod eşleşmedi. Alıcıya yeniden sorun.', 'Code did not match. Ask the recipient again.');
  String get noNotifBody =>
      _t('Atama ve iptaller burada görünür.', 'Assignments and cancellations show up here.');
  String get ticketsEmptyBody =>
      _t('Konu ve açıklama yazıp gönder.', 'Write a subject and a note, then send.');
  String get categoryCaps => _t('KATEGORİ', 'CATEGORY');
  String get emptyOpenTitle =>
      _t('Bekleyen görev yok — hepsi tamam.', 'No open stops — all done.');
  String get emptyOpenBody =>
      _t('Yeni durak gelince burada görünür.', 'New stops will appear here.');
  String get emptyDeliveredTitle =>
      _t('Henüz teslimat yapılmadı.', 'No deliveries yet.');
  String get emptyDeliveredBody =>
      _t('Teslim ettiğin duraklar bu sekmede.', 'Delivered stops show in this tab.');
  String get emptyReturnTitle => _t('İade kaydı yok.', 'No returns.');
  String get emptyReturnBody =>
      _t('İade ve iptaller burada durur.', 'Returns and cancellations stay here.');
  String get codeShort => _t('Kod', 'Code');
  String get noOpenTasksLeft => _t(
    'Şu an bekleyen durağın yok. Yenisi atanınca burada göreceksin.',
    'No open tasks left — a new stop will show up here.',
  );
  String slaLeft(String label) => _t('$label kaldı', '$label left');
  String get askRecipient => _t('Alıcıdan istenecek', 'Ask the recipient');
  String get couldNotDeliverShort => _t('Teslim edilemedi', 'Could not deliver');
  String get userSection => _t('Kullanıcı', 'User');
  String get editFieldsHint =>
      _t('Her alanı ayrı ayrı düzenleyebilirsin.', 'You can edit each field separately.');
  String get phoneCaps => _t('TELEFON', 'PHONE');
  String get todayCaps => _t('BUGÜN', 'TODAY');
  String get weekly => _t('Haftalık', 'Weekly');
  String get bonuses => _t('Primler', 'Bonuses');
  String get monthlyFixed => _t('AYLIK SABİT', 'MONTHLY FIXED');
  String get agencyMonthly =>
      _t('ACENTA · AYLIK KARŞILIK', 'AGENCY · MONTHLY EQUIV.');
  String get agencyPricingHint => _t(
    'Fiyatlandırma acenta tarafından yönetilir.',
    'Pricing is managed by the partner.',
  );
  String get fixedMonthlyHint => _t(
    'Sabit aylık ücret alıyorsun. Teslimat başına tutar gösterilmez.',
    'You are on a fixed monthly rate. Per-delivery amounts are hidden.',
  );
  String get pickDepot => _t('Teslim alacağın depoyu seç.', 'Pick the depot you will collect from.');
  String get depotShipments => _t('Bu depodaki gönderiler', 'Shipments at this depot');
  String get backgroundSend => _t('Otomatik gönderim', 'Auto send');
  String get workerOn => _t('Hat açık — kuyruk kendi gider', 'Line open — queue sends itself');
  String get workerOff => _t('Hat kapalı — sen gönderirsin', 'Line closed — you send');
  String get queueEmptyAllSent =>
      _t('Kuyruk boş, tüm kayıtlar merkeze iletildi.', 'Queue is empty. All records were sent.');
  String get hubLine => _t('Merkez hattı', 'Hub line');
  String get hubLinked => _t('Bağlı', 'Linked');
  String get hubOffline => _t('Hat yok', 'No line');
  String get hubFlushing => _t('Kuyruk merkeze gidiyor', 'Queue going to hub');
  String get hubQueuedOnPhone =>
      _t('Kayıtlar telefonda bekliyor', 'Records waiting on the phone');
  String hubQueuedCount(int n) =>
      _t('$n kayıt sırada', '$n records in line');
  String get phoneEnd => _t('Telefon', 'Phone');
  String get hubEnd => _t('Merkez', 'Hub');
  String get inLine => _t('Bekliyor', 'Waiting');
  String get queuedRecord => _t('Kayıt', 'Record');
  String get shiftRecord => _t('Vardiya', 'Shift');
  String get syncShiftStart => _t('Vardiya açıldı', 'Shift started');
  String get syncShiftEnd => _t('Vardiya kapandı', 'Shift ended');
  String get syncCustodyHandover => _t('Zimmet teslimi', 'Custody handover');
  String get syncSupportTicket => _t('Destek kaydı', 'Support ticket');
  String get syncAccepted => _t('Görevi aldı', 'Accepted the stop');
  String get syncEnRoute => _t('Yola çıktı', 'On the way');
  String get syncArrived => _t('Kapıya vardı', 'Arrived at the door');
  String get syncStarted => _t('Teslime başladı', 'Started the delivery');
  String get syncFailedStop => _t('Teslim edilemedi', 'Could not deliver');
  String get syncDelivered => _t('Teslim edildi', 'Delivered');
  String get syncStepGeneric => _t('Teslim adımı', 'Delivery step');
  String get syncStepArrive => _t('Varış kontrolü', 'Arrival check');
  String get syncStepBarcode => _t('Barkod okutuldu', 'Barcode scanned');
  String get syncStepWho => _t('Teslim alan seçildi', 'Recipient chosen');
  String get syncStepPhoto => _t('Teslim fotoğrafı', 'Delivery photo');
  String get syncStepSign => _t('İmza alındı', 'Signature taken');
  String get syncStepOtp => _t('Teslim kodu', 'Delivery code');
  String get syncStepAbsentNote => _t('Alıcı yok notu', 'Recipient-absent note');
  String get syncStepDoorPhoto => _t('Kapı fotoğrafı', 'Door photo');
  String get syncStepAddressPhoto => _t('Adres fotoğrafı', 'Address photo');
  String get syncStepRefuse => _t('Teslim reddi', 'Delivery refused');

  String syncTransitionOf(String to) => switch (to) {
    'ACCEPTED' => syncAccepted,
    'EN_ROUTE' => syncEnRoute,
    'ARRIVED' => syncArrived,
    'IN_PROGRESS' => syncStarted,
    'FAILED' => syncFailedStop,
    _ => syncStarted,
  };

  String syncOutcomeOf(String code) => switch (code) {
    'DELIVERED' => syncDelivered,
    'RECIPIENT_ABSENT' || 'ALICI_YOK' => reasonRecipientAbsent,
    'ADDRESS_NOT_FOUND' => reasonAddressNotFound,
    'REFUSED' => reasonRefused,
    'TESLIM_EDILEMEDI' || 'FAILED' => syncFailedStop,
    _ => code.isEmpty ? queuedRecord : code,
  };

  String syncStepOf(String key) => switch (key) {
    'varis_kontrolu' => syncStepArrive,
    'barkod_okut' => syncStepBarcode,
    'alici_kim' => syncStepWho,
    'teslim_fotografi' => syncStepPhoto,
    'alici_imza' => syncStepSign,
    'otp_dogrula' => syncStepOtp,
    'yok_notu' => syncStepAbsentNote,
    'yok_kanit_fotografi' => syncStepDoorPhoto,
    'adres_kanit_fotografi' => syncStepAddressPhoto,
    'ret_nedeni' => syncStepRefuse,
    _ => syncStepGeneric,
  };
  String get failed => _t('Gönderilemedi', 'Not sent');
  String get pickDocType =>
      _t('Doğrulanacak belge türünü seç.', 'Choose the document type to verify.');
  String get chipRead => _t('Kimlik okundu', 'ID read');
  String get nfcReady => _t('Hazır', 'Ready');
  String get mrzVerified =>
      _t('Kimlik bilgileri doğrulandı', 'ID details verified');
  String get holdIdBack =>
      _t('Kimliği telefonun arkasına yaklaştır', 'Hold the ID to the back of the phone');
  String get docNo => _t('BELGE NO', 'DOC NO');
  String get dobYymmdd => _t('DOĞUM TARİHİ (YYMMDD)', 'DATE OF BIRTH (YYMMDD)');
  String itemsWithRef(int n, String? ref) => ref == null
      ? itemsCount(n)
      : _t('$n kalem · $ref', '$n items · $ref');
  String listSummary(int total, int open, String? km) => km == null
      ? _t('$total durak · $open açık', '$total stops · $open open')
      : _t('$total durak · $open açık · $km km', '$total stops · $open open · $km km');

  String weekdayAt(int i) => switch (i) {
    0 => weekdayMon,
    1 => weekdayTue,
    2 => weekdayWed,
    3 => weekdayThu,
    4 => weekdayFri,
    5 => weekdaySat,
    _ => weekdaySun,
  };

  String failReasonOf(String r) => switch (r) {
    'Adres bulunamadı' => reasonAddressNotFound,
    'Alıcı adreste yok' => reasonRecipientAbsent,
    'Alıcı teslim almadı' => reasonRefused,
    'Adres hatalı' => reasonWrongAddress,
    'Siteye giriş izni yok' => reasonNoAccess,
    _ => r,
  };

  String categoryOf(String code) => switch (code) {
    'APP_ISSUE' => appSection,
    'ADDRESS_PROBLEM' => _t('Adres', 'Address'),
    'RECIPIENT_UNREACHABLE' =>
      _t('Alıcıya ulaşılamıyor', 'Recipient unreachable'),
    'VEHICLE' => _t('Araç', 'Vehicle'),
    'ACCIDENT' => _t('Kaza', 'Accident'),
    'SECURITY' => _t('Güvenlik', 'Security'),
    'PAYMENT' => _t('Ödeme', 'Payment'),
    'OTHER' => _t('Diğer', 'Other'),
    _ => code,
  };

  String statusOf(TaskStatus s) => switch (s) {
    TaskStatus.delivered => statusDelivered,
    TaskStatus.failed => statusFailed,
    TaskStatus.queued => statusQueued,
    TaskStatus.inProgress => statusInProgress,
    TaskStatus.assigned => statusAssigned,
    TaskStatus.cancelled => statusCancelled,
  };

  String kindOf(TaskKind k) => switch (k) {
    TaskKind.delivery => kindDelivery,
    TaskKind.pickup => kindPickup,
    TaskKind.document => kindDocument,
  };

  String notifTitle(String title) => switch (title) {
    'Yeni durak atandı' => notifNewStop,
    'Zimmet onaylandı' => notifCustody,
    'Zimmet size geçti' => notifCustodyTaken,
    'Kayıt gönderilemedi' => notifSyncFail,
    'Prim güncellendi' => notifBonus,
    'Vardiya hatırlatması' => notifShift,
    'Durak çekildi' => notifStopPulled,
    'Durak iptal' => notifStopCancelled,
    'SLA riskte' => notifSlaRisk,
    'SLA uzatıldı' => notifSlaExtended,
    _ => title,
  };

  // Ziyaret akışı (kontrol listeli fotoğraf + anket)
  String get visitCouldNot => _t('Ziyareti yapamadım', "Couldn't do the visit");
  String get visitSlide =>
      _t('Check-out için kaydır', 'Slide to check out');
  String get visitBackToDone => _t('Ziyareti yapabildim', 'I did the visit');
  String get visitWhyTitle => _t('Neden yapamadın?', 'Why not?');
  String get visitPickReason => _t('Bir neden seç.', 'Pick a reason.');
  String get visitNoteHint =>
      _t('Kısaca ne oldu? (istersen yaz)', 'What happened? (optional)');
  String get visitTakePhoto => _t('Fotoğraf çek', 'Take photo');
  String get startNeedsLocation => _t(
    'Konumun alınamadı. Konum iznini aç, açık alana çıkıp tekrar dene.',
    'Could not get your location. Allow location, step outside and try again.',
  );
  String get visitPhotoReady => _t('Fotoğraf hazır', 'Photo ready');
  String get visitPhotoNeeded =>
      _t('Önce fotoğrafı çek.', 'Take the photo first.');
  String get visitChecklistTitle => _t(
    'Göndermeden önce bak, hepsini işaretle',
    'Check each item before sending',
  );
  String get visitChecklistNeeded =>
      _t('Listedeki her maddeyi işaretle.', 'Tick every item on the list.');
  String visitPhotoCount(int n, int total) =>
      _t('Fotoğraf $n / $total', 'Photo $n / $total');
  String visitQuality(String quality) => switch (quality) {
    'DARK' => _t('Fotoğraf karanlık çıktı.', 'The photo is too dark.'),
    'BRIGHT' => _t('Fotoğraf çok parlak çıktı.', 'The photo is too bright.'),
    'BLURRY' => _t('Fotoğraf bulanık çıktı.', 'The photo is blurry.'),
    _ => '',
  };
  String get visitQualityAsk => _t(
    'Tekrar çekmeni öneririz. Yine de bunu kullanacaksan nedenini seç.',
    'Please retake it. To use it anyway, pick a reason.',
  );
  String get visitOverrideNeeded =>
      _t('Tekrar çek ya da bir neden seç.', 'Retake it or pick a reason.');
  String visitOverride(String code) => switch (code) {
    'LIGHTING' => _t('Ortam karanlık, ışık yetersiz', 'Not enough light here'),
    'REFLECTIVE' => _t('Cam ya da yüzey parlıyor', 'Glass or surface reflects'),
    'NO_RETAKE' => _t('Tekrar çekme imkânım yok', "I can't retake it"),
    _ => _t('Başka bir neden', 'Another reason'),
  };
  String get visitSurveyMissing =>
      _t('Zorunlu soruların hepsini yanıtla.', 'Answer every required question.');
  String get visitRequired => _t('Zorunlu', 'Required');
  String get visitYes => _t('Evet', 'Yes');
  String get visitNo => _t('Hayır', 'No');
  String get visitPickDate => _t('Tarih seç', 'Pick a date');
  String get visitSend => _t('Check-out yap', 'Check out');
  String get visitOffline => _t(
    'İnternet yok. Bağlantı gelince tekrar dene.',
    'No internet. Try again when you are connected.',
  );
  String get visitUploadFailed => _t(
    'Fotoğraf yüklenemedi. Tekrar dene.',
    'Photo upload failed. Try again.',
  );
  String get visitPhotoUnavailable => _t(
    'Kamera açılamadı. Kamera iznini kontrol edip tekrar dene.',
    'Camera could not open. Check the camera permission and try again.',
  );
  String get visitNoReasons => _t(
    'Nedenler yüklenemedi. Aşağı çekip yenile.',
    'Reasons could not be loaded. Try again.',
  );

  /// Sunucunun ziyareti reddetme kodu → kuryenin anlayacağı cümle. Kod `:`
  /// ile ek bilgi taşıyabilir (ör. `PX_STICKER_PHOTOS_REQUIRED:1/3`).
  String visitError(
    String code, {
    List<String> missing = const [],
    String? serverMessage,
  }) {
    final key = code.split(':').first;
    switch (key) {
      case 'PX_STICKER_SURVEY_CONTRADICTS_DELIVERY':
        return _t(
          'Ankette sticker yapıştırılmadı dedin. Anketi düzelt ya da "Ziyareti yapamadım" ile kapat.',
          'The survey says the sticker was not applied. Fix the survey or close the visit as not done.',
        );
      case 'PX_STICKER_SURVEY_CONTRADICTS_FAILURE':
        return _t(
          'Ankette sticker yapıştırıldı dedin. Anketi düzelt ya da ziyareti tamamlandı olarak kapat.',
          'The survey says the sticker was applied. Fix the survey or close the visit as done.',
        );
      case 'PX_STICKER_SURVEY_REASON_MISMATCH':
        return _t(
          'Anketteki iptal nedeni, seçtiğin nedenle aynı olmalı.',
          'The cancel reason in the survey must match the reason you picked.',
        );
      case 'PX_STICKER_SURVEY_REQUIRED':
      case 'PX_STICKER_SURVEY_INCOMPLETE':
      case 'FORM_FIELD_REQUIRED':
      case 'FORM_FIELD_INVALID':
        return _t('Ankette eksik yanıt var.', 'The survey is incomplete.');
      case 'PX_STICKER_PHOTOS_REQUIRED':
        return _t('Eksik fotoğraf var.', 'A photo is missing.');
      case 'PX_STICKER_LOCATION_REQUIRED':
      case 'LOCATION_PAIR_REQUIRED':
        return _t(
          'Konumun alınamadı. Konum iznini aç, açık alana çık ve tekrar dene.',
          'Could not get your location. Allow location, step outside and try again.',
        );
      case 'PX_STICKER_TOO_FAR_FROM_ADDRESS':
        return _t(
          'Adrese uzak görünüyorsun. Adrese yaklaşıp tekrar dene.',
          'You seem far from the address. Get closer and try again.',
        );
      case 'PX_STICKER_FAILURE_REASON_REQUIRED':
      case 'DELIVERY_REASON_REQUIRED':
        return visitPickReason;
      case 'TASK_NOT_STARTED':
        return _t('Önce görevi başlat.', 'Start the task first.');
      case 'PHOTO_UNAVAILABLE':
        return visitPhotoUnavailable;
      case 'DELIVERY_REQUIREMENTS_MISSING':
        final names = {
          'PHOTO': _t('fotoğraf', 'photo'),
          'FORM': _t('anket', 'survey'),
          'LOCATION': _t('konum', 'location'),
          'SIGNATURE': _t('imza', 'signature'),
          'OTP': _t('doğrulama kodu', 'code'),
        };
        final list = [
          for (final m in missing.toSet())
            if (names[m] != null) names[m]!,
        ];
        if (list.isNotEmpty) {
          return _t(
            'Eksik: ${list.join(', ')}.',
            'Missing: ${list.join(', ')}.',
          );
        }
    }
    return serverMessage ??
        _t('Gönderilemedi. Tekrar dene.', 'Could not send. Try again.');
  }

  /// JetDiji SMS giriş hata kodları; tanınmayan kodda null.
  String? smsLoginError(String? code, int? remainingAttempts) => switch (code) {
    'SMS_CODE_INVALID' => remainingAttempts == null
        ? _t('Kod yanlış. Tekrar dene.', 'Wrong code. Try again.')
        : _t(
            'Kod yanlış. $remainingAttempts deneme hakkın kaldı.',
            'Wrong code. $remainingAttempts attempts left.',
          ),
    'SMS_CODE_EXPIRED' => _t(
      'Kodun süresi doldu. Yeni kod iste.',
      'The code expired. Ask for a new one.',
    ),
    'SMS_CODE_TOO_MANY_ATTEMPTS' || 'SMS_CODE_TOO_MANY_REQUESTS' => _t(
      'Çok fazla deneme yapıldı. Biraz bekleyip yeni kod iste.',
      'Too many attempts. Wait a bit and ask for a new code.',
    ),
    'COURIER_NOT_FOUND' => _t(
      'Bu numaraya kayıtlı kurye bulunamadı.',
      'No courier is registered with this number.',
    ),
    'SMS_SEND_FAILED' => _t(
      'Kod gönderilemedi. Biraz sonra tekrar dene.',
      'Could not send the code. Try again shortly.',
    ),
    'ACCOUNT_TEMPORARILY_LOCKED' => _t(
      'Hesabın kısa süreliğine kilitlendi. Biraz sonra tekrar dene.',
      'Your account is locked for a short time. Try again later.',
    ),
    'ACCOUNT_NOT_ACTIVE' => _t(
      'Hesabın henüz açılmamış. İş ortağınla görüş.',
      'Your account is not active yet. Contact your partner.',
    ),
    'VALIDATION_ERROR' => _t(
      'Kod 6 haneli olmalı.',
      'The code must be 6 digits.',
    ),
    _ => null,
  };

  // Tutanak, zimmet geçmişi, duyuru onayı
  String get reportTitle => _t('Tutanak', 'Report');
  String get reportNew => _t('Yeni tutanak', 'New report');
  String reportType(String code) => switch (code) {
    'DELIVERY' => _t('Teslim', 'Delivery'),
    'PICKUP' => _t('Teslim alma', 'Pickup'),
    'DAMAGE' => _t('Hasar', 'Damage'),
    _ => _t('Diğer', 'Other'),
  };
  String get reportNoteHint => _t('Ne oldu? Kısaca yaz.', 'What happened?');
  String get reportOtherName =>
      _t('Karşı tarafın adı soyadı', "Other party's full name");
  String get reportYourSign => _t('Senin imzan', 'Your signature');
  String get reportOtherSign => _t('Karşı tarafın imzası', "Other party's signature");
  String get reportSend => _t('Tutanağı gönder', 'Send report');
  String get reportSent => _t('Tutanak gönderildi.', 'Report sent.');
  String get reportNeedName =>
      _t('Karşı tarafın adını yaz.', "Write the other party's name.");
  String get reportNeedSigns =>
      _t('İki imza da gerekli.', 'Both signatures are needed.');
  String get reportFailed => _t(
    'Tutanak gönderilemedi. Tekrar dene.',
    'Could not send the report. Try again.',
  );
  String get reportPast => _t('Önceki tutanaklar', 'Earlier reports');
  String get custodyHistoryTitle => _t('Zimmet geçmişi', 'Custody history');
  String get reportFailedLoad =>
      _t('Liste yüklenemedi.', 'Could not load the list.');
  String get custodyHistoryEmpty =>
      _t('Henüz zimmet hareketin yok.', 'No custody moves yet.');
  String custodyMove(bool incoming) =>
      incoming ? _t('Aldın', 'Received') : _t('Verdin', 'Handed over');
  String custodyMoveStatus(String status) => switch (status) {
    'PENDING' => _t('Bekliyor', 'Pending'),
    'ACCEPTED' => _t('Kabul edildi', 'Accepted'),
    'ACCEPTED_DAMAGED' => _t('Hasarlı kabul edildi', 'Accepted damaged'),
    'REJECTED' => _t('Reddedildi', 'Rejected'),
    'CANCELLED' => _t('İptal edildi', 'Cancelled'),
    _ => '',
  };
  String get announcementAck => _t('Okudum, anladım', 'Read and understood');

  // Zimmet uyuşmazlığı: kurye bildirir, zimmeti veren şube görür.
  String get disputeTitle => _t('Uyuşmazlık bildir', 'Report a discrepancy');
  String disputeType(String code) => switch (code) {
    'MISSING' => _t('Eksik', 'Missing'),
    'EXCESS' => _t('Fazla', 'Excess'),
    'DAMAGED' => _t('Hasarlı', 'Damaged'),
    'WRONG_ITEM' => _t('Yanlış ürün', 'Wrong item'),
    _ => _t('Diğer', 'Other'),
  };
  String disputeTypeHint(String code) => switch (code) {
    'MISSING' => _t('Listede var, elimde yok', 'On the list, not in hand'),
    'EXCESS' => _t('Elimde var, listede yok', 'In hand, not on the list'),
    'DAMAGED' => _t('Gönderi hasarlı geldi', 'The parcel arrived damaged'),
    'WRONG_ITEM' => _t(
      'Listedekinin yerine başka ürün geldi',
      'A different item came instead',
    ),
    _ => _t('Başka bir sorun', 'Another problem'),
  };
  String get disputePickItem => _t('Gönderiyi seçin', 'Choose the parcel');
  String get disputeNoItems =>
      _t('Kabul bekleyen gönderi yok', 'No parcels awaiting acceptance');
  String get disputeScanCode => _t('Okutulan kod', 'Scanned code');
  String get disputeNote => _t('Açıklama', 'Description');
  String get disputeNoteOptional =>
      _t('Açıklama (isteğe bağlı)', 'Description (optional)');
  String get disputeSend => _t('Bildir', 'Report');
  String get disputePhotoAdd => _t('Fotoğraf ekle', 'Add photo');
  String get disputePhotoAdded => _t('Fotoğraf eklendi', 'Photo added');
  String get disputePhotoRemove => _t('Kaldır', 'Remove');
  String disputeSent(String? ticket) => ticket == null || ticket.isEmpty
      ? _t('Uyuşmazlık bildirildi', 'Discrepancy reported')
      : _t('Bildirildi · $ticket', 'Reported · $ticket');
  String get disputeMine =>
      _t('Uyuşmazlık bildirimlerim', 'My discrepancy reports');
  String disputeStatus(String code) => switch (code) {
    'NEW' || 'OPEN' => _t('Yeni', 'New'),
    'IN_PROGRESS' || 'ASSIGNED' || 'WAITING' => _t('İnceleniyor', 'In review'),
    'RESOLVED' => _t('Çözüldü', 'Resolved'),
    'CLOSED' => _t('Kapandı', 'Closed'),
    _ => code,
  };
  String disputeError(String code) => switch (code) {
    'DISPUTE_ITEM_REQUIRED' => _t(
      'Listeden bir gönderi seçin.',
      'Choose a parcel from the list.',
    ),
    'DISPUTE_ITEM_NOT_FOUND' => _t(
      'Bu gönderi son 30 günde size zimmetlenmemiş.',
      'This parcel was not assigned to you in the last 30 days.',
    ),
    'DISPUTE_SCAN_REQUIRED' => _t(
      'Okutulan kodu girin.',
      'Enter the scanned code.',
    ),
    'DISPUTE_NOTE_REQUIRED' => _t('Açıklama yazın.', 'Write a description.'),
    'DISPUTE_PHOTO_SHIPMENT_REQUIRED' => _t(
      'Fotoğraf yalnız bir gönderiye bağlı bildirime eklenebilir. Fotoğrafı kaldırıp gönderin.',
      'A photo can only be added when the report is linked to a parcel. Remove it and send.',
    ),
    'FILE_TOO_LARGE' => _t(
      'Fotoğraf çok büyük (en fazla 10 MB).',
      'The photo is too large (max 10 MB).',
    ),
    _ => _t(
      'Bildirim gönderilemedi. Tekrar deneyin.',
      'Could not send. Try again.',
    ),
  };
  String get branchDisputesTab => _t('Uyuşmazlık', 'Disputes');
  String get branchDisputesNote => _t(
    'Kuryelerin bu iş ortağından aldığı zimmet için bildirdikleri. Çözüm operasyon ekibinde.',
    'Reported by couriers for custody from this partner. Operations resolves them.',
  );
  String get branchDisputesEmpty =>
      _t('Bildirilen uyuşmazlık yok', 'No discrepancies reported');

  // Ödeme bilgisi (IBAN)
  String get paymentInfoTitle => _t('Ödeme bilgisi', 'Payment details');
  String get paymentInfoEmpty => _t('Henüz IBAN eklenmedi', 'No IBAN added yet');
  String get paymentHolder => _t('Hesap sahibi', 'Account holder');
  String get paymentIban => _t('IBAN', 'IBAN');
  String get paymentAdd => _t('IBAN ekle', 'Add IBAN');
  String get paymentChange => _t('IBAN değiştir', 'Change IBAN');
  String get paymentSave => _t('Doğrulamaya gönder', 'Send for verification');
  String get paymentIbanInvalid => _t(
    'IBAN, TR ile başlayan 26 karakter olmalı.',
    'IBAN must be 26 characters starting with TR.',
  );
  String get paymentSaved =>
      _t('IBAN doğrulamaya gönderildi', 'IBAN sent for verification');
  String paymentStatus(String code) => switch (code) {
    'VERIFIED' => _t('Doğrulandı', 'Verified'),
    'PENDING_VERIFICATION' => _t('Doğrulama bekliyor', 'Awaiting verification'),
    'REJECTED' => _t('Reddedildi', 'Rejected'),
    'CHANGE_REQUESTED' => _t('Düzeltme istendi', 'Change requested'),
    _ => _t('Taslak', 'Draft'),
  };
  String paymentPaidTo(String iban) =>
      _t('Ödemeler şimdilik şu hesaba: $iban', 'Payments go to: $iban for now');
  String get paymentHint => _t(
    'Hesap sahibi adını kayıtlı adınızla aynı yazın; farklıysa merkez elle inceler.',
    'Write the holder name as registered; otherwise HQ reviews it manually.',
  );
  String paymentError(String code) => switch (code) {
    'BANK_ACCOUNT_ALREADY_EXISTS' => _t(
      'Bu IBAN zaten kayıtlı.',
      'This IBAN is already registered.',
    ),
    _ => _t(
      'Kaydedilemedi. Bilgileri kontrol edin.',
      'Could not save. Check the details.',
    ),
  };

  // Şifre değiştirme ve müsaitlik
  String get passwordTitle => _t('Şifre değiştir', 'Change password');
  String get passwordCurrent => _t('Şimdiki şifren', 'Current password');
  String get passwordNew => _t('Yeni şifren', 'New password');
  String get passwordAgain => _t('Yeni şifren (tekrar)', 'New password again');
  String get passwordRules => _t(
    'En az 10 karakter. İçinde büyük harf, küçük harf, rakam ve bir işaret (ör. ! ya da .) olsun.',
    'At least 10 characters, with an uppercase letter, a lowercase letter, a digit and a symbol.',
  );
  String get passwordWeak => _t(
    'Yeni şifren yukarıdaki kurala uymuyor.',
    'The new password does not meet the rule above.',
  );
  String get passwordMismatch =>
      _t('İki yeni şifre aynı değil.', 'The new passwords do not match.');
  String get passwordSave => _t('Şifreyi değiştir', 'Change password');
  String get passwordChanged => _t('Şifren değişti.', 'Password changed.');
  String passwordError(String code, String? serverMessage) => switch (code) {
    'CURRENT_PASSWORD_INVALID' => _t(
      'Şimdiki şifren yanlış.',
      'Your current password is wrong.',
    ),
    'PASSWORD_REUSE_NOT_ALLOWED' => _t(
      'Yeni şifren eskisinden farklı olmalı.',
      'The new password must differ from the old one.',
    ),
    'PASSWORD_NOT_SET' => _t(
      'Hesabında şifre yok. SMS koduyla giriş yapabilirsin.',
      'Your account has no password. Sign in with an SMS code.',
    ),
    _ => serverMessage ??
        _t('Şifre değiştirilemedi. Tekrar dene.', 'Could not change it. Try again.'),
  };
  String get availabilityTitle => _t('Müsaitlik', 'Availability');
  String get availabilityHint => _t(
    'Hangi gün, hangi saatlerde çalışabileceğini işaretle.',
    'Mark the days and hours you can work.',
  );
  String weekday(int dayIndex) => const [
    ['Pazar', 'Sunday'],
    ['Pazartesi', 'Monday'],
    ['Salı', 'Tuesday'],
    ['Çarşamba', 'Wednesday'],
    ['Perşembe', 'Thursday'],
    ['Cuma', 'Friday'],
    ['Cumartesi', 'Saturday'],
  ][dayIndex % 7][isEn ? 1 : 0];
  String get availabilityOff => _t('Çalışmıyorum', 'Not working');
  String get availabilitySave => _t('Kaydet', 'Save');
  String get availabilitySaved => _t('Müsaitliğin kaydedildi.', 'Availability saved.');
  String get availabilityBadRange => _t(
    'Bitiş saati başlangıçtan sonra olmalı.',
    'The end time must be after the start time.',
  );
  String get availabilityFailed => _t(
    'Kaydedilemedi. Tekrar dene.',
    'Could not save. Try again.',
  );

  // Durumum, bilgi güncelleme, sözleşmeler, vardiya geçmişi, fotoğraflar
  String get summaryTitle => _t('Durumum', 'My status');
  String tier(String code) => switch (code) {
    'GOLD' => _t('Altın', 'Gold'),
    'SILVER' => _t('Gümüş', 'Silver'),
    'BRONZE' => _t('Bronz', 'Bronze'),
    _ => _t('Yeni', 'New'),
  };
  String get summaryDelivered => _t('Toplam teslim', 'Total delivered');
  String get summarySuccess => _t('Başarı oranı', 'Success rate');
  String get summaryLast30 => _t('Son 30 gün teslim', 'Last 30 days delivered');
  String get summaryLast30Failed =>
      _t('Son 30 gün olmayan', 'Last 30 days failed');
  String get summaryBadges => _t('Rozetler', 'Badges');
  String badge(String code) => switch (code) {
    'ON_TIME' => _t('Zamanında teslim', 'On time'),
    'DOCUMENT_ACCURACY' => _t('Eksiksiz evrak', 'Accurate documents'),
    'TRAINING_LEADER' => _t('Eğitim', 'Training'),
    _ => code,
  };
  String get editInfoTitle => _t('Bilgilerimi güncelle', 'Update my details');
  String get editVehicle => _t('Aracım', 'My vehicle');
  String vehicle(String code) => switch (code) {
    'MOTORCYCLE' => _t('Motosiklet', 'Motorcycle'),
    'CAR' => _t('Otomobil', 'Car'),
    'BICYCLE' => _t('Bisiklet', 'Bicycle'),
    'PEDESTRIAN' => _t('Yaya', 'On foot'),
    'LIGHT_COMMERCIAL' => _t('Hafif ticari', 'Light commercial'),
    _ => _t('Diğer', 'Other'),
  };
  /// Sunucudan gelen araç kodu (MOTORCYCLE…) ise Türkçesi; değilse olduğu gibi.
  String vehicleLabel(String raw) =>
      RegExp(r'^[A-Z_]+$').hasMatch(raw) ? vehicle(raw) : raw;
  String get editWork => _t('Çalışma şeklim', 'How I work');
  String workModel(String code) => switch (code) {
    'FULL_TIME' => _t('Tam zamanlı', 'Full time'),
    'PART_TIME' => _t('Yarı zamanlı', 'Part time'),
    'PERIODIC' => _t('Dönemsel', 'Periodic'),
    'WEEKEND' => _t('Hafta sonu', 'Weekends'),
    'SHIFT' => _t('Vardiyalı', 'Shifts'),
    _ => _t('Belirtilmedi', 'Not set'),
  };
  String get editCompany => _t('Şirket durumum', 'My company status');
  String companyStatus(String code) => switch (code) {
    'SOLE_PROPRIETORSHIP' => _t('Şahıs şirketim var', 'Sole proprietorship'),
    'NO_COMPANY' => _t('Şirketim yok', 'No company'),
    'ESTABLISHMENT_IN_PROGRESS' => _t('Şirket kuruyorum', 'Setting one up'),
    'AFFILIATED_WITH_ANOTHER_COMPANY' =>
      _t('Başka bir şirkete bağlıyım', 'With another company'),
    _ => _t('Belirtilmedi', 'Not set'),
  };
  String get editCompanyName => _t('Şirketin adı', 'Company name');
  String get editAddress => _t('Adresim', 'My address');
  String get editCity => _t('İl seç', 'Pick a city');
  String get editDistrict => _t('İlçe seç', 'Pick a district');
  String get editAddressLine =>
      _t('Mahalle, sokak, kapı no', 'Neighbourhood, street, door number');
  String get editSave => _t('Kaydet', 'Save');
  String get editSaved => _t('Bilgin güncellendi.', 'Your details were updated.');
  String editError(String code, String? serverMessage) => switch (code) {
    'NO_CHANGE' => _t('Bilgin zaten böyle.', 'Nothing changed.'),
    _ => serverMessage ?? availabilityFailed,
  };
  String get editAddressNeeded => _t(
    'İl, ilçe seç ve adresi yaz.',
    'Pick a city and district and write the address.',
  );
  String get editCompanyNeeded =>
      _t('Şirketin adını yaz.', 'Write the company name.');
  String get editPast => _t('Önceki taleplerim', 'My earlier requests');
  String changeType(String code) => switch (code) {
    'ADDRESS' => editAddress,
    'VEHICLE' => editVehicle,
    _ => editWork,
  };
  String requestStatus(String code) => switch (code) {
    'PENDING' => _t('Bekliyor', 'Pending'),
    'APPROVED' => _t('Uygulandı', 'Applied'),
    'REJECTED' => _t('Reddedildi', 'Rejected'),
    _ => _t('İptal edildi', 'Cancelled'),
  };
  String get cancelRequest => _t('Talebi iptal et', 'Cancel request');
  String get contractsTitle => _t('Sözleşmelerim', 'My agreements');
  String applicationNo(String number) =>
      _t('Başvuru no: $number', 'Application no: $number');
  String get custodyOnMe => _t('Üzerimdekiler', 'With me now');
  String get custodyOverdue =>
      _t('24 saati geçti, teslim et ya da iş ortağına bırak', 'Over 24 hours, deliver or return it');
  String get custodyMoves => _t('Hareketler', 'Moves');
  String get contractsEmpty =>
      _t('Kayıtlı sözleşmen yok.', 'No agreements on file.');
  String consentDecision(String code) => switch (code) {
    'ACCEPTED' => _t('Kabul ettin', 'Accepted'),
    'ACKNOWLEDGED' => _t('Okudun', 'Acknowledged'),
    'DECLINED' => _t('Kabul etmedin', 'Declined'),
    _ => _t('Seçilmedi', 'Not selected'),
  };
  String get shiftHistoryTitle => _t('Vardiya geçmişi', 'Shift history');
  String get shiftHistoryEmpty =>
      _t('Son 7 günde vardiyan yok.', 'No shifts in the last 7 days.');
  String get shiftWorked => _t('Çalışılan süre', 'Time worked');
  String get shiftBreaks => _t('Mola', 'Breaks');
  String get shiftCount => _t('Vardiya', 'Shifts');
  String duration(int minutes) => minutes < 60
      ? _t('$minutes dk', '$minutes min')
      : _t(
          '${minutes ~/ 60} sa ${minutes % 60} dk',
          '${minutes ~/ 60} h ${minutes % 60} min',
        );
  String get shiftAutoClosed =>
      _t('Kendiliğinden kapandı', 'Closed automatically');
  String get shiftStillOpen => _t('Açık', 'Open');
  String get photosTitle => _t('Fotoğraflar', 'Photos');
  String get photosEmpty =>
      _t('Bu göreve yüklenmiş fotoğraf yok.', 'No photos for this task.');
  String get photoDelete => _t('Sil', 'Delete');
  String get photoDeleteFailed => _t(
    'Bu fotoğraf artık silinemez.',
    'This photo can no longer be deleted.',
  );
  String evidenceType(String code) => switch (code) {
    'SIGNATURE' => _t('İmza', 'Signature'),
    'DOCUMENT' => _t('Belge', 'Document'),
    'NOTE' => _t('Not', 'Note'),
    _ => _t('Fotoğraf', 'Photo'),
  };

  // Kurye ol, hesap açma, aday evrakları
  String get joinTitle => _t('Yeni misin?', 'New here?');
  String get joinClose => _t('Tamam', 'Done');
  String get joinApply => _t('Kurye olmak istiyorum', 'I want to be a courier');
  String get joinApplySub =>
      _t('Başvuru formunu doldur.', 'Fill in the application form.');
  String get joinActivate => _t('Hesabımı aç', 'Activate my account');
  String get joinActivateSub => _t(
    'E-postana gelen bağlantıyla şifreni belirle.',
    'Set your password with the link in your email.',
  );
  String get joinDocs => _t('Evraklarımı yükle', 'Upload my documents');
  String get joinDocsSub => _t(
    'E-postana gelen bağlantıyla evraklarını gönder.',
    'Send your documents with the link in your email.',
  );
  String get linkHint => _t(
    'E-postadaki bağlantıyı buraya yapıştır',
    'Paste the link from your email here',
  );
  String get linkContinue => _t('Devam', 'Continue');
  String get linkBad => _t(
    'Bağlantı tanınmadı. E-postadaki bağlantının tamamını yapıştır.',
    'Link not recognised. Paste the whole link from the email.',
  );
  String joinLinkError(String code, String? serverMessage) => switch (code) {
    'ACTIVATION_NOT_FOUND' ||
    'ACCESS_NOT_FOUND' ||
    'ACCESS_LINK_INVALID' ||
    'ACCESS_TOKEN_INVALID' => linkBad,
    'ACTIVATION_EXPIRED' || 'ACCESS_EXPIRED' => _t(
      'Bağlantının süresi dolmuş. İş ortağından yenisini iste.',
      'The link expired. Ask your partner for a new one.',
    ),
    'ACTIVATION_ALREADY_USED' || 'ACCOUNT_ALREADY_ACTIVE' => _t(
      'Hesabın zaten açılmış. Giriş yapabilirsin.',
      'Your account is already active. You can sign in.',
    ),
    'ACTIVATION_REVOKED' || 'ACCESS_REVOKED' => _t(
      'Bu bağlantı artık geçerli değil. Son gelen e-postadaki bağlantıyı kullan.',
      'This link is no longer valid. Use the link in the latest email.',
    ),
    'ACCESS_LOCKED' => _t(
      'Çok fazla deneme yapıldı. İş ortağınla görüş.',
      'Too many attempts. Contact your partner.',
    ),
    _ => serverMessage ?? availabilityFailed,
  };
  String get activatePassword => _t('Şifreni belirle', 'Set your password');
  String get activateRules => _t(
    'En az 8 karakter. İçinde büyük harf, küçük harf ve rakam olsun.',
    'At least 8 characters, with an uppercase letter, a lowercase letter and a digit.',
  );
  String get activateDone => _t(
    'Hesabın açıldı. Şimdi giriş yapabilirsin.',
    'Your account is active. You can sign in now.',
  );
  String get applyTitle => _t('Kurye başvurusu', 'Courier application');
  String get applyName => _t('Adın soyadın', 'Full name');
  String get applyPhone => _t('Cep telefonun', 'Mobile phone');
  String get applyEmail => _t('E-posta adresin', 'Email address');
  String get applyWhere => _t('Nerede çalışacaksın?', 'Where will you work?');
  String get applyWhen => _t('Ne zaman başlayabilirsin?', 'When can you start?');
  String startWhen(String code) => switch (code) {
    'IMMEDIATELY' => _t('Hemen', 'Right away'),
    'WITHIN_ONE_WEEK' => _t('Bir hafta içinde', 'Within a week'),
    'WITHIN_TWO_WEEKS' => _t('İki hafta içinde', 'Within two weeks'),
    'PERIODIC_ONLY' => _t('Yalnız dönemsel', 'Only periodically'),
    _ => _t('Şimdilik bilgi alıyorum', 'Just looking for now'),
  };
  String get applyConsents => _t('Okuman gereken metinler', 'Texts to read');
  String get applyConsentOpen => _t('Oku', 'Read');
  String get applyConsentRequired => _t('Zorunlu', 'Required');
  String get consentScrollFirst =>
      _t('Önce metni sonuna kadar oku.', 'Read the text to the end first.');
  String get consentAccept => _t('Kabul ediyorum', 'I accept');
  String get consentAck => _t('Okudum', 'I have read it');
  String get consentDecline => _t('Kabul etmiyorum', 'I do not accept');
  String get applySend => _t('Başvuruyu gönder', 'Send application');
  String get applyMissing => _t(
    'Boş alanları doldur ve seçimleri yap.',
    'Fill in the empty fields and make the choices.',
  );
  String get applyConsentsMissing => _t(
    'Zorunlu metinleri okuyup onayla.',
    'Read and confirm the required texts.',
  );
  String get applyPhoneUsed => _t(
    'Bu telefonla daha önce başvuru yapılmış.',
    'An application already exists for this phone.',
  );
  String applySent(String number) => _t(
    'Başvurun alındı. Başvuru numaran: $number',
    'Application received. Your number: $number',
  );
  String get docsTitle => _t('Evraklarım', 'My documents');
  String docSide(String side) => switch (side) {
    'FRONT' => _t('Ön yüz', 'Front'),
    'BACK' => _t('Arka yüz', 'Back'),
    _ => _t('Belge', 'Document'),
  };
  String docStatus(String code) => switch (code) {
    'APPROVED' => _t('Onaylandı', 'Approved'),
    'REJECTED' || 'REVISION_REQUESTED' => _t('Yeniden yükle', 'Upload again'),
    'UPLOADED_DRAFT' => _t('Yüklendi, gönderilmedi', 'Uploaded, not sent'),
    'SUBMITTED' || 'UNDER_REVIEW' => _t('İnceleniyor', 'Under review'),
    _ => _t('Bekleniyor', 'Waiting'),
  };
  String get docTake => _t('Fotoğrafını çek', 'Take a photo');
  String get docRetake => _t('Yeniden çek', 'Take again');
  String get docExpiry => _t('Belgenin son geçerlilik tarihi', 'Document expiry date');
  String get docsSend => _t('Evrakları gönder', 'Send documents');
  String get docsSent => _t('Evrakların gönderildi.', 'Your documents were sent.');
  String docsError(String code, String? serverMessage) => switch (code) {
    'REQUIRED_DOCUMENTS_MISSING' => _t(
      'Zorunlu evraklardan eksik var.',
      'Some required documents are missing.',
    ),
    'DOCUMENTS_ALREADY_SUBMITTED' => _t(
      'Evrakların zaten gönderilmiş.',
      'Your documents were already sent.',
    ),
    'NO_DOCUMENTS_TO_SUBMIT' => _t(
      'Gönderilecek yeni evrak yok.',
      'There are no new documents to send.',
    ),
    'FILE_TOO_LARGE' => _t('Dosya çok büyük.', 'The file is too large.'),
    'UNSUPPORTED_FILE_TYPE' => _t(
      'Bu belge fotoğraf olarak kabul edilmiyor.',
      'This document cannot be a photo.',
    ),
    'DOCUMENT_NOT_UPLOADABLE' => _t(
      'Bu belge artık değiştirilemez.',
      'This document can no longer be changed.',
    ),
    _ => joinLinkError(code, serverMessage),
  };

  // Şube: hazırlık listesi, duyuru yönetimi, vardiya düzeltme, kart, acente
  String get prepTitle => _t('Hazırlık listesi', 'Preparation list');
  String get prepWaiting => _t('Kurye bekleyen', 'Waiting for courier');
  String get prepPrepared => _t('Bugün hazırlanan', 'Prepared today');
  String get prepDispatched => _t('Bugün çıkan', 'Sent out today');
  String get prepEmpty =>
      _t('Hazırlanacak gönderi yok.', 'Nothing to prepare.');
  String prepPrint(int n) => _t('$n etiket yazdır', 'Print $n labels');
  String get prepPrinterMissing => _t(
    'Önce Etiket ekranından yazıcı adresini gir.',
    'Enter the printer address on the Labels screen first.',
  );
  String prepPrinterDown(String host) => _t(
    'Yazıcıya ulaşılamadı ($host). Aynı ağda olduğunu kontrol et.',
    'Could not reach the printer ($host). Check you are on the same network.',
  );
  String prepPrinted(int n) => _t('$n etiket yazıcıya gönderildi.', '$n labels sent.');
  String get annManageTitle => _t('Duyuru yönetimi', 'Announcements');
  String get annIncoming => _t('Onayını bekleyenler', 'Waiting for your OK');
  String get annMine => _t('Yayımladıkların', 'Published by you');
  String get annEmpty => _t('Duyuru yok.', 'No announcements.');
  String annStatus(String code) => switch (code) {
    'DRAFT' => _t('Taslak', 'Draft'),
    'ARCHIVED' => _t('Arşivde', 'Archived'),
    _ => _t('Yayında', 'Published'),
  };
  String annStats(int recipients, int read, int ack) => _t(
    '$recipients kişi · $read okudu · $ack onayladı',
    '$recipients people · $read read · $ack confirmed',
  );
  String get annArchive => _t('Arşivle', 'Archive');
  String get annPublish => _t('Yayımla', 'Publish');
  String get shiftFixTitle => _t('Vardiya düzelt', 'Correct shift');
  String get shiftFixEmpty =>
      _t('Bugün açılmış vardiya yok.', 'No shifts were opened today.');
  String get shiftFixStart => _t('Başlangıç', 'Start');
  String get shiftFixEnd => _t('Bitiş', 'End');
  String get shiftFixReason => _t('Neden düzeltiyorsun?', 'Why are you correcting it?');
  String get shiftFixNeedReason => _t('Nedenini yaz.', 'Write the reason.');
  String get shiftFixSaved => _t('Vardiya düzeltildi.', 'Shift corrected.');
  String shiftFixError(String code, String? serverMessage) => switch (code) {
    'NOTHING_TO_CORRECT' => _t('Saatlerde değişiklik yok.', 'Nothing changed.'),
    'SHIFT_END_BEFORE_START' => availabilityBadRange,
    'ENDED_AT_IN_FUTURE' => _t(
      'Bitiş saati şu andan sonra olamaz.',
      'The end time cannot be in the future.',
    ),
    _ => serverMessage ?? availabilityFailed,
  };
  String get cardsTitle => _t('Kartlar', 'Cards');
  String get cardBranch => _t('İş ortağı kartı', 'Partner card');
  String get cardShow => _t('Kartı göster', 'Show card');
  String get cardVerify => _t('Kart okut ve doğrula', 'Scan and verify a card');
  String get cardValid => _t('Kart geçerli', 'Card is valid');
  String cardInvalid(String? reason) => switch (reason) {
    'EXPIRED' => _t('Kartın süresi dolmuş', 'The card has expired'),
    'OWNER_INACTIVE' => _t('Kart sahibi aktif değil', 'Card holder is not active'),
    'OWNER_NOT_ASSIGNED' => _t(
      'Bu kurye artık iş ortağına bağlı değil',
      'This courier is no longer with your partner',
    ),
    _ => _t('Kart geçersiz', 'Card is not valid'),
  };
  String get cardNotFound =>
      _t('Bu kart senin iş ortağına ait değil.', 'This card is not from your partner.');
  String cardValidUntil(String date) => _t('$date tarihine kadar geçerli', 'Valid until $date');
  String get cardFailed => _t('Kart üretilemedi.', 'Could not create the card.');
  String get agencyInfoTitle => _t('İş ortağı bilgileri', 'Partner details');
  String get agencyCouriers => _t('Kuryeler', 'Couriers');
  String get agencyRegions => _t('Hizmet bölgeleri', 'Service areas');
  String get agencyWarehouses => _t('Depolar', 'Warehouses');
  String get agencyNoWarehouse =>
      _t('Tanımlı depo yok.', 'No warehouses defined.');
  String shipmentsCount(int n) => _t('$n gönderi', '$n shipments');

  String get mapsUnavailable =>
      _t('Harita uygulaması açılamadı.', 'Could not open a maps app.');
  String get inventoryOnMe => _t('Üzerimde', 'With me');
  String get inventoryEmptyTitle => _t('Üzerinde ürün yok', 'Nothing with you');
  String get inventoryEmptyBody => _t(
    'İş ortağından teslim aldıkların burada görünür.',
    'Items you take from the partner appear here.',
  );

  // İlk giriş tanıtımı
  String get introSkip => _t('Geç', 'Skip');
  String get introNext => _t('İleri', 'Next');
  String get introStart => _t('Başla', 'Start');
  String get introCourier1Title => _t('Sıradaki durağın', 'Your next stop');
  String get introCourier1Body => _t(
    'Ana sayfadaki kart seni sıradaki durağa götürür. "Yol tarifi" ile haritayı aç; durağa varınca düğme yeşile döner.',
    'The card on the home page takes you to the next stop. Open the map with "Directions"; the button turns green when you arrive.',
  );
  String get introCourier2Title => _t('Teslim et', 'Deliver');
  String get introCourier2Body => _t(
    'Yeşil düğmeyle teslimi başlat; fotoğrafı ve kodu o sırada alırsın. Teslim edemediysen kırmızı düğmeye bas ve nedenini seç.',
    'Start the delivery with the green button; you take the photo and code then. If you could not deliver, press the red button and pick a reason.',
  );
  String get introCourier3Title => _t('Barkod okut', 'Scan');
  String get introCourier3Body => _t(
    'Alttaki ortadaki düğme barkod okutur: iş ortağından paket alırken ve geri bırakırken onu kullan.',
    'The middle button at the bottom scans barcodes: use it when you take parcels from the partner and when you return them.',
  );
  String get introCourier4Title =>
      _t('İnternet yoksa da çalış', 'Works without signal');
  String get introCourier4Body => _t(
    'İnternet kesilirse yaptıkların telefonda saklanır, bağlantı gelince kendiliğinden gönderilir.',
    'If you lose signal, your work is kept on the phone and sent automatically when you are back online.',
  );
  String get introBranch1Title => _t('Günün özeti', 'Today at a glance');
  String get introBranch1Body => _t(
    'Ana sayfada bekleyen gönderileri, yoldaki kuryeleri ve bugün yapılacakları görürsün.',
    'The home page shows waiting shipments, couriers on the road and what needs doing today.',
  );
  String get introBranch2Title => _t('Gönderiler', 'Shipments');
  String get introBranch2Body => _t(
    'Gelen paketleri okut, kuryeye ver, geri dönenleri teslim al. Her adım barkod okutarak ilerler.',
    'Scan incoming parcels, hand them to a courier, take back returns. Every step moves by scanning.',
  );
  String get introBranch3Title => _t('Kuryeler', 'Couriers');
  String get introBranch3Body => _t(
    'Kuryelerinin üzerindeki işleri, vardiyalarını ve izinlerini buradan takip edersin.',
    'Follow what your couriers carry, their shifts and their leave from here.',
  );
  String get introBranch4Title => _t('İşlemler', 'Operations');
  String get introBranch4Body => _t(
    'Etiket basma, sayım, duyuru, mesaj ve gün sonu gibi diğer her şey "İşlemler" sekmesinde.',
    'Label printing, counts, announcements, messages and end of day are all under "Operations".',
  );
  String get minutesShort => _t('dk', 'min');
  String get courierMapNone => _t(
    'Şu an konum paylaşan kurye yok. Kurye bir işe başlayınca haritada görünür.',
    'No courier is sharing location right now. They appear on the map once they start a job.',
  );
  String courierMapCount(int n, int total) =>
      _t('$total kuryeden $n tanesi haritada', '$n of $total couriers on the map');
  String get subeNeedsYou => _t('İlgilenmen gerekenler', 'Needs your attention');
  String get subeTodayTitle => _t('Bugün', 'Today');
  String get youArrived => _t('Durağa vardın', 'You have arrived');

  // Bluetooth yazıcı
  String get btPrinterPick => _t('Bluetooth yazıcı seç', 'Pick a Bluetooth printer');
  String btPrinterSelected(String name) =>
      _t('Bluetooth yazıcı: $name', 'Bluetooth printer: $name');
  String get btPrinterRemove => _t('Kaldır', 'Remove');
  String get btPrinterNone => _t(
    'Eşleşmiş yazıcı bulunamadı. Önce telefonun Bluetooth ayarlarından yazıcıyı eşleştir, Bluetooth iznini ver.',
    'No paired printer found. Pair the printer in the phone\'s Bluetooth settings and allow Bluetooth.',
  );
  String get btPrinterTitle => _t('Eşleşmiş cihazlar', 'Paired devices');

  // Hızlı destek ve şube fatura talepleri
  String get supportCallMe => _t('Beni arayın', 'Call me');
  String get supportChat => _t('Canlı destek', 'Live support');
  String get supportQuickHint => _t(
    'Yazmana gerek yok; destek ekibi sana döner.',
    'No need to type; the support team will get back to you.',
  );
  String get supportQuickSent => _t(
    'İsteğin alındı. Destek ekibi sana dönecek.',
    'Request received. The support team will get back to you.',
  );
  String get supportQuickFailed => _t(
    'İstek gönderilemedi. İnternetini kontrol edip tekrar dene.',
    'Could not send the request. Check your connection and try again.',
  );
  String get invoicesTitle => _t('Fatura ve hakediş', 'Invoices');
  String get invoicesNotReady => _t(
    'Fatura listesi henüz hazır değil. Sorunu ya da isteğini aşağıdan iletebilirsin.',
    'The invoice list is not ready yet. You can send your issue or request below.',
  );
  String get invoiceNewRequest => _t('Yeni talep', 'New request');
  String invoiceCategory(String code) => switch (code) {
    'DISPUTE' => _t('İtiraz', 'Dispute'),
    'REQUEST' => _t('Talep', 'Request'),
    'CALL_REQUEST' => supportCallMe,
    'LIVE_CHAT' => supportChat,
    _ => code,
  };
  String invoiceReason(String code) => switch (code) {
    'AMOUNT_MISMATCH' => _t('Tutar tutmuyor', 'Amount mismatch'),
    'MISSING_DELIVERY' => _t('Eksik teslimat sayılmış', 'Missing delivery'),
    'WRONG_PENALTY' => _t('Yanlış ceza', 'Wrong penalty'),
    'WRONG_DEDUCTION' => _t('Yanlış kesinti', 'Wrong deduction'),
    'MISSING_BONUS' => _t('Eksik prim', 'Missing bonus'),
    'PAYMENT_DATE' => _t('Ödeme tarihi', 'Payment date'),
    _ => _t('Başka', 'Other'),
  };
  String get invoiceReasonTitle => _t('İtiraz nedeni', 'Dispute reason');
  String get invoiceNoteHint => _t('Kısaca anlat.', 'Describe it briefly.');
  String get invoiceNeedReason => _t('Bir neden seç.', 'Pick a reason.');
  String get invoiceNeedNote =>
      _t('En az birkaç kelime yaz.', 'Write at least a few words.');
  String get invoiceSend => _t('Talebi gönder', 'Send request');
  String get invoiceSent => _t('Talebin iletildi.', 'Your request was sent.');
  String get invoicePast => _t('Önceki talepler', 'Earlier requests');
  String caseStatus(String code) => switch (code) {
    'OPEN' || 'NEW' => _t('Açık', 'Open'),
    'IN_PROGRESS' || 'PENDING' => _t('İşlemde', 'In progress'),
    'RESOLVED' || 'CLOSED' => _t('Kapandı', 'Closed'),
    _ => code,
  };

  // Hatalarım ve fotoğraf puanı
  String get mistakesTitle => _t('Hatalarım', 'My mistakes');
  String get photoScoreTitle => _t('Fotoğraf puanın', 'Your photo score');
  String photoScoreUnrated(int photos, int min) => _t(
    '$min fotoğraftan sonra hesaplanır. Şu an $photos / $min.',
    'Calculated after $min photos. Now $photos / $min.',
  );
  String photoScoreSummary(int photos, int rejected, int days) => _t(
    'Son $days günde $photos fotoğraftan $rejected tanesi kabul edilmedi.',
    '$rejected of $photos photos were rejected in the last $days days.',
  );
  String photoBand(String band) => switch (band) {
    'GOOD' => _t('İyi', 'Good'),
    'WATCH' => _t('Dikkat', 'Watch'),
    'RISK' => _t('Riskli', 'At risk'),
    _ => _t('Henüz yok', 'Not yet'),
  };
  String get mistakesEmpty =>
      _t('Kabul edilmeyen fotoğrafın yok.', 'No rejected photos.');
  String mistakesNew(int n) => _t('$n yeni', '$n new');
  String get mistakeAck => _t('Okudum', 'Got it');
  String get mistakeAcked => _t('Okundu', 'Read');
  String get mistakeHowTo => _t('Doğrusu', 'How to do it');
  String mistakeReason(String? code) => switch (code) {
    'WRONG_SUBJECT' => _t('Yanlış şey çekilmiş', 'Wrong subject'),
    'WRONG_PLACE' => _t('Yanlış yerde çekilmiş', 'Wrong place'),
    'SIGN_NOT_VISIBLE' => _t('Tabela görünmüyor', 'Sign not visible'),
    'STICKER_NOT_VISIBLE' => _t('Sticker görünmüyor', 'Sticker not visible'),
    'NOT_READABLE' => _t('Yazı okunmuyor', 'Not readable'),
    'BLURRY' => _t('Fotoğraf bulanık', 'Blurry photo'),
    'TOO_DARK' => _t('Fotoğraf karanlık', 'Photo too dark'),
    'PAGE_MISSING' => _t('Sayfa eksik', 'Page missing'),
    'SIGNATURE_MISSING' => _t('İmza eksik', 'Signature missing'),
    _ => _t('Fotoğraf kabul edilmedi', 'Photo rejected'),
  };

  // ── Önerilen uçların ekranları (docs/15) ──────────────────────────────
  String get dateToday => _t('Bugün', 'Today');
  String get dateTomorrow => _t('Yarın', 'Tomorrow');
  String get dateYesterday => _t('Dün', 'Yesterday');
  String get datePickOther => _t('Başka gün seç', 'Pick another day');
  String get pastDayReadOnly =>
      _t('Geçmiş gün yalnız görüntülenir.', 'Past days are view only.');

  String get customRangePick => _t('Aralık seç', 'Pick range');

  String get eodClosedTitle => _t('Gün kapatıldı', 'Day closed');
  String eodClosedBy(String who, String time) =>
      _t('$who · $time', '$who · $time');
  String get eodCloseConfirmTitle => _t('Gün kapatılsın mı?', 'Close the day?');
  String get eodCloseConfirmBody => _t(
    'Kapattıktan sonra bugünün kayıtları merkeze gider. Bu işlem geri alınmaz.',
    'Once closed, today\'s records go to HQ. This cannot be undone.',
  );
  String get eodNoteHint => _t('Not (isteğe bağlı)', 'Note (optional)');
  String get eodClosedSnack => _t('Gün kapatıldı.', 'Day closed.');
  String get eodBlockersTitle =>
      _t('Kapatmadan önce tamamlanmalı', 'Finish these before closing');
  String eodBlocker(String code, int n) => switch (code) {
    'RESULT_MISSING' => _t(
      '$n gönderinin sonucu girilmedi',
      '$n parcels have no result',
    ),
    'RETURN_NOT_SCANNED' => _t(
      '$n kurye iadesi okutulmadı',
      '$n courier returns not scanned',
    ),
    'HANDOVER_PENDING' => _t(
      '$n zimmet kabul bekliyor',
      '$n handovers awaiting acceptance',
    ),
    'COUNT_OPEN' => _t('Açık sayım var', 'A stock count is open'),
    _ => _t('$n açık iş', '$n open items'),
  };

  String get stockSummaryTitle => _t('Stok sayaçları', 'Stock counters');
  String get stockInWarehouse => _t('Depoda', 'In warehouse');
  String get stockAtCourier => _t('Kuryede', 'With couriers');
  String get stockInTransit => _t('Yolda', 'In transit');
  String get stockReturnPending => _t('İade bekleyen', 'Return pending');

  String get planNew => _t('Yeni talep', 'New request');
  String get planEmpty =>
      _t('Henüz dağıtım planlama talebi yok.', 'No distribution requests yet.');
  String get planDate => _t('Tarih', 'Date');
  String get planDistrict => _t('İlçe', 'District');
  String get planVolume => _t('Beklenen gönderi adedi', 'Expected parcels');
  String get planNote => _t('Not (isteğe bağlı)', 'Note (optional)');
  String get planSend => _t('Talebi gönder', 'Send request');
  String get planSent => _t('Talep gönderildi.', 'Request sent.');
  String planVolumeShort(int n) => _t('$n gönderi', '$n parcels');
  String planStatus(String code) => switch (code) {
    'APPROVED' => _t('Onaylandı', 'Approved'),
    'REJECTED' => _t('Reddedildi', 'Rejected'),
    'SCHEDULED' => _t('Planlandı', 'Scheduled'),
    _ => _t('İletildi', 'Requested'),
  };

  String get fieldPlate => _t('Plaka', 'Plate');
  String get inviteTitle => _t('Yeni kurye davet et', 'Invite a courier');
  String get inviteBody => _t(
    'Kuryeye SMS ile kayıt bağlantısı gider. Kayıt tamamlanınca listede görünür.',
    'The courier gets a sign-up link by SMS and appears here once registered.',
  );
  String get inviteName => _t('Ad soyad', 'Full name');
  String get invitePhone => _t('Telefon', 'Phone');
  String get inviteSend => _t('Davet gönder', 'Send invite');
  String get inviteSent => _t('Davet gönderildi.', 'Invite sent.');

  String get deviceNone => _t(
    'Kurye uygulamaya henüz giriş yapmadı.',
    'The courier has not signed in to the app yet.',
  );
  String get deviceModel => _t('Cihaz', 'Device');
  String get deviceOs => _t('İşletim sistemi', 'Operating system');
  String get deviceApp => _t('Uygulama sürümü', 'App version');
  String get deviceLastSeen => _t('Son görülme', 'Last seen');
  String get devicePermsTitle => _t('İzinler', 'Permissions');
  String devicePerm(String key) => switch (key) {
    'location' => _t('Konum', 'Location'),
    'backgroundLocation' => _t('Arka planda konum', 'Background location'),
    'camera' => _t('Kamera', 'Camera'),
    'notifications' => _t('Bildirim', 'Notifications'),
    _ => key,
  };
  String get permOn => _t('Açık', 'On');
  String get permOff => _t('Kapalı', 'Off');

  String get cardRenewed => _t(
    'Yeni kart üretildi, eskisi geçersiz.',
    'New card issued; the old one is void.',
  );
  String get cardRevokeTitle =>
      _t('Kart neden iptal ediliyor?', 'Why revoke the card?');
  String cardRevokeReason(String code) => switch (code) {
    'LOST' => _t('Kayıp', 'Lost'),
    'DAMAGED' => _t('Hasarlı', 'Damaged'),
    'LEFT' => _t('Kurye ayrıldı', 'Courier left'),
    _ => _t('Diğer', 'Other'),
  };
  String get cardRevoked => _t('Kart iptal edildi.', 'Card revoked.');

  String get productMatchTitle => _t('Ürün eşleştir', 'Match products');
  String get productMatchHint => _t(
    'Her gönderi için ürünün seri numarasını ya da barkodunu yazın veya okutun.',
    'Type or scan the product serial or barcode for each parcel.',
  );
  String get productBarcodeHint => _t('Ürün barkodu', 'Product barcode');
  String get productMatchSave => _t('Eşleştir', 'Match');
  String productMatched(int n) =>
      _t('$n gönderi eşleşti.', '$n parcels matched.');
  String productMatchPartial(int ok, int failed) => _t(
    '$ok gönderi eşleşti, $failed gönderi eşleşmedi.',
    '$ok matched, $failed failed.',
  );

  String docValidUntil(String date) =>
      _t('$date tarihine kadar geçerli', 'Valid until $date');
  String get docOpenFile => _t('Belgeyi aç', 'Open document');
  String get invoicePdf => _t('Faturayı aç (PDF)', 'Open invoice (PDF)');
  String get linkOpenFailed =>
      _t('Bağlantı açılamadı.', 'Could not open the link.');
}

class L10nScope extends InheritedWidget {
  const L10nScope({super.key, required this.l10n, required super.child});

  final L10n l10n;

  @override
  bool updateShouldNotify(L10nScope oldWidget) => oldWidget.l10n.code != l10n.code;
}

extension L10nX on BuildContext {
  L10n get l10n => L10n.of(this);
}
