import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// trevEZ design system — soft pastel, light, industry-grade fintech feel.
class AppColors {
  static const bg = Color(0xFFF5F5FB); // soft lavender-white canvas
  static const surface = Color(0xFFFFFFFF); // cards
  static const surfaceHi = Color(0xFFEFF0F8); // inputs / chips
  static const border = Color(0xFFE7E8F2);

  static const brand = Color(0xFF7C6CF0); // trevEZ pastel indigo (primary)
  static const verified = Color(0xFF2FBF9E); // pastel mint = verified / success
  static const token = Color(0xFFF6A96B); // pastel peach = TRST tokens
  static const vendor = Color(0xFF5AA9FF); // pastel sky = vendor mode
  static const danger = Color(0xFFF2728A); // soft coral = error / refusal

  static const textHi = Color(0xFF222538); // dark slate
  static const textLo = Color(0xFF838AA3); // muted grey
}

class AppTheme {
  static ThemeData build({Color seed = AppColors.brand}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
      surface: AppColors.surface,
    ).copyWith(
      primary: seed,
      secondary: AppColors.token,
      error: AppColors.danger,
      onSurface: AppColors.textHi,
    );

    final text = GoogleFonts.plusJakartaSansTextTheme(
      ThemeData.light().textTheme,
    ).apply(bodyColor: AppColors.textHi, displayColor: AppColors.textHi);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.bg,
      textTheme: text,
      fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shadowColor: AppColors.brand.withValues(alpha: 0.10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textHi,
        elevation: 0,
        centerTitle: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          backgroundColor: seed,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textHi,
          minimumSize: const Size.fromHeight(50),
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceHi,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        hintStyle: const TextStyle(color: AppColors.textLo),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      dividerTheme: const DividerThemeData(color: AppColors.border),
    );
  }
}

/// Soft pastel gradient backdrop, tinted by [glow] (the active mode's accent).
class VaultBackground extends StatelessWidget {
  final Widget child;
  final Color glow;
  const VaultBackground({super.key, required this.child, this.glow = AppColors.brand});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(glow.withValues(alpha: 0.10), AppColors.bg),
            AppColors.bg,
          ],
        ),
      ),
      child: child,
    );
  }
}
