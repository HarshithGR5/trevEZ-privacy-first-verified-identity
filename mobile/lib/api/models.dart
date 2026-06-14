// Lightweight models mirroring the FastAPI responses.

class Session {
  final String token;
  final String role;
  final String walletAddress;
  Session({required this.token, required this.role, required this.walletAddress});

  factory Session.fromJson(Map<String, dynamic> j) => Session(
        token: j['access_token'] ?? '',
        role: j['role'] ?? 'traveler',
        walletAddress: j['wallet_address'] ?? '',
      );
}

class VerifyRequest {
  final String sessionId;
  final Map<String, dynamic> query;
  VerifyRequest({required this.sessionId, required this.query});

  factory VerifyRequest.fromJson(Map<String, dynamic> j) => VerifyRequest(
        sessionId: j['session_id'] ?? '',
        query: Map<String, dynamic>.from(j['query'] ?? {}),
      );
}

class VerifyResult {
  final String sessionId;
  final bool result;
  final List<String> satisfiedClaims;
  final int bytesOfPii;
  final String? rewardTx;
  final String message;
  final Map<String, dynamic>? sharedFields;
  VerifyResult({
    required this.sessionId,
    required this.result,
    required this.satisfiedClaims,
    required this.bytesOfPii,
    required this.rewardTx,
    required this.message,
    this.sharedFields,
  });

  factory VerifyResult.fromJson(Map<String, dynamic> j) => VerifyResult(
        sessionId: j['session_id'] ?? '',
        result: j['result'] ?? false,
        satisfiedClaims: List<String>.from(j['satisfied_claims'] ?? const []),
        bytesOfPii: j['bytes_of_pii_received'] ?? 0,
        rewardTx: j['reward_tx'],
        message: j['message'] ?? '',
        sharedFields: j['shared_fields'] == null
            ? null
            : Map<String, dynamic>.from(j['shared_fields']),
      );
}

/// Named EarnedBadge to avoid clashing with Material's built-in `Badge` widget.
class EarnedBadge {
  final String type;
  final int? tokenId;
  EarnedBadge({required this.type, this.tokenId});
  factory EarnedBadge.fromJson(Map<String, dynamic> j) =>
      EarnedBadge(type: j['badge_type'] ?? '', tokenId: j['token_id']);
}

class LeaderEntry {
  final int rank;
  final String address;
  final String? name;
  final int trst;
  LeaderEntry({required this.rank, required this.address, this.name, required this.trst});
  factory LeaderEntry.fromJson(Map<String, dynamic> j) => LeaderEntry(
        rank: j['rank'] ?? 0,
        address: j['address'] ?? '',
        name: j['name'],
        trst: j['trst'] ?? 0,
      );
}

class Vendor {
  final int id;
  final String name;
  final String? category;
  final String? city;
  final bool complianceBadge;
  final String? walletAddress;
  Vendor({
    required this.id,
    required this.name,
    this.category,
    this.city,
    required this.complianceBadge,
    this.walletAddress,
  });
  factory Vendor.fromJson(Map<String, dynamic> j) => Vendor(
        id: j['id'] ?? 0,
        name: j['name'] ?? '',
        category: j['category'],
        city: j['city'],
        complianceBadge: j['compliance_badge'] ?? false,
        walletAddress: j['wallet_address'],
      );
}

class KycDocument {
  final int id;
  final String docType;
  final String? name;
  final String? dob;
  final String? state;
  final String? photo;
  final String documentStatus; // likely_valid | suspicious | none
  final String? faceStatus; // verified | possible_mismatch
  final bool deviceRegistered;
  final String? warning;

  KycDocument({
    required this.id,
    required this.docType,
    this.name,
    this.dob,
    this.state,
    this.photo,
    required this.documentStatus,
    this.faceStatus,
    required this.deviceRegistered,
    this.warning,
  });

  bool get exists => id != 0 && documentStatus != 'none';
  bool get isValid => documentStatus == 'likely_valid';
  bool get faceVerified => faceStatus == 'verified';

  factory KycDocument.fromJson(Map<String, dynamic> j) => KycDocument(
        id: j['id'] ?? 0,
        docType: j['doc_type'] ?? '',
        name: j['name'],
        dob: j['dob'],
        state: j['state'],
        photo: j['photo'],
        documentStatus: j['document_status'] ?? 'none',
        faceStatus: j['face_status'],
        deviceRegistered: j['device_registered'] ?? false,
        warning: j['warning'],
      );
}

/// A signed grounding fact for the on-device assistant.
class GroundedFact {
  final String question;
  final String answer;
  final String source;
  final String packName;
  GroundedFact({
    required this.question,
    required this.answer,
    required this.source,
    required this.packName,
  });
}
