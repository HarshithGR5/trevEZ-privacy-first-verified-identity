import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;

/// Result of on-device document OCR + authenticity heuristic.
class OcrResult {
  final String docType; // aadhaar | passport | pan | driving_license | unknown
  final String? name;
  final String? dob;
  final String? state;
  final String? photoBase64; // cropped face from the document
  final String documentStatus; // likely_valid | suspicious
  final List<String> flags;
  final String fingerprint; // hash of safe fields (cross-device reuse check)

  OcrResult({
    required this.docType,
    required this.name,
    required this.dob,
    required this.state,
    required this.photoBase64,
    required this.documentStatus,
    required this.flags,
    required this.fingerprint,
  });

  String get docTypeLabel => switch (docType) {
        'aadhaar' => 'Aadhaar',
        'passport' => 'Passport',
        'pan' => 'PAN',
        'driving_license' => 'Driving License',
        _ => 'Unknown document',
      };
}

/// On-device OCR pipeline. The raw document image NEVER leaves the phone —
/// we extract only the safe fields and discard everything else (numbers, etc.).
class OcrService {
  static const _states = [
    'Andhra Pradesh', 'Arunachal Pradesh', 'Assam', 'Bihar', 'Chhattisgarh',
    'Goa', 'Gujarat', 'Haryana', 'Himachal Pradesh', 'Jharkhand', 'Karnataka',
    'Kerala', 'Madhya Pradesh', 'Maharashtra', 'Manipur', 'Meghalaya',
    'Mizoram', 'Nagaland', 'Odisha', 'Punjab', 'Rajasthan', 'Sikkim',
    'Tamil Nadu', 'Telangana', 'Tripura', 'Uttar Pradesh', 'Uttarakhand',
    'West Bengal', 'Delhi', 'Jammu and Kashmir', 'Ladakh', 'Puducherry',
  ];
  static const _nameStop = [
    'INDIA', 'GOVERNMENT', 'GOVT', 'AADHAAR', 'PASSPORT', 'INCOME', 'TAX',
    'DRIVING', 'LICENCE', 'LICENSE', 'DEPARTMENT', 'AUTHORITY', 'UNIQUE',
    'IDENTIFICATION', 'REPUBLIC', 'PERMANENT', 'ACCOUNT', 'MALE', 'FEMALE',
    'DOB', 'BIRTH', 'NAME', 'FATHER', 'ADDRESS', 'SIGNATURE', 'NUMBER',
  ];

  static Future<OcrResult> processDocument(String imagePath) async {
    final input = InputImage.fromFilePath(imagePath);

    // 1. OCR
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    final recognized = await recognizer.processImage(input);
    final text = recognized.text;
    final upper = text.toUpperCase();
    await recognizer.close();

    // 2. document type
    String docType = 'unknown';
    if (upper.contains('AADHAAR') ||
        upper.contains('UNIQUE IDENTIFICATION') ||
        RegExp(r'\d{4}\s\d{4}\s\d{4}').hasMatch(text)) {
      docType = 'aadhaar';
    } else if (upper.contains('PASSPORT') || upper.contains('REPUBLIC OF INDIA')) {
      docType = 'passport';
    } else if (upper.contains('INCOME TAX') || upper.contains('PERMANENT ACCOUNT')) {
      docType = 'pan';
    } else if (upper.contains('DRIVING LICENCE') ||
        upper.contains('DRIVING LICENSE') ||
        upper.contains('DL NO')) {
      docType = 'driving_license';
    }

    // 3. DOB
    final dob =
        RegExp(r'(\d{2}[/-]\d{2}[/-]\d{4})').firstMatch(text)?.group(1);

    // 4. state
    String? state;
    for (final s in _states) {
      if (upper.contains(s.toUpperCase())) {
        state = s;
        break;
      }
    }

    // 5. name heuristic — a clean alphabetic line, 2–4 words, no keywords/digits
    String? name;
    for (final raw in text.split('\n')) {
      final line = raw.trim();
      if (line.length < 4 || RegExp(r'\d').hasMatch(line)) continue;
      if (_nameStop.any((k) => line.toUpperCase().contains(k))) continue;
      final words = line.split(RegExp(r'\s+'));
      if (words.length >= 2 &&
          words.length <= 4 &&
          RegExp(r'^[A-Za-z .]+$').hasMatch(line)) {
        name = line;
        break;
      }
    }

    // 6. photo: detect the face on the document and crop it
    String? photo;
    bool faceFound = false;
    final detector = FaceDetector(options: FaceDetectorOptions());
    final faces = await detector.processImage(input);
    await detector.close();
    if (faces.isNotEmpty) {
      faceFound = true;
      try {
        final decoded = img.decodeImage(await File(imagePath).readAsBytes());
        if (decoded != null) {
          final b = faces.first.boundingBox;
          final x = b.left.toInt().clamp(0, decoded.width - 1);
          final y = b.top.toInt().clamp(0, decoded.height - 1);
          final w = b.width.toInt().clamp(1, decoded.width - x);
          final h = b.height.toInt().clamp(1, decoded.height - y);
          final crop = img.copyCrop(decoded, x: x, y: y, width: w, height: h);
          photo = base64Encode(img.encodeJpg(crop, quality: 80));
        }
      } catch (_) {}
    }

    // 7. authenticity heuristic
    final flags = <String>[];
    if (docType == 'unknown') flags.add('Unrecognized document layout');
    if (name == null) flags.add('Name not detected');
    if (dob == null) flags.add('Date of birth not detected');
    if (!faceFound) flags.add('Photo not detected');
    final status = (docType != 'unknown' && name != null && dob != null && faceFound)
        ? 'likely_valid'
        : 'suspicious';

    // 8. fingerprint of safe fields only
    final fp = sha256
        .convert(utf8.encode('$docType|${name ?? ''}|${dob ?? ''}|${state ?? ''}'))
        .toString()
        .substring(0, 32);

    return OcrResult(
      docType: docType,
      name: name,
      dob: dob,
      state: state,
      photoBase64: photo,
      documentStatus: status,
      flags: flags,
      fingerprint: fp,
    );
  }
}
