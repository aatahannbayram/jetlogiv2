import 'package:dijigoo_kurye/device_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('joinModel üretici + model', () {
    expect(joinModel('samsung', 'SM-A546E'), 'Samsung SM-A546E');
    expect(joinModel('Xiaomi', 'Xiaomi 13T'), 'Xiaomi 13T');
    expect(joinModel('Apple', 'iPhone 15 Pro'), 'Apple iPhone 15 Pro');
    expect(joinModel('', 'Pixel 8'), 'Pixel 8');
    expect(joinModel(null, null), isNull);
    expect(joinModel('x', 'y' * 200)!.length, 80);
  });

  test('testte donanım okunmaz, null alan gönderilmez', () async {
    final p = await readDeviceProfile();
    expect(p.osVersion, isNull);
    expect(p.deviceModel, isNull);
    expect(p.permissions, isNull);
  });
}
