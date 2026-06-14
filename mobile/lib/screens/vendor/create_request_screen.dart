import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../api/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

enum _Stage { setup, waiting, done }

class CreateRequestScreen extends StatefulWidget {
  const CreateRequestScreen({super.key});
  @override
  State<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends State<CreateRequestScreen> {
  _Stage _stage = _Stage.setup;
  final Map<String, bool> _claims = {'isVerified': true, 'over18': true, 'validUntil': false};
  int? _vendorId;
  String? _vendorName;
  String? _sessionId;
  Timer? _poll;
  VerifyResult? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureVendor());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _ensureVendor() async {
    final state = context.read<AppState>();
    try {
      Vendor? v = await state.api.myVendor();
      v ??= await state.api.onboardVendor(
          name: 'Vendor ${state.address.substring(0, 6)}', category: 'hotel');
      setState(() {
        _vendorId = v!.id;
        _vendorName = v.name;
      });
    } catch (e) {
      setState(() => _error = 'Could not load vendor profile: $e');
    }
  }

  Future<void> _createRequest() async {
    final state = context.read<AppState>();
    setState(() => _error = null);
    try {
      final req = await state.api.createVerifyRequest(
        vendorId: _vendorId,
        requiredClaims: Map.fromEntries(_claims.entries.where((e) => e.value)),
      );
      setState(() {
        _sessionId = req.sessionId;
        _stage = _Stage.waiting;
      });
      _startPolling();
    } catch (e) {
      setState(() => _error = 'Failed: $e');
    }
  }

  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 2), (_) async {
      if (_sessionId == null) return;
      try {
        final res = await context.read<AppState>().api.pollResult(_sessionId!);
        if (res.result) {
          _poll?.cancel();
          setState(() {
            _result = res;
            _stage = _Stage.done;
          });
        }
      } catch (_) {}
    });
  }

  void _reset() {
    _poll?.cancel();
    setState(() {
      _stage = _Stage.setup;
      _sessionId = null;
      _result = null;
    });
  }

  String get _qrPayload => jsonEncode({
        'type': 'proof-request',
        'session_id': _sessionId,
        'required_claims':
            Map.fromEntries(_claims.entries.where((e) => e.value)),
      });

  @override
  Widget build(BuildContext context) {
    return VaultBackground(
      glow: AppColors.vendor,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: switch (_stage) {
            _Stage.setup => _buildSetup(context),
            _Stage.waiting => _buildWaiting(context),
            _Stage.done => _buildDone(context),
          },
        ),
      ),
    );
  }

  Widget _buildSetup(BuildContext context) {
    return ListView(
      children: [
        Text('Create verification',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(_vendorName == null ? 'Loading vendor…' : _vendorName!,
            style: const TextStyle(color: AppColors.textLo)),
        const SizedBox(height: 6),
        const StatusChip(
            label: 'GDPR-safe · 0 raw ID collected',
            icon: Icons.gpp_good,
            color: AppColors.vendor),
        const SizedBox(height: 20),
        const SectionTitle('Required claims'),
        ..._claims.keys.map((c) => Card(
              child: SwitchListTile(
                value: _claims[c]!,
                activeThumbColor: AppColors.vendor,
                onChanged: (v) => setState(() => _claims[c] = v),
                title: Text(_label(c)),
                subtitle: Text(c),
              ),
            )),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: AppColors.danger)),
        ],
        const SizedBox(height: 24),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: AppColors.vendor),
          onPressed: _vendorId == null ||
                  !_claims.values.any((v) => v)
              ? null
              : _createRequest,
          icon: const Icon(Icons.qr_code_2),
          label: const Text('Generate proof-request QR'),
        ),
      ],
    );
  }

  Widget _buildWaiting(BuildContext context) {
    return Column(
      children: [
        Text('Scan to verify',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text('Ask the guest to scan this with trevEZ',
            style: TextStyle(color: AppColors.textLo)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(24)),
          child: QrImageView(data: _qrPayload, size: 240),
        ).animate(onPlay: (c) => c.repeat(reverse: true)).fadeIn().scaleXY(
            begin: 0.99, end: 1.01, duration: 1200.ms),
        const SizedBox(height: 24),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
                height: 16,
                width: 16,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.vendor)),
            SizedBox(width: 10),
            Text('Waiting for guest proof…',
                style: TextStyle(color: AppColors.textLo)),
          ],
        ),
        const Spacer(),
        TextButton(onPressed: _reset, child: const Text('Cancel')),
      ],
    );
  }

  Widget _buildDone(BuildContext context) {
    final claims = _result?.satisfiedClaims ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Spacer(),
        Container(
          width: 130,
          height: 130,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.verified.withValues(alpha: 0.12),
            border: Border.all(color: AppColors.verified, width: 2),
          ),
          child: const Icon(Icons.verified_user_rounded,
              size: 70, color: AppColors.verified),
        ).animate().scale(curve: Curves.easeOutBack),
        const SizedBox(height: 24),
        Text('Guest verified',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const StatusChip(
            label: '0 bytes of personal data received',
            icon: Icons.shield_moon_outlined),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          children: claims
              .map((c) => Chip(
                    label: Text(c),
                    backgroundColor: AppColors.surfaceHi,
                    side: BorderSide.none,
                  ))
              .toList(),
        ),
        const SizedBox(height: 16),
        const Text('+12 TRST earned for accepting ZK verification',
            style: TextStyle(color: AppColors.token, fontWeight: FontWeight.w600)),
        const Spacer(),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.vendor),
          onPressed: _reset,
          child: const Text('New verification'),
        ),
      ],
    );
  }

  String _label(String c) => switch (c) {
        'isVerified' => 'Verified guest',
        'over18' => 'Over 18',
        'validUntil' => 'Credential still valid',
        _ => c,
      };
}
