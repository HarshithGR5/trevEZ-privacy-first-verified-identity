import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/app_theme.dart';

/// The money shot: full-screen "✅ Verified — 0 bytes shared" with a shield
/// that fills teal, a reward tick-up, and a badge reveal.
class ZeroBytesSuccess extends StatefulWidget {
  final int rewardAmount;
  final String? badgeUnlocked;
  final String? rewardTx;
  final bool offline;
  final String? subtitle; // overrides the "0 bytes shared" line
  final String title;
  final VoidCallback? onDone;

  const ZeroBytesSuccess({
    super.key,
    required this.rewardAmount,
    this.onDone,
    this.badgeUnlocked,
    this.rewardTx,
    this.offline = false,
    this.subtitle,
    this.title = 'VERIFIED',
  });

  @override
  State<ZeroBytesSuccess> createState() => _ZeroBytesSuccessState();
}

class _ZeroBytesSuccessState extends State<ZeroBytesSuccess> {
  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
  }

  @override
  Widget build(BuildContext context) {
    return VaultBackground(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Spacer(),
              Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.verified.withValues(alpha: 0.12),
                  border: Border.all(color: AppColors.verified, width: 2),
                ),
                child: const Icon(Icons.verified_user_rounded,
                    size: 84, color: AppColors.verified),
              )
                  .animate()
                  .scale(duration: 420.ms, curve: Curves.easeOutBack)
                  .then()
                  .shimmer(duration: 900.ms, color: AppColors.verified),
              const SizedBox(height: 28),
              Text(widget.title,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800, letterSpacing: 2))
                  .animate()
                  .fadeIn(delay: 250.ms)
                  .slideY(begin: 0.3, end: 0),
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.shield_moon_outlined,
                      size: 18, color: AppColors.verified),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      widget.subtitle ??
                          (widget.offline ? '0 bytes shared · offline' : '0 bytes shared'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: AppColors.verified,
                          fontWeight: FontWeight.w600,
                          fontSize: 16),
                    ),
                  ),
                ],
              ).animate().fadeIn(delay: 450.ms),
              const SizedBox(height: 36),
              _RewardPill(amount: widget.rewardAmount)
                  .animate()
                  .fadeIn(delay: 700.ms)
                  .slideY(begin: 0.4, end: 0),
              if (widget.badgeUnlocked != null) ...[
                const SizedBox(height: 16),
                _BadgeReveal(label: widget.badgeUnlocked!)
                    .animate()
                    .fadeIn(delay: 1100.ms)
                    .scale(begin: const Offset(0.7, 0.7)),
              ],
              const Spacer(),
              if (widget.rewardTx != null)
                Text('tx ${_short(widget.rewardTx!)}',
                    style: const TextStyle(
                        color: AppColors.textLo, fontSize: 12)),
              const SizedBox(height: 12),
              FilledButton(
                // Pop using THIS screen's own (valid) context — the caller's
                // context is dead after pushReplacement, which caused the hang.
                onPressed: () {
                  final nav = Navigator.of(context);
                  if (nav.canPop()) nav.pop();
                  widget.onDone?.call();
                },
                child: const Text('Done'),
              ).animate().fadeIn(delay: 900.ms),
            ],
          ),
        ),
      ),
    );
  }

  String _short(String s) =>
      s.length <= 14 ? s : '${s.substring(0, 8)}…${s.substring(s.length - 4)}';
}

class _RewardPill extends StatelessWidget {
  final int amount;
  const _RewardPill({required this.amount});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.token.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.token.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.toll_rounded, color: AppColors.token),
          const SizedBox(width: 10),
          Text('+$amount TRST',
              style: const TextStyle(
                  color: AppColors.token,
                  fontWeight: FontWeight.w800,
                  fontSize: 20)),
        ],
      ),
    );
  }
}

class _BadgeReveal extends StatelessWidget {
  final String label;
  const _BadgeReveal({required this.label});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(Icons.military_tech_rounded,
              color: AppColors.token, size: 20),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'Badge unlocked · $label',
              textAlign: TextAlign.center,
              softWrap: true,
              style: const TextStyle(
                  color: AppColors.textHi,
                  fontWeight: FontWeight.w600,
                  fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}
