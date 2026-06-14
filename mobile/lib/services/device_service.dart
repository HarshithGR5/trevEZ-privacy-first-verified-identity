import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stable device fingerprint (NOT IMEI) — derived from device characteristics,
/// hashed, and cached so it stays constant across logins on this device.
class DeviceService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static const _key = 'device_fingerprint';

  static Future<String> getDeviceId() async {
    final cached = await _storage.read(key: _key);
    if (cached != null) return cached;

    String seed;
    try {
      final info = DeviceInfoPlugin();
      final a = await info.androidInfo;
      seed = '${a.id}|${a.model}|${a.device}|${a.fingerprint}|${a.board}';
    } catch (_) {
      seed = 'fallback|${Random.secure().nextInt(1 << 32)}';
    }
    final id = 'dev_${sha256.convert(utf8.encode(seed)).toString().substring(0, 24)}';
    await _storage.write(key: _key, value: id);
    return id;
  }
}
