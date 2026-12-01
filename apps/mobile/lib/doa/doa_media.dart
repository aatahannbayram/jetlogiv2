import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

import '../scan.dart';

/// Kamera zaten 1600 px ile sınırlı. Galeri ve dosya da aynı sınıra iner.
Future<String?> pickDoaPhoto({required bool camera}) async {
  if (inWidgetTest) return 'test://capture';
  try {
    final file = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
      requestFullMetadata: false,
    );
    return file?.path;
  } catch (_) {
    return null;
  }
}

/// PDF yalnız DOA evrak slotlarında. Kurye teslim fotoğrafı bu yolu kullanmaz.
Future<String?> pickDoaPdf() async {
  if (inWidgetTest) return 'test://document.pdf';
  try {
    final result = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    return result?.path;
  } catch (_) {
    return null;
  }
}
