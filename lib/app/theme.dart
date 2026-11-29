import 'package:flutter/material.dart';

/// Token warna dari Design System v0.1.
class AppColors {
  static const adventureBlue = Color(0xFF65B9E8);
  static const blueDeep = Color(0xFF4D9FCF);
  static const skyBlue = Color(0xFFBDE9F7);
  static const forestGreen = Color(0xFF79C98A);
  static const greenDeep = Color(0xFF5AAE6C);
  static const sunshine = Color(0xFFFFD76A);
  static const sunshineDeep = Color(0xFFE8B83E);
  static const coral = Color(0xFFFF9B72);
  static const coralDeep = Color(0xFFD9643A);
  static const lavender = Color(0xFFB9A5E8);
  static const lavenderDeep = Color(0xFF8F78CF);
  static const cream = Color(0xFFFFF7E8);
  static const creamLine = Color(0xFFEADFC8);
  static const navy = Color(0xFF34445D);
  static const navySoft = Color(0xFF5E6B80);
  static const softPink = Color(0xFFF5B8C5);
  static const lockedGray = Color(0xFFD3D8E0);
  static const parentBg = Color(0xFFF4F6F9);
  static const parentLine = Color(0xFFE2E7EE);
}

class AppText {
  static const display = 'Baloo2';
  static const body = 'Nunito';

  static TextStyle title(double size, {Color color = AppColors.navy}) =>
      TextStyle(fontFamily: display, fontWeight: FontWeight.w800, fontSize: size, color: color, height: 1.15);
  static TextStyle heading(double size, {Color color = AppColors.navy}) =>
      TextStyle(fontFamily: display, fontWeight: FontWeight.w700, fontSize: size, color: color, height: 1.2);
  static TextStyle bodyText(double size, {Color color = AppColors.navy, FontWeight weight = FontWeight.w700}) =>
      TextStyle(fontFamily: body, fontWeight: weight, fontSize: size, color: color, height: 1.4);
  static TextStyle number(double size, {Color color = AppColors.navy}) =>
      TextStyle(fontFamily: display, fontWeight: FontWeight.w800, fontSize: size, color: color, height: 1.0);
}

ThemeData buildTheme() => ThemeData(
      useMaterial3: true,
      fontFamily: AppText.body,
      scaffoldBackgroundColor: AppColors.cream,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.adventureBlue,
        primary: AppColors.adventureBlue,
        secondary: AppColors.coral,
        surface: AppColors.cream,
      ),
      textTheme: TextTheme(
        bodyMedium: AppText.bodyText(16),
        bodyLarge: AppText.bodyText(18),
        titleLarge: AppText.title(26),
      ),
    );
