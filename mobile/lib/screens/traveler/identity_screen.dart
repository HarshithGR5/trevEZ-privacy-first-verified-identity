import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../services/face_service.dart';
import '../../services/ocr_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

class IdentityScreen extends StatefulWidget {
  const IdentityScreen({super.key});
  @override
  State<IdentityScreen> createState() => _IdentityScreenState();
}

class _IdentityScreenState extends State<IdentityScreen> {
  final _picker = ImagePicker();
  String? _docPath;
  OcrResult? _ocr;
  FaceMatchResult? _face;
  bool _busy = false;
  String? _status;
  String? _warning;

  Future<void> _pickDocument() async {
    final src = await _chooseSource();
    if (src == null) return;
    setState(() {
      _busy = true;
      _status = 'Reading document on-device…';
    });
    try {
      final file = await _picker.pickImage(source: src, imageQuality: 90);
      if (file == null) return;
      final ocr = await OcrService.processDocument(file.path);
      setState(() {
        _docPath = file.path;
        _ocr = ocr;
        _face = null;
      });
    } catch (e) {
      setState(() => _status = 'Could not read document: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _takeSelfie() async {
    if (_docPath == null) return;
    setState(() {
      _busy = true;
      _status = 'Matching face on-device…';
    });
    try {
      final file = await _picker.pickImage(
          source: ImageSource.camera,
          preferredCameraDevice: CameraDevice.front,
          imageQuality: 90);
      if (file == null) return;
      final res = await FaceService.compare(_docPath!, file.path);
      setState(() => _face = res);
    } catch (e) {
      setState(() => _status = 'Face check failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    final state = context.read<AppState>();
    final ocr = _ocr!;
    setState(() {
      _busy = true;
      _status = 'Securing your identity…';
      _warning = null;
    });
    try {
      final doc = await state.api.submitDocument(
        deviceId: state.deviceId,
        docType: ocr.docType,
        name: ocr.name,
        dob: ocr.dob,
        state: ocr.state,
        photo: ocr.photoBase64,
        documentStatus: ocr.documentStatus,
        faceStatus: _face?.status,
        docFingerprint: ocr.fingerprint,
      );
      state.setKyc(doc);
      setState(() => _warning = doc.warning);
    } catch (e) {
      setState(() => _status = 'Submit failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<ImageSource?> _chooseSource() {
    return showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Capture with camera'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final existing = state.kycDoc;
    return VaultBackground(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Verify your identity',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('OCR + face match run fully on your phone. We never store '
                'your Aadhaar/PAN/passport number or address.',
                style: TextStyle(color: AppColors.textLo)),
            const SizedBox(height: 16),

            if (existing != null && existing.exists)
              _StatusSummary(
                identityVerified: state.identityVerified,
                docValid: existing.isValid,
                deviceRegistered: existing.deviceRegistered,
              ),

            const SizedBox(height: 8),
            if (_busy)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Row(
                  children: [
                    const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2)),
                    const SizedBox(width: 12),
                    Text(_status ?? 'Working…',
                        style: const TextStyle(color: AppColors.textLo)),
                  ],
                ),
              ),

            // Step 1 — document
            _StepCard(
              index: 1,
              title: 'Upload document',
              done: _ocr != null,
              child: _ocr == null
                  ? FilledButton.icon(
                      onPressed: _busy ? null : _pickDocument,
                      icon: const Icon(Icons.upload_file),
                      label: const Text('Aadhaar / Passport / PAN / DL'),
                    )
                  : _DocFields(ocr: _ocr!, onRetry: _busy ? null : _pickDocument),
            ),

            // Step 2 — face
            _StepCard(
              index: 2,
              title: 'Live face verification',
              enabled: _ocr != null,
              done: _face?.verified == true,
              child: _face == null
                  ? FilledButton.icon(
                      onPressed: (_ocr == null || _busy) ? null : _takeSelfie,
                      icon: const Icon(Icons.face_retouching_natural),
                      label: const Text('Take a live selfie'),
                    )
                  : _FaceResult(res: _face!, onRetry: _busy ? null : _takeSelfie),
            ),

            // Step 3 — finish
            _StepCard(
              index: 3,
              title: 'Secure identity',
              enabled: _ocr != null && _face != null,
              done: existing?.exists == true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_warning != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(children: [
                        const Icon(Icons.warning_amber_rounded,
                            color: AppColors.danger, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(_warning!,
                                style: const TextStyle(
                                    color: AppColors.danger, fontSize: 13))),
                      ]),
                    ),
                  FilledButton.icon(
                    onPressed: (_ocr != null && _face != null && !_busy)
                        ? _submit
                        : null,
                    icon: const Icon(Icons.verified_user),
                    label: Text(existing?.exists == true
                        ? 'Update identity'
                        : 'Finish & secure'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusSummary extends StatelessWidget {
  final bool identityVerified, docValid, deviceRegistered;
  const _StatusSummary(
      {required this.identityVerified,
      required this.docValid,
      required this.deviceRegistered});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _row('Identity Verified', identityVerified),
            const SizedBox(height: 8),
            _row('Document Status: ${docValid ? "Valid" : "Suspicious"}', docValid),
            const SizedBox(height: 8),
            _row('Device Status: ${deviceRegistered ? "Registered" : "Unregistered"}',
                deviceRegistered),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, bool ok) => Row(
        children: [
          Icon(ok ? Icons.check_circle_rounded : Icons.cancel_rounded,
              color: ok ? AppColors.verified : AppColors.danger, size: 20),
          const SizedBox(width: 10),
          Expanded(
              child: Text(label,
                  style: const TextStyle(fontWeight: FontWeight.w600))),
        ],
      );
}

class _DocFields extends StatelessWidget {
  final OcrResult ocr;
  final VoidCallback? onRetry;
  const _DocFields({required this.ocr, this.onRetry});
  @override
  Widget build(BuildContext context) {
    final valid = ocr.documentStatus == 'likely_valid';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (ocr.photoBase64 != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.memory(base64Decode(ocr.photoBase64!),
                    width: 56, height: 56, fit: BoxFit.cover),
              ),
            if (ocr.photoBase64 != null) const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ocr.docTypeLabel,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  StatusChip(
                    label: valid ? 'Likely Valid' : 'Suspicious',
                    icon: valid ? Icons.gpp_good : Icons.gpp_maybe,
                    color: valid ? AppColors.verified : AppColors.danger,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _kv('Name', ocr.name),
        _kv('Date of birth', ocr.dob),
        _kv('State', ocr.state),
        if (ocr.flags.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text('⚠ ${ocr.flags.join(" · ")}',
              style: const TextStyle(color: AppColors.danger, fontSize: 12)),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Re-scan'),
          ),
        ),
      ],
    );
  }

  Widget _kv(String k, String? v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            SizedBox(
                width: 110,
                child: Text(k, style: const TextStyle(color: AppColors.textLo))),
            Expanded(
                child: Text(v ?? '—',
                    style: const TextStyle(fontWeight: FontWeight.w600))),
          ],
        ),
      );
}

class _FaceResult extends StatelessWidget {
  final FaceMatchResult res;
  final VoidCallback? onRetry;
  const _FaceResult({required this.res, this.onRetry});
  @override
  Widget build(BuildContext context) {
    final ok = res.verified;
    return Row(
      children: [
        Icon(ok ? Icons.verified_rounded : Icons.error_outline_rounded,
            color: ok ? AppColors.verified : AppColors.danger, size: 28),
        const SizedBox(width: 12),
        Expanded(
          child: Text(res.message,
              style: TextStyle(
                  color: ok ? AppColors.verified : AppColors.danger,
                  fontWeight: FontWeight.w600)),
        ),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    );
  }
}

class _StepCard extends StatelessWidget {
  final int index;
  final String title;
  final bool enabled;
  final bool done;
  final Widget child;
  const _StepCard({
    required this.index,
    required this.title,
    required this.child,
    this.enabled = true,
    this.done = false,
  });
  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Card(
        margin: const EdgeInsets.only(bottom: 14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: done
                        ? AppColors.verified
                        : AppColors.brand.withValues(alpha: 0.15),
                    child: done
                        ? const Icon(Icons.check, size: 16, color: Colors.white)
                        : Text('$index',
                            style: const TextStyle(
                                color: AppColors.brand,
                                fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 10),
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 16)),
                ],
              ),
              const SizedBox(height: 14),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
