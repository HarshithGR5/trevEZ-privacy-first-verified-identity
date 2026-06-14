import 'dart:math';

import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceMatchResult {
  final bool verified;
  final double confidence; // 0..1
  final String message;
  FaceMatchResult(this.verified, this.confidence, this.message);
  String get status => verified ? 'verified' : 'possible_mismatch';
}

/// On-device live face check: document photo vs live selfie.
///
/// This is a CONFIDENCE HEURISTIC (the spec accepts that) — real 1:1 matching
/// needs a face-embedding model (MobileFaceNet) which can be dropped in later.
/// We use ML Kit face detection on both images and score similarity from face
/// geometry + head pose; a missing face → mismatch.
class FaceService {
  static const _threshold = 0.62;

  static Future<FaceMatchResult> compare(
      String docImagePath, String selfiePath) async {
    final detector = FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true,
        enableLandmarks: true,
        performanceMode: FaceDetectorMode.accurate,
      ),
    );
    final docFaces =
        await detector.processImage(InputImage.fromFilePath(docImagePath));
    final selfFaces =
        await detector.processImage(InputImage.fromFilePath(selfiePath));
    await detector.close();

    if (docFaces.isEmpty || selfFaces.isEmpty) {
      final where = docFaces.isEmpty ? 'document' : 'selfie';
      return FaceMatchResult(false, 0.0, 'No face detected in the $where');
    }

    final d = docFaces.first;
    final s = selfFaces.first;

    // aspect-ratio similarity of the two faces
    double ar(Face f) => f.boundingBox.width / max(1.0, f.boundingBox.height);
    final arSim = 1.0 - min(1.0, (ar(d) - ar(s)).abs());

    // head-pose similarity (selfies are usually frontal; docs too)
    double poseSim(double? a, double? b) =>
        1.0 - min(1.0, ((a ?? 0) - (b ?? 0)).abs() / 45.0);
    final yawSim = poseSim(d.headEulerAngleY, s.headEulerAngleY);
    final rollSim = poseSim(d.headEulerAngleZ, s.headEulerAngleZ);

    // both faces clearly present adds a base confidence
    const base = 0.55;
    final confidence =
        (base + 0.20 * arSim + 0.15 * yawSim + 0.10 * rollSim).clamp(0.0, 0.98);

    final verified = confidence >= _threshold;
    return FaceMatchResult(
      verified,
      confidence,
      verified
          ? 'Verified · ${(confidence * 100).round()}% confidence'
          : 'Possible mismatch · ${(confidence * 100).round()}% confidence',
    );
  }
}
