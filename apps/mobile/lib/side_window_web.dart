import 'package:web/web.dart' as web;

/// Adresi ekranın sağ yarısında ayrı pencerede açar; aynı adlı pencere varsa
/// onu kullanır ve öne getirir. Dokunuşun içinde, `await`'ten önce
/// çağrılmalı, yoksa tarayıcı engeller. Telefon tarayıcıları boyutu yok sayıp
/// yeni sekme açar. Pencere engellenirse false.
bool openSideWindow(String url, {String name = 'dbys'}) {
  final screen = web.window.screen;
  final width = (screen.availWidth / 2).round();
  final left = screen.availWidth - width;
  final win = web.window.open(
    url,
    name,
    'popup=yes,width=$width,height=${screen.availHeight},left=$left,top=0',
  );
  if (win == null) return false;
  try {
    // Açılan sayfa Dijigoo sekmesine erişemesin.
    win.opener = null;
  } catch (_) {}
  try {
    win.focus();
  } catch (_) {}
  return true;
}
