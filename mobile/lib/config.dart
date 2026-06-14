import 'package:shared_preferences/shared_preferences.dart';

/// Backend base URL. On a real phone this must be your LAPTOP's LAN IP
/// (e.g. http://192.168.1.7:8000) because the FastAPI backend runs on the
/// laptop. On the Android emulator use http://10.0.2.2:8000.
///
/// The value is editable at runtime (Settings on the role screen) and persisted.
class AppConfig {
  static const String _key = 'backend_base_url';

  // Sensible default for the Android emulator. Change in-app for a real device.
  static String baseUrl = 'http://10.0.2.2:8000';

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    baseUrl = prefs.getString(_key) ?? baseUrl;
  }

  static Future<void> setBaseUrl(String url) async {
    baseUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, baseUrl);
  }
}
