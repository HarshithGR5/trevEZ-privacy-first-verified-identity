import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../services/device_service.dart';

/// Global session + wallet state (provider).
class AppState extends ChangeNotifier {
  final ApiClient api = ApiClient();

  Session? session;
  int balance = 0;
  List<EarnedBadge> badges = [];
  int level = 1;
  String deviceId = '';
  KycDocument? kycDoc;

  bool get identityVerified =>
      kycDoc != null && kycDoc!.isValid && kycDoc!.faceVerified;

  bool get isLoggedIn => session != null;
  String get address => session?.walletAddress ?? '';
  String get role => session?.role ?? 'traveler';

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final addr = prefs.getString('wallet');
    final role = prefs.getString('role');
    if (token != null && addr != null) {
      api.token = token;
      session = Session(token: token, role: role ?? 'traveler', walletAddress: addr);
      await registerDevice();
      await refreshWallet();
      await refreshKyc();
      notifyListeners();
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    if (session == null) {
      await prefs.remove('token');
      await prefs.remove('wallet');
      await prefs.remove('role');
    } else {
      await prefs.setString('token', session!.token);
      await prefs.setString('wallet', session!.walletAddress);
      await prefs.setString('role', session!.role);
    }
  }

  Future<void> setSession(Session s) async {
    session = s;
    await _persist();
    await registerDevice();
    await refreshWallet();
    await refreshKyc();
    notifyListeners();
  }

  /// Bind this device to the account (one-document-per-device support).
  Future<void> registerDevice() async {
    if (!isLoggedIn) return;
    try {
      deviceId = await DeviceService.getDeviceId();
      await api.registerDevice(deviceId);
    } catch (_) {}
  }

  Future<void> refreshKyc() async {
    if (!isLoggedIn) return;
    try {
      kycDoc = await api.myDocument();
      notifyListeners();
    } catch (_) {}
  }

  void setKyc(KycDocument doc) {
    kycDoc = doc;
    notifyListeners();
  }

  Future<void> logout() async {
    session = null;
    balance = 0;
    badges = [];
    api.token = null;
    await _persist();
    notifyListeners();
  }

  Future<void> refreshWallet() async {
    if (!isLoggedIn) return;
    try {
      final results = await Future.wait([
        api.balance(address),
        api.badges(address),
      ]);
      balance = results[0] as int;
      badges = results[1] as List<EarnedBadge>;
      level = 1 + badges.length; // simple level proxy
      notifyListeners();
    } catch (_) {
      // offline / backend down — keep last known values
    }
  }
}
