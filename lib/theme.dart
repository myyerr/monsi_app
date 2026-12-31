import 'package:flutter/material.dart';

class MonsiColors {
  static const canvas = Color(0xFFEDF2F7);
  static const surface = Color(0xFFFFFFFF);
  static const recessed = Color(0xFFDCEBFA);
  static const focal = Color(0xFF171F4D);
  static const focalEnd = Color(0xFF11173C);
  static const primary = Color(0xFF38BDF8);
  static const mint = Color(0xFF38BDF8);
  static const focalMuted = Color(0xFFD1D5DB);

  static const ink = Color(0xFF111827);
  static const muted = Color(0xFF4B5563);
  static const border = Color(0xFF171F4D);
  static const borderSoft = Color(0xFFC7D3E3);

  static const teal = Color(0xFF156CB0);
  static const tealSoft = Color(0xFFDCEBFA);
  static const amber = Color(0xFFB45309);
  static const amberSoft = Color(0xFFFEF3C7);
  static const crimson = Color(0xFFBE123C);
  static const crimsonSoft = Color(0xFFFFE4E6);
  static const slateSoft = Color(0xFFE5E7EB);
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
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: MonsiColors.border, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: MonsiColors.border, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: MonsiColors.teal, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: MonsiColors.primary,
        foregroundColor: MonsiColors.ink,
        minimumSize: Size(48, 46),
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        side: BorderSide(color: MonsiColors.border, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: MonsiColors.surface,
        foregroundColor: MonsiColors.ink,
        minimumSize: Size(48, 46),
        side: BorderSide(color: MonsiColors.border, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MonsiColors.border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Color(0x24171F4D),
            blurRadius: 0,
            offset: Offset(0, 4),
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
        border: Border.all(color: MonsiColors.border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Color(0x38171F4D),
            blurRadius: 0,
            offset: Offset(0, 5),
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
      StatusPill(label: label, bg: MonsiColors.tealSoft, fg: MonsiColors.focal);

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
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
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
