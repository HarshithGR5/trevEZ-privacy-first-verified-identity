import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'wallet_screen.dart';
import 'identity_screen.dart';
import 'scan_screen.dart';
import 'assistant_screen.dart';
import 'offline_screen.dart';

class TravelerHome extends StatefulWidget {
  const TravelerHome({super.key});
  @override
  State<TravelerHome> createState() => _TravelerHomeState();
}

class _TravelerHomeState extends State<TravelerHome> {
  int _index = 0;
  final _pages = const [
    WalletScreen(),
    IdentityScreen(),
    ScanScreen(),
    AssistantScreen(),
    OfflineScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.verified.withValues(alpha: 0.18),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet),
              label: 'Wallet'),
          NavigationDestination(
              icon: Icon(Icons.badge_outlined),
              selectedIcon: Icon(Icons.badge),
              label: 'Identity'),
          NavigationDestination(
              icon: Icon(Icons.qr_code_scanner_outlined),
              selectedIcon: Icon(Icons.qr_code_scanner),
              label: 'Scan'),
          NavigationDestination(
              icon: Icon(Icons.assistant_outlined),
              selectedIcon: Icon(Icons.assistant),
              label: 'Assistant'),
          NavigationDestination(
              icon: Icon(Icons.wifi_off_outlined),
              selectedIcon: Icon(Icons.wifi_off),
              label: 'Offline'),
        ],
      ),
    );
  }
}
