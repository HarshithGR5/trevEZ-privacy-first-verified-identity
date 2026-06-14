import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/models.dart';
import '../../services/zk_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/consent_card.dart';
import '../../widgets/zero_bytes_success.dart';

class ConsentProveScreen extends StatefulWidget {
  final String sessionId;
  final Map<String, dynamic> requiredClaims;
  const ConsentProveScreen({
    super.key,
    required this.sessionId,
    required this.requiredClaims,
  });

  @override
  State<ConsentProveScreen> createState() => _ConsentProveScreenState();
}

class _ConsentProveScreenState extends State<ConsentProveScreen> {
  bool _proving = false;
  String? _error;

  List<String> get _claims => widget.requiredClaims.entries
      .where((e) => e.value == true)
      .map((e) => e.key)
      .toList();

  Future<void> _prove() async {
    setState(() {
      _proving = true;
      _error = null;
    });
    final state = context.read<AppState>();
    try {
      // 1. ZK proof generated ON-DEVICE — raw data never leaves the phone.
      final proof = await ZkService.generateProof(widget.requiredClaims);
      // 2. send only the proof + booleans to the backend.
      final VerifyResult res = await state.api.verifyCallback(
        sessionId: widget.sessionId,
        holderAddress: state.address,
        proof: proof,
      );
      if (!res.result) {
        setState(() => _error = res.message);
        return;
      }
      await state.refreshWallet();
      if (!mounted) return;
      // 3. the hero moment.
      final newBadge = state.badges.isNotEmpty ? state.badges.last.type : null;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ZeroBytesSuccess(
            rewardAmount: 10,
            rewardTx: res.rewardTx,
            badgeUnlocked: newBadge,
            // Done self-pops to the wallet; balance updates live via the
            // ChangeNotifier we already refreshed above.
          ),
        ),
      );
    } catch (e) {
      setState(() => _error = 'Verification failed: $e');
    } finally {
      if (mounted) setState(() => _proving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Consent to prove')),
      body: VaultBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const StatusChip(
                  label: 'Zero-knowledge · on-device',
                  icon: Icons.lock_outline),
              const SizedBox(height: 16),
              Text('You\'re about to prove ${_claims.length} fact(s)',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('Review exactly what is disclosed. Nothing else leaves your phone.',
                  style: TextStyle(color: AppColors.textLo)),
              const SizedBox(height: 18),
              ConsentCard(willLearn: _claims),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(_error!, style: const TextStyle(color: AppColors.danger)),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _proving ? null : _prove,
                icon: _proving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.verified_user),
                label: Text(_proving
                    ? 'Generating proof on-device…'
                    : 'Prove & share 0 bytes'),
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: _proving ? null : () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
