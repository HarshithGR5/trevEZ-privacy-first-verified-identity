import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../role_select_screen.dart';

class VendorRewardsScreen extends StatefulWidget {
  const VendorRewardsScreen({super.key});
  @override
  State<VendorRewardsScreen> createState() => _VendorRewardsScreenState();
}

class _VendorRewardsScreenState extends State<VendorRewardsScreen> {
  List<LeaderEntry> _board = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    await state.refreshWallet();
    try {
      final board = await state.api.leaderboard(scope: 'global');
      setState(() {
        _board = board;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return VaultBackground(
      glow: AppColors.vendor,
      child: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  Text('Vendor rewards',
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
                          MaterialPageRoute(
                              builder: (_) => const RoleSelectScreen()),
                          (r) => false,
                        );
                      }
                    },
                    icon: const Icon(Icons.logout, color: AppColors.textLo),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: Icons.toll_rounded,
                      color: AppColors.token,
                      value: '${state.balance}',
                      label: 'TRST balance',
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: _StatCard(
                      icon: Icons.gpp_good,
                      color: AppColors.verified,
                      value: 'GDPR-safe',
                      label: 'Compliance badge',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                color: AppColors.verified.withValues(alpha: 0.08),
                child: const Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.savings_outlined, color: AppColors.verified),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Every ZK check avoids storing raw ID — sidestepping €30k–45k GDPR fines.',
                          style: TextStyle(color: AppColors.textHi, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const SectionTitle('Leaderboard'),
              if (_loading)
                const Center(child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                ))
              else if (_board.isEmpty)
                const Text('No entries yet.',
                    style: TextStyle(color: AppColors.textLo))
              else
                ..._board.map((e) => Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.surfaceHi,
                          child: Text('${e.rank}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                        title: Text(e.name ?? _short(e.address)),
                        trailing: Text('${e.trst} TRST',
                            style: const TextStyle(
                                color: AppColors.token,
                                fontWeight: FontWeight.w700)),
                      ),
                    )),
            ],
          ),
        ),
      ),
    );
  }

  String _short(String a) => a.length <= 12
      ? a
      : '${a.substring(0, 6)}…${a.substring(a.length - 4)}';
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value, label;
  const _StatCard(
      {required this.icon,
      required this.color,
      required this.value,
      required this.label});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 10),
            Text(value,
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w800, color: color)),
            Text(label, style: const TextStyle(color: AppColors.textLo, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
