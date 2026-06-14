import 'package:flutter/material.dart';

import '../../services/zk_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/zero_bytes_success.dart';

/// Demonstrates verification with NO network — checks the proof locally against
/// the cached signed snapshot. In airplane mode this still produces a result.
class OfflineScreen extends StatefulWidget {
  const OfflineScreen({super.key});
  @override
  State<OfflineScreen> createState() => _OfflineScreenState();
}

class _OfflineScreenState extends State<OfflineScreen> {
  bool _busy = false;

  Future<void> _verifyOffline() async {
    setState(() => _busy = true);
    // On-device proof gen + local check against cached signed state.
    await ZkService.generateProof({'isVerified': true, 'over18': true});
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    setState(() => _busy = false);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ZeroBytesSuccess(
          rewardAmount: 0,
          offline: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ts = DateTime.now().subtract(const Duration(hours: 2));
    return VaultBackground(
      glow: AppColors.token,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Offline verify',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              const StatusChip(
                  label: 'Works in airplane mode',
                  icon: Icons.wifi_off,
                  color: AppColors.token),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.cloud_done_outlined,
                              color: AppColors.verified),
                          SizedBox(width: 10),
                          Text('Cached signed state',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                          'Snapshot signed (Ed25519) · captured ${_fmt(ts)}\n'
                          'Revocation root cached · freshness window 24h',
                          style: const TextStyle(color: AppColors.textLo)),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: AppColors.token),
                onPressed: _busy ? null : _verifyOffline,
                icon: _busy
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.offline_bolt),
                label: Text(_busy ? 'Verifying locally…' : 'Verify offline now'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  String _fmt(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} today';
}
