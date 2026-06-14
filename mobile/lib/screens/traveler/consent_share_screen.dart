import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/models.dart';
import '../../services/zk_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/zero_bytes_success.dart';

/// Consent + selective disclosure. The vendor receives ONLY the 5 safe fields.
class ConsentShareScreen extends StatefulWidget {
  final String sessionId;
  final Map<String, dynamic> requiredClaims;
  const ConsentShareScreen({
    super.key,
    required this.sessionId,
    required this.requiredClaims,
  });

  @override
  State<ConsentShareScreen> createState() => _ConsentShareScreenState();
}

class _ConsentShareScreenState extends State<ConsentShareScreen> {
  bool _busy = false;
  String? _error;

  static const _never = [
    'Aadhaar / PAN / Passport number',
    'Address',
    'Device ID',
  ];

  Future<void> _approve(KycDocument doc) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final state = context.read<AppState>();
    try {
      final proof = await ZkService.generateProof(widget.requiredClaims);
      final res = await state.api.verifyCallback(
        sessionId: widget.sessionId,
        holderAddress: state.address,
        proof: proof,
        sharedFields: {
          'name': doc.name,
          'date_of_birth': doc.dob,
          'state': doc.state,
          'photo': doc.photo,
          'document_status': doc.documentStatus,
        },
      );
      if (!res.result) {
        setState(() => _error = res.message);
        return;
      }
      await state.refreshWallet();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ZeroBytesSuccess(
            title: 'SHARED',
            subtitle: 'Only your name, DOB, state & photo — nothing else',
            rewardAmount: 10,
            rewardTx: res.rewardTx,
            badgeUnlocked:
                state.badges.isNotEmpty ? state.badges.last.type : null,
          ),
        ),
      );
    } catch (e) {
      setState(() => _error = 'Sharing failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final doc = state.kycDoc;

    return Scaffold(
      appBar: AppBar(title: const Text('Share identity')),
      body: VaultBackground(
        child: SafeArea(
          child: (doc == null || !doc.exists)
              ? _needsKyc(context)
              : _shareConsent(context, state, doc),
        ),
      ),
    );
  }

  Widget _needsKyc(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.badge_outlined, size: 56, color: AppColors.brand),
            const SizedBox(height: 16),
            Text('Verify your identity first',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text(
              'Go to the Identity tab, scan your document and complete the live '
              'face check, then come back to share.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textLo),
            ),
            const SizedBox(height: 24),
            FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Go back')),
          ],
        ),
      );

  Widget _shareConsent(BuildContext context, AppState state, KycDocument doc) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // status header
        Card(
          color: AppColors.verified.withValues(alpha: 0.06),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _status('Identity Verified', state.identityVerified),
                const SizedBox(height: 8),
                _status('Document Status: ${doc.isValid ? "Valid" : "Suspicious"}',
                    doc.isValid),
                const SizedBox(height: 8),
                _status('Device Status: Registered', doc.deviceRegistered),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text('You will share',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                if (doc.photo != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(base64Decode(doc.photo!),
                        width: 64, height: 64, fit: BoxFit.cover),
                  ),
                if (doc.photo != null) const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _kv('Name', doc.name),
                      _kv('Date of birth', doc.dob),
                      _kv('State', doc.state),
                      _kv('Document', doc.isValid ? 'Valid' : 'Suspicious'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          color: AppColors.danger.withValues(alpha: 0.05),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Never shared',
                    style: TextStyle(
                        color: AppColors.danger, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                ..._never.map((t) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(children: [
                        const Icon(Icons.block_rounded,
                            size: 16, color: AppColors.danger),
                        const SizedBox(width: 8),
                        Text(t, style: const TextStyle(color: AppColors.textHi)),
                      ]),
                    )),
              ],
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 14),
          Text(_error!, style: const TextStyle(color: AppColors.danger)),
        ],
        const SizedBox(height: 22),
        FilledButton.icon(
          onPressed: _busy ? null : () => _approve(doc),
          icon: _busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.check_circle),
          label: Text(_busy ? 'Sharing…' : 'Approve & share'),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Reject'),
          ),
        ),
      ],
    );
  }

  Widget _status(String label, bool ok) => Row(
        children: [
          Icon(ok ? Icons.check_circle_rounded : Icons.cancel_rounded,
              color: ok ? AppColors.verified : AppColors.danger, size: 20),
          const SizedBox(width: 10),
          Expanded(
              child: Text(label,
                  style: const TextStyle(fontWeight: FontWeight.w600))),
        ],
      );

  Widget _kv(String k, String? v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            SizedBox(
                width: 104,
                child: Text(k, style: const TextStyle(color: AppColors.textLo))),
            Expanded(
                child: Text(v ?? '—',
                    style: const TextStyle(fontWeight: FontWeight.w600))),
          ],
        ),
      );
}
