import 'package:flutter/material.dart';

class AppColors {
  // Converted from HSL in index.css
  static const Color bgPrimary = Color(0xFF17171C); // hsl(240, 10%, 10%)
  static const Color bgSecondary = Color(0xFF222229); // hsl(240, 10%, 15%)

  static const Color accentPrimary = Color(0xFF9D4DFE); // hsl(260, 100%, 65%)
  static const Color accentSecondary = Color(0xFFFF4DCD); // hsl(310, 100%, 65%)

  static const LinearGradient accentGradient = LinearGradient(
    colors: [accentPrimary, accentSecondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color(0xFFB3B3B9); // hsl(240, 10%, 70%)

  static const Color glassBg = Color(0x0DFFFFFF); // rgba(255, 255, 255, 0.05)
  static const Color glassBorder = Color(
    0x1AFFFFFF,
  ); // rgba(255, 255, 255, 0.1)
}
