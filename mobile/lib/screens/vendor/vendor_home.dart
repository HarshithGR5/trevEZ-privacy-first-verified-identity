import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'create_request_screen.dart';
import 'vendor_rewards_screen.dart';

class VendorHome extends StatefulWidget {
  const VendorHome({super.key});
  @override
  State<VendorHome> createState() => _VendorHomeState();
}

class _VendorHomeState extends State<VendorHome> {
  int _index = 0;
  final _pages = const [CreateRequestScreen(), VendorRewardsScreen()];

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.build(seed: AppColors.vendor),
      child: Scaffold(
        body: _pages[_index],
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.vendor.withValues(alpha: 0.18),
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.qr_code_2_outlined),
                selectedIcon: Icon(Icons.qr_code_2),
                label: 'Verify'),
            NavigationDestination(
                icon: Icon(Icons.emoji_events_outlined),
                selectedIcon: Icon(Icons.emoji_events),
                label: 'Rewards'),
          ],
        ),
      ),
    );
  }
}
