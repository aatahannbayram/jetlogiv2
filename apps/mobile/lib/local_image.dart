import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Kamerayla çekilen fotoğrafın önizlemesi. Mobilde dosya yolu, web'de
/// image_picker'ın verdiği `blob:` adresi.
///
/// Fotoğraf kutunun ekrandaki boyutunda çözülür: 1600 px'lik kare küçük
/// kartta tam boy açılırsa fotoğraf başına ~7 MB bellek harcar, eski
/// telefonlarda liste takılır.
Widget localImage(String path, {BoxFit? fit}) => LayoutBuilder(
  builder: (context, c) {
    final w = decodeWidthFor(context, c);
    return kIsWeb
        ? Image.network(path, fit: fit, cacheWidth: w)
        : Image.file(File(path), fit: fit, cacheWidth: w);
  },
);

/// Sunucudan inen fotoğraf baytları; [localImage] ile aynı boyut kuralı.
/// [bytes] her yeniden çizimde aynı nesne olmalı (önbellek anahtarı).
Widget memoryImage(Uint8List bytes, {BoxFit? fit}) => LayoutBuilder(
  builder: (context, c) => Image.memory(
    bytes,
    fit: fit,
    gaplessPlayback: true,
    cacheWidth: decodeWidthFor(context, c),
  ),
);

/// Kutunun uzun kenarı × ekran yoğunluğu. `cover` kırpmasında da yeterli
/// çözünürlük kalır. Sınırsız kutuda null (tam boy).
@visibleForTesting
int? decodeWidthFor(BuildContext context, BoxConstraints c) {
  if (!c.hasBoundedWidth) return null;
  final side = c.hasBoundedHeight
      ? math.max(c.maxWidth, c.maxHeight)
      : c.maxWidth;
  final px = (side * MediaQuery.devicePixelRatioOf(context)).round();
  if (px <= 0) return null;
  return px.clamp(64, 2048);
}

/// Web'de dosya sistemi yok; blob adresi sayfa açık kaldıkça geçerlidir.
bool localFileExists(String path) => kIsWeb || File(path).existsSync();

/// İndirilen baytları bir kez [Uint8List]'e çevirir; ekran bunu önbellekte
/// tutar, böylece her çizimde kopya ve yeniden çözme olmaz.
Future<Uint8List> asBytes(Future<List<int>> raw) async {
  final b = await raw;
  return b is Uint8List ? b : Uint8List.fromList(b);
}
