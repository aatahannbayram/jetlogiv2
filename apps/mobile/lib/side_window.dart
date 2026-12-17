// Web'de bir adresi ekranın sağ yarısında ayrı pencerede açar. Mobilde
// çağrılmaz; orada uygulama içi tarayıcı kullanılır (bkz. launchers.dart).
export 'side_window_stub.dart'
    if (dart.library.js_interop) 'side_window_web.dart';
