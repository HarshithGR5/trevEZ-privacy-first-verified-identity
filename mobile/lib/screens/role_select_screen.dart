import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'auth_screen.dart';
import 'traveler/traveler_home.dart';
import 'vendor/vendor_home.dart';

/// Entry screen: pick Traveler or Vendor mode (single app, two modes).
class RoleSelectScreen extends StatelessWidget {
  const RoleSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: VaultBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.verified_user_rounded,
                        color: AppColors.brand, size: 30),
                    const SizedBox(width: 10),
                    Text('trevEZ',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Backend settings',
                      onPressed: () => _backendDialog(context),
                      icon: const Icon(Icons.settings_outlined,
                          color: AppColors.textLo),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Prove you are a verified guest — without handing over a single byte of ID.',
                  style: TextStyle(color: AppColors.textLo, fontSize: 15),
                ),
                const SizedBox(height: 8),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: StatusChip(
                      label: 'On-device · 0 network calls for proofs',
                      icon: Icons.smartphone),
                ),
                const Spacer(),
                _RoleCard(
                  title: 'I am a Traveler',
                  subtitle: 'Scan, prove, earn TRST. Hold your verified-guest wallet.',
                  icon: Icons.flight_takeoff_rounded,
                  accent: AppColors.verified,
                  onTap: () => _go(context, 'traveler'),
                ).animate().fadeIn().slideY(begin: 0.2, end: 0),
                const SizedBox(height: 16),
                _RoleCard(
                  title: 'I am a Vendor',
                  subtitle: 'Request a ZK verification, accept guests with 0 data held.',
                  icon: Icons.storefront_rounded,
                  accent: AppColors.vendor,
                  onTap: () => _go(context, 'vendor'),
                ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.2, end: 0),
                const Spacer(),
                Center(
                  child: Text('trevEZ · verified identity, your way',
                      style: TextStyle(
                          color: AppColors.textLo.withValues(alpha: 0.7),
                          fontSize: 12)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _go(BuildContext context, String role) {
    final state = context.read<AppState>();
    final loggedInRole = state.isLoggedIn ? state.role : null;
    final dest = role == 'vendor'
        ? const VendorHome()
        : const TravelerHome();
    if (loggedInRole == role) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => dest));
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AuthScreen(role: role)),
      );
    }
  }

  Future<void> _backendDialog(BuildContext context) async {
    final controller = TextEditingController(text: AppConfig.baseUrl);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Backend URL'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                  hintText: 'http://192.168.x.x:8000'),
            ),
            const SizedBox(height: 8),
            const Text(
              'Use your laptop\'s LAN IP on a real phone, or 10.0.2.2 on the emulator.',
              style: TextStyle(color: AppColors.textLo, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              await AppConfig.setBaseUrl(controller.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;
  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: accent, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(subtitle,
                        style: const TextStyle(
                            color: AppColors.textLo, fontSize: 13)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded,
                  size: 16, color: AppColors.textLo),
            ],
          ),
        ),
      ),
    );
  }
}
