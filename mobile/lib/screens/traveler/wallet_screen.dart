import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/wallet_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../role_select_screen.dart';

/// TRST token contract on Base Sepolia (for the Basescan token view).
const String kTrstToken = '0x81B499a4F18D2897F44A83E8018a98c1afBC2f1B';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  bool _canExport = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final state = context.read<AppState>();
      state.refreshWallet();
      // Offer "export key" only when the account uses the on-device wallet
      // (not a bring-your-own MetaMask address).
      final deviceAddr = await WalletService.peekAddress();
      if (mounted && deviceAddr != null) {
        setState(() => _canExport =
            deviceAddr.toLowerCase() == state.address.toLowerCase());
      }
    });
  }

  Future<void> _openBasescan(String address) async {
    final uri = Uri.parse('https://sepolia.basescan.org/token/$kTrstToken?a=$address');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _exportKey() async {
    final key = await WalletService.exportPrivateKeyHex();
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Your private key'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This key controls your wallet. Import it into MetaMask to hold '
              'your TRST there. Never share it.',
              style: TextStyle(color: AppColors.textLo, fontSize: 13),
            ),
            const SizedBox(height: 14),
            SelectableText(key, style: const TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: key));
              Navigator.pop(ctx);
            },
            child: const Text('Copy'),
          ),
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return VaultBackground(
      child: SafeArea(
        child: RefreshIndicator(
          onRefresh: state.refreshWallet,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Text('My Wallet',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const Spacer(),
                  IconButton(
                    onPressed: () async {
                      await state.logout();
                      if (context.mounted) {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (_) => const RoleSelectScreen()),
                          (r) => false,
                        );
                      }
                    },
                    icon: const Icon(Icons.logout, color: AppColors.textLo),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              _AddressPill(address: state.address),
              const SizedBox(height: 20),
              TrstBalanceCard(balance: state.balance, level: state.level),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openBasescan(state.address),
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: const Text('View on Basescan'),
                    ),
                  ),
                  if (_canExport) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _exportKey,
                        icon: const Icon(Icons.key, size: 18),
                        label: const Text('Export key'),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              const Align(
                alignment: Alignment.centerLeft,
                child: StatusChip(
                    label: 'Self-custody · key stored on-device',
                    icon: Icons.lock_outline),
              ),
              const SizedBox(height: 24),
              const SectionTitle('Badges'),
              if (state.badges.isEmpty)
                const Text('Complete a verification to earn your first badge.',
                    style: TextStyle(color: AppColors.textLo))
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children:
                      state.badges.map((b) => BadgeChip(badge: b)).toList(),
                ),
              const SizedBox(height: 24),
              const SectionTitle('Held credentials'),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.badge_outlined,
                      color: AppColors.verified),
                  title: const Text('Verified Guest Credential'),
                  subtitle: const Text('isVerified · over18 · issued by trevEZ'),
                  trailing: const StatusChip(
                      label: 'Active', icon: Icons.check, color: AppColors.verified),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddressPill extends StatelessWidget {
  final String address;
  const _AddressPill({required this.address});
  @override
  Widget build(BuildContext context) {
    final short = address.length <= 12
        ? address
        : '${address.substring(0, 8)}…${address.substring(address.length - 6)}';
    return Row(
      children: [
        const Icon(Icons.fingerprint, size: 16, color: AppColors.textLo),
        const SizedBox(width: 6),
        Text(short, style: const TextStyle(color: AppColors.textLo)),
      ],
    );
  }
}
