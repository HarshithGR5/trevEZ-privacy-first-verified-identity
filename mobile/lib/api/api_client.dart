import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config.dart';
import 'models.dart';

/// Thin REST client over the ForeignAgent FastAPI backend.
class ApiException implements Exception {
  final int status;
  final String message;
  ApiException(this.status, this.message);
  @override
  String toString() => 'ApiException($status): $message';
}

class ApiClient {
  String? token;

  Uri _u(String path) => Uri.parse('${AppConfig.baseUrl}$path');

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  dynamic _decode(http.Response r) {
    final body = r.body.isEmpty ? '{}' : r.body;
    final json = jsonDecode(body);
    if (r.statusCode >= 400) {
      final detail = json is Map ? (json['detail'] ?? json.toString()) : body;
      throw ApiException(r.statusCode, detail.toString());
    }
    return json;
  }

  Future<bool> ping() async {
    try {
      final r = await http.get(_u('/health')).timeout(const Duration(seconds: 6));
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // ── Auth ──────────────────────────────────────────────────────────────
  Future<Session> register({
    required String email,
    required String password,
    required String role,
    String? displayName,
    String? city,
    String? walletAddress,
  }) async {
    final r = await http.post(
      _u('/auth/register'),
      headers: _headers,
      body: jsonEncode({
        'email': email,
        'password': password,
        'role': role,
        'display_name': displayName,
        'city': city,
        'wallet_address': walletAddress,
      }),
    );
    final s = Session.fromJson(_decode(r));
    token = s.token;
    return s;
  }

  Future<Session> login(String email, String password) async {
    final r = await http.post(
      _u('/auth/login'),
      headers: _headers,
      body: jsonEncode({'email': email, 'password': password}),
    );
    final s = Session.fromJson(_decode(r));
    token = s.token;
    return s;
  }

  // ── Verification ──────────────────────────────────────────────────────
  Future<VerifyRequest> createVerifyRequest({
    int? vendorId,
    required Map<String, bool> requiredClaims,
  }) async {
    final r = await http.post(
      _u('/verify/request'),
      headers: _headers,
      body: jsonEncode({'vendor_id': vendorId, 'required_claims': requiredClaims}),
    );
    return VerifyRequest.fromJson(_decode(r));
  }

  Future<VerifyResult> verifyCallback({
    required String sessionId,
    required String holderAddress,
    required Map<String, dynamic> proof,
    bool offline = false,
    Map<String, dynamic>? sharedFields,
  }) async {
    final r = await http.post(
      _u('/verify/callback'),
      headers: _headers,
      body: jsonEncode({
        'session_id': sessionId,
        'holder_address': holderAddress,
        'proof': proof,
        'offline': offline,
        'shared_fields': sharedFields,
      }),
    );
    return VerifyResult.fromJson(_decode(r));
  }

  // ── Device + KYC ──────────────────────────────────────────────────────
  Future<void> registerDevice(String deviceId) async {
    _decode(await http.post(_u('/device/register'),
        headers: _headers, body: jsonEncode({'device_id': deviceId})));
  }

  Future<KycDocument> submitDocument({
    required String deviceId,
    required String docType,
    String? name,
    String? dob,
    String? state,
    String? photo,
    required String documentStatus,
    String? faceStatus,
    required String docFingerprint,
  }) async {
    final r = await http.post(
      _u('/kyc/document'),
      headers: _headers,
      body: jsonEncode({
        'device_id': deviceId,
        'doc_type': docType,
        'name': name,
        'dob': dob,
        'state': state,
        'photo': photo,
        'document_status': documentStatus,
        'face_status': faceStatus,
        'doc_fingerprint': docFingerprint,
      }),
    );
    return KycDocument.fromJson(_decode(r));
  }

  Future<KycDocument?> myDocument() async {
    final doc = KycDocument.fromJson(
        _decode(await http.get(_u('/kyc/document/me'), headers: _headers)));
    return doc.exists ? doc : null;
  }

  Future<VerifyResult> pollResult(String sessionId) async {
    final r = await http.get(_u('/verify/$sessionId'), headers: _headers);
    return VerifyResult.fromJson(_decode(r));
  }

  // ── Gamification ──────────────────────────────────────────────────────
  Future<int> balance(String address) async {
    final r = await http.get(_u('/rewards/balance/$address'), headers: _headers);
    return (_decode(r)['trst'] ?? 0) as int;
  }

  Future<List<EarnedBadge>> badges(String address) async {
    final r = await http.get(_u('/badges/$address'), headers: _headers);
    return (_decode(r) as List).map((e) => EarnedBadge.fromJson(e)).toList();
  }

  Future<List<LeaderEntry>> leaderboard({String scope = 'global', String? city}) async {
    final q = city != null ? '?scope=$scope&city=$city' : '?scope=$scope';
    final r = await http.get(_u('/leaderboard$q'), headers: _headers);
    final entries = (_decode(r)['entries'] ?? []) as List;
    return entries.map((e) => LeaderEntry.fromJson(e)).toList();
  }

  // ── Vendor ────────────────────────────────────────────────────────────
  Future<Vendor> onboardVendor({
    required String name,
    String? category,
    String? city,
  }) async {
    final r = await http.post(
      _u('/vendors/onboard'),
      headers: _headers,
      body: jsonEncode({'name': name, 'category': category, 'city': city}),
    );
    return Vendor.fromJson(_decode(r));
  }

  Future<Vendor?> myVendor() async {
    final r = await http.get(_u('/vendors/me'), headers: _headers);
    if (r.statusCode == 404) return null;
    return Vendor.fromJson(_decode(r));
  }

  // ── Signed AI packs ───────────────────────────────────────────────────
  Future<List<GroundedFact>> fetchGroundedFacts() async {
    final list = _decode(await http.get(_u('/packs'), headers: _headers)) as List;
    final facts = <GroundedFact>[];
    for (final p in list) {
      final detail = _decode(await http.get(_u('/packs/${p['id']}'), headers: _headers));
      final verified = detail['verified'] == true;
      if (!verified) continue; // only trust signed packs
      final payload = detail['payload'] ?? {};
      for (final f in (payload['facts'] ?? [])) {
        facts.add(GroundedFact(
          question: f['q'] ?? '',
          answer: f['a'] ?? '',
          source: f['source'] ?? payload['source'] ?? '',
          packName: payload['name'] ?? '',
        ));
      }
    }
    return facts;
  }
}
