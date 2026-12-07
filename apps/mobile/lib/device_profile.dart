import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import 'data/vault.dart';
import 'scan.dart';

/// `PUT /courier-devices` için cihaz bilgisi: işletim sistemi sürümü,
/// model ve izinler. Şube panelinde kurye detayında görünür.
/// Okunamayan alan null kalır ve gönderilmez: sunucu eski değeri korur
/// (`permissions: null` göndermek kaydı siler, o yüzden asla gönderilmez).
class DeviceProfile {
  const DeviceProfile({
    this.osVersion,
    this.deviceModel,
    this.permissions,
    this.hardwareId,
  });

  final String? osVersion;
  final String? deviceModel;
  final Map<String, bool>? permissions;

  /// Kalıcı cihaz kimliği (IMEI yerine). Android: `ANDROID_ID`,
  /// iOS: Keychain'de cihaza bağlı UUID. Yeniden kurulumda değişmez.
  final String? hardwareId;

  static const empty = DeviceProfile();
}

String? _clip(String? v, int max) {
  final s = v?.trim();
  if (s == null || s.isEmpty) return null;
  return s.length > max ? s.substring(0, max) : s;
}

/// Üretici + model; model zaten üreticiyle başlıyorsa tekrarlanmaz.
@visibleForTesting
String? joinModel(String? manufacturer, String? model) {
  final m = model?.trim() ?? '';
  final b = manufacturer?.trim() ?? '';
  if (m.isEmpty) return _clip(b, 80);
  if (b.isEmpty || m.toLowerCase().startsWith(b.toLowerCase())) {
    return _clip(m, 80);
  }
  final brand = b[0].toUpperCase() + b.substring(1);
  return _clip('$brand $m', 80);
}

bool _granted(PermissionStatus s) => s.isGranted || s.isLimited;

Future<Map<String, bool>?> _readPermissions() async {
  try {
    final loc = await Geolocator.checkPermission();
    final camera = await Permission.camera.status;
    final notif = await Permission.notification.status;
    return {
      'location':
          loc == LocationPermission.always ||
          loc == LocationPermission.whileInUse,
      'backgroundLocation': loc == LocationPermission.always,
      'camera': _granted(camera),
      'notifications': _granted(notif),
    };
  } catch (_) {
    return null;
  }
}

const _deviceChannel = MethodChannel('dijigoo/device');

/// Android 10+ ve iOS'ta IMEI normal uygulamalara kapalı; bu onun yerine.
Future<String?> readHardwareId(Vault? vault) async {
  try {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final id = await _deviceChannel.invokeMethod<String>('androidId');
      return _clip(id, 120);
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await vault?.iosHardwareId();
    }
  } catch (_) {}
  return null;
}

Future<DeviceProfile> readDeviceProfile({Vault? vault}) async {
  // Testte ve web'de donanım/izin okunmaz; web'de izinleri tarayıcı yönetir.
  if (inWidgetTest || kIsWeb) return DeviceProfile.empty;
  String? os;
  String? model;
  try {
    final info = DeviceInfoPlugin();
    if (defaultTargetPlatform == TargetPlatform.android) {
      final a = await info.androidInfo;
      os = a.version.release;
      model = joinModel(a.manufacturer, a.model);
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      final i = await info.iosInfo;
      os = i.systemVersion;
      // utsname.machine ham kod verir (iPhone15,2); modelName okunur ad.
      model = joinModel('Apple', i.modelName);
    }
  } catch (_) {}
  return DeviceProfile(
    osVersion: _clip(os, 40),
    deviceModel: model,
    permissions: await _readPermissions(),
    hardwareId: await readHardwareId(vault),
  );
}
