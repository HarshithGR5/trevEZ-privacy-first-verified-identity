import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// The card that sells the privacy thesis: exactly what is disclosed vs withheld.
class ConsentCard extends StatelessWidget {
  final List<String> willLearn; // claims being proven
  const ConsentCard({super.key, required this.willLearn});

  static const _withheld = ['Full name', 'Date of birth', 'Passport number', 'Address', 'Photo'];

  String _pretty(String claim) {
    switch (claim) {
      case 'isVerified':
        return 'You are a verified guest';
      case 'over18':
        return 'You are over 18';
      case 'validUntil':
        return 'Your credential is still valid';
      default:
        return claim;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('They will learn',
                style: TextStyle(color: AppColors.verified, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            ...willLearn.map((c) => _row(Icons.check_circle_rounded, AppColors.verified, _pretty(c))),
            const Divider(height: 28, color: Color(0x1AFFFFFF)),
            const Text('They will NOT learn',
                style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            ..._withheld.map((c) => _row(Icons.block_rounded, AppColors.danger, c)),
          ],
        ),
      ),
    );
  }

  Widget _row(IconData icon, Color color, String label) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 10),
            Expanded(child: Text(label, style: const TextStyle(color: AppColors.textHi))),
          ],
        ),
      );
}
