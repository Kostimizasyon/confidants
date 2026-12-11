import 'package:flutter/material.dart';

abstract final class AppColors {
  static const Color primaryDarkBlue = Color(0xFF0D1B2A);
  static const Color secondaryDarkBlue = Color(0xFF1B263B);
  static const Color accentBlue = Color(0xFF415A77);
  static const Color accentHighlight = Color(0xFF778DA9);

  static const Color backgroundDark = Color(0xFF0A0A0A);
  static const Color backgroundLight = Color(0xFFF8F9FA);

  static const Color surfaceDark = Color(0xFF141414);
  static const Color surfaceLight = Color(0xFFFFFFFF);

  static const Color textPrimaryDark = Color(0xFFEDEDED);
  static const Color textPrimaryLight = Color(0xFF111111);

  static const Color textSecondaryDark = Color(0xFF9E9E9E);
  static const Color textSecondaryLight = Color(0xFF555555);

  static const Color borderDark = Color(0xFF262626);
  static const Color borderLight = Color(0xFFE0E0E0);

  static const Color error = Color(0xFFD32F2F);
  static const Color success = Color(0xFF388E3C);
  static const Color transparent = Colors.transparent;

  // Floating capsule navigation tokens (One UI style)
  static const Color navBarDark = Color(0xFF202024);
  static const Color navBarLight = Color(0xFFE8E8ED);
  static const Color navBarBorderDark = Color(0xFF2C2C32);
  static const Color navBarBorderLight = Color(0xFFD8D8DE);
  static const Color navPillDark = Color(0xFF34343A);
  static const Color navPillLight = Color(0xFFD4D4DC);

  // Samsung One UI pastel gradient tokens
  static const Color gradientPeachStart = Color(0xFFFFB074);
  static const Color gradientPeachEnd = Color(0xFFFF8B66);
  static const Color gradientSkyStart = Color(0xFF82C8FA);
  static const Color gradientSkyEnd = Color(0xFF5BA3F5);
  static const Color gradientBlueStart = Color(0xFF70B8F8);
  static const Color gradientBlueEnd = Color(0xFF5296EE);
  static const Color gradientLavenderStart = Color(0xFFB39DDB);
  static const Color gradientLavenderEnd = Color(0xFF9575CD);
  static const Color gradientMintStart = Color(0xFF80CBC4);
  static const Color gradientMintEnd = Color(0xFF4DB6AC);

  // Avatar cyan-to-blue gradient
  static const Color avatarGradientStart = Color(0xFF4DD0E1);
  static const Color avatarGradientEnd = Color(0xFF42A5F5);

  // Memoir score palette (/100 tier colors)
  // 90–100 Gold:     #F5BA0A
  // 80–89  Green:    #2CF239
  // 70–79  Yellow:   #FFF700
  // 50–69  Orange:   #F7912B
  // 30–49  Red:      #E44949
  // 0–29   Dark Red: #8C1D1D
  static const Color memoirGold = Color(0xFFF5BA0A);
  static const Color memoirGreen = Color(0xFF2CF239);
  static const Color memoirYellow = Color(0xFFFFF700);
  static const Color memoirOrange = Color(0xFFF7912B);
  static const Color memoirRed = Color(0xFFE44949);
  static const Color memoirDarkRed = Color(0xFF8C1D1D);

  /// Returns the Memoir score tier color for a `/100` integer score.
  static Color memoirScoreColor(int score) {
    if (score >= 90) return memoirGold;
    if (score >= 80) return memoirGreen;
    if (score >= 70) return memoirYellow;
    if (score >= 50) return memoirOrange;
    if (score >= 30) return memoirRed;
    return memoirDarkRed;
  }

  /// Returns a theme-legible foreground shade derived from [base] for score text.
  static Color memoirScoreForeground(Color base, {required bool isDark}) {
    final luminance = base.computeLuminance();
    if (isDark && luminance < 0.14) {
      return Color.lerp(base, Colors.white, 0.34) ?? base;
    }
    if (!isDark && luminance > 0.45) {
      return Color.lerp(base, Colors.black, 0.42) ?? base;
    }
    return base;
  }
}
