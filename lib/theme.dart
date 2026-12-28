import 'package:flutter/material.dart';

class MonsiColors {
  static const canvas = Color(0xFFF3F4F0);
  static const surface = Color(0xFFFFFFFF);
  static const recessed = Color(0xFFECEFE9);
  static const focal = Color(0xFF0D2B2A);
  static const focalEnd = Color(0xFF123D3A);
  static const mint = Color(0xFF99E2D4);
  static const focalMuted = Color(0xFFB4CEC9);

  static const ink = Color(0xFF122026);
  static const muted = Color(0xFF4B5E63);
  static const border = Color(0xFFDCE1DC);

  static const teal = Color(0xFF0F766E);
  static const tealSoft = Color(0xFFE3F2EF);
  static const amber = Color(0xFFB45309);
  static const amberSoft = Color(0xFFFEF3C7);
  static const crimson = Color(0xFFBE123C);
  static const crimsonSoft = Color(0xFFFFE4E6);
  static const slateSoft = Color(0xFFE7ECE8);
}

ThemeData buildMonsiTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: MonsiColors.canvas,
    colorScheme: ColorScheme.fromSeed(
      seedColor: MonsiColors.teal,
      primary: MonsiColors.teal,
      surface: MonsiColors.surface,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: MonsiColors.surface,
      foregroundColor: MonsiColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        color: MonsiColors.ink,
        fontSize: 17,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: MonsiColors.surface,
      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: MonsiColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: MonsiColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: MonsiColors.teal, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: MonsiColors.teal,
        foregroundColor: Colors.white,
        minimumSize: Size(48, 46),
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: MonsiColors.ink,
        minimumSize: Size(48, 46),
        side: BorderSide(color: MonsiColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
  );
}

class SheetBox extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const SheetBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(15),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: MonsiColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MonsiColors.border),
        boxShadow: [
          BoxShadow(
            color: Color(0x0D122026),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      padding: padding,
      child: child,
    );
  }
}

class FocalBox extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const FocalBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [MonsiColors.focal, MonsiColors.focalEnd],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Color(0x2E0D2B2A),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      padding: padding,
      child: child,
    );
  }
}

class StatusPill extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;

  const StatusPill({
    super.key,
    required this.label,
    required this.bg,
    required this.fg,
  });

  factory StatusPill.teal(String label) =>
      StatusPill(label: label, bg: MonsiColors.tealSoft, fg: MonsiColors.teal);

  factory StatusPill.amber(String label) =>
      StatusPill(label: label, bg: MonsiColors.amberSoft, fg: MonsiColors.amber);

  factory StatusPill.crimson(String label) =>
      StatusPill(label: label, bg: MonsiColors.crimsonSoft, fg: MonsiColors.crimson);

  factory StatusPill.slate(String label) =>
      StatusPill(label: label, bg: MonsiColors.slateSoft, fg: MonsiColors.muted);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

String formatMinutes(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h > 0) return '${h}j ${m}m';
  return '${m}m';
}
