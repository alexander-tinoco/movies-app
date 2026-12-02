import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tokens de la identidad Prism (ver documentation/design).
class P {
  static const bg = Color(0xFFF5F5F7);
  static const surface = Color(0xFFFFFFFF);
  static const label = Color(0xFF1D1D1F);
  static const label2 = Color(0xFF6E6E73);
  static const separator = Color(0xFFD2D2D7);
  static const graphite = Color(0xFF2C2C2E);
  static const accent = Color(0xFF8E7CFF);
  static const success = Color(0xFF34C759);
  static const error = Color(0xFFFF3B30);

  static const rSm = 12.0;
  static const rMd = 20.0;
  static const rLg = 28.0;
  static const rPill = 44.0;

  static const softShadow = [BoxShadow(color: Color(0x14000000), blurRadius: 60, offset: Offset(0, 20))];
}

/// Escala tipográfica (Inter).
class T {
  static TextStyle get _base => GoogleFonts.inter(color: P.label);
  static TextStyle get display =>
      _base.copyWith(fontSize: 48, height: 52 / 48, fontWeight: FontWeight.w700, letterSpacing: -1.2);
  static TextStyle get largeTitle =>
      _base.copyWith(fontSize: 34, height: 38 / 34, fontWeight: FontWeight.w700, letterSpacing: -0.85);
  static TextStyle get title =>
      _base.copyWith(fontSize: 28, height: 34 / 28, fontWeight: FontWeight.w600, letterSpacing: -0.6);
  static TextStyle get title3 =>
      _base.copyWith(fontSize: 20, height: 25 / 20, fontWeight: FontWeight.w600, letterSpacing: -0.3);
  static TextStyle get headline => _base.copyWith(fontSize: 17, height: 22 / 17, fontWeight: FontWeight.w600);
  static TextStyle get body => _base.copyWith(fontSize: 17, height: 24 / 17);
  static TextStyle get callout => _base.copyWith(fontSize: 15, height: 20 / 15, fontWeight: FontWeight.w500);
  static TextStyle get caption => _base.copyWith(fontSize: 13, height: 18 / 13, color: P.label2);
  static TextStyle get overline =>
      _base.copyWith(fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w600, letterSpacing: 0.6, color: P.label2);
}

ThemeData prismTheme() {
  final text = GoogleFonts.interTextTheme().apply(bodyColor: P.label, displayColor: P.label);
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: P.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: P.accent,
      primary: P.graphite,
      secondary: P.accent,
      surface: P.surface,
      error: P.error,
      brightness: Brightness.light,
    ),
    textTheme: text,
    splashFactory: NoSplash.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: P.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      foregroundColor: P.label,
      titleTextStyle: T.headline,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: P.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: T.body.copyWith(color: P.label2),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(P.rSm),
        borderSide: const BorderSide(color: P.separator),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(P.rSm),
        borderSide: const BorderSide(color: P.separator),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(P.rSm),
        borderSide: const BorderSide(color: P.accent, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(P.rSm),
        borderSide: const BorderSide(color: P.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(P.rSm),
        borderSide: const BorderSide(color: P.error, width: 2),
      ),
      errorStyle: T.caption.copyWith(color: P.error),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: P.graphite,
      contentTextStyle: T.callout.copyWith(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(P.rMd)),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? P.success : P.separator),
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
  );
}
