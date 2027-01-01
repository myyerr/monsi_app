import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MonsiThemeController {
  static const _prefKey = 'monsi_dark_mode';
  static final ValueNotifier<bool> notifier = ValueNotifier<bool>(false);

  static bool get isDark => notifier.value;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    notifier.value = prefs.getBool(_prefKey) ?? false;
  }

  static Future<void> toggle() async {
    final next = !notifier.value;
    notifier.value = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey, next);
  }
}

class MonsiColors {
  static bool get _d => MonsiThemeController.isDark;

  static Color get canvas => _d ? Color(0xFF121821) : Color(0xFFF3EFE8);
  static Color get surface => _d ? Color(0xFF1A2230) : Color(0xFFFFFDF9);
  static Color get recessed => _d ? Color(0xFF202A3A) : Color(0xFFF8F4ED);
  static Color get focal => _d ? Color(0xFF0D131C) : Color(0xFF1E2A3B);
  static Color get focalEnd => _d ? Color(0xFF131B28) : Color(0xFF25344A);
  static Color get primary => Color(0xFFEFB03C);
  static Color get mint => Color(0xFFEFB03C);
  static Color get focalMuted => _d ? Color(0xFF9199A7) : Color(0xFFB8C1D0);

  static Color get ink => _d ? Color(0xFFEFE8DC) : Color(0xFF1E2A3B);
  static Color get muted => _d ? Color(0xFF9199A7) : Color(0xFF7A7468);
  static Color get border => _d ? Color(0xFF2A3445) : Color(0xFFE7DFD2);
  static Color get borderSoft => _d ? Color(0xFF243042) : Color(0xFFEFE8DC);

  static Color get teal => _d ? Color(0xFFEFB03C) : Color(0xFF2B3A55);
  static Color get tealSoft => _d ? Color(0xFF263428) : Color(0xFFE8EFE1);
  static Color get sageInk => _d ? Color(0xFFBBD1A6) : Color(0xFF2F4523);
  static Color get amber => _d ? Color(0xFFF6CF7E) : Color(0xFF7A5310);
  static Color get amberSoft => _d ? Color(0xFF3F341F) : Color(0xFFFBE8BE);
  static Color get crimson => _d ? Color(0xFFF3B79F) : Color(0xFFD2663F);
  static Color get crimsonSoft => _d ? Color(0xFF5A3427) : Color(0xFFF2CDBD);
  static Color get slateSoft => _d ? Color(0xFF202A3A) : Color(0xFFF0E9DD);
}

ThemeData buildMonsiTheme() {
  final isDark = MonsiThemeController.isDark;
  return ThemeData(
    useMaterial3: true,
    brightness: isDark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: MonsiColors.canvas,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Color(0xFFEFB03C),
      brightness: isDark ? Brightness.dark : Brightness.light,
      primary: MonsiColors.teal,
      surface: MonsiColors.surface,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: MonsiColors.canvas,
      foregroundColor: MonsiColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        color: MonsiColors.ink,
        fontSize: 19,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: MonsiColors.surface,
      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: MonsiColors.border, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: MonsiColors.border, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: MonsiColors.primary, width: 1.8),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: MonsiColors.primary,
        foregroundColor: Color(0xFF1E2A3B),
        minimumSize: Size(48, 46),
        padding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        textStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: MonsiColors.surface,
        foregroundColor: MonsiColors.ink,
        minimumSize: Size(48, 46),
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        side: BorderSide(color: MonsiColors.border, width: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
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
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = MonsiThemeController.isDark;
    return Container(
      decoration: BoxDecoration(
        color: MonsiColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: MonsiColors.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: isDark ? Color(0x45000000) : Color(0x161E2A3B),
            blurRadius: 18,
            offset: Offset(0, 8),
            spreadRadius: -8,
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
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = MonsiThemeController.isDark;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [MonsiColors.focal, MonsiColors.focalEnd],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? MonsiColors.border : Color(0x28EFB03C),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? Color(0x55000000) : Color(0x261E2A3B),
            blurRadius: 22,
            offset: Offset(0, 10),
            spreadRadius: -8,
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
      StatusPill(label: label, bg: MonsiColors.tealSoft, fg: MonsiColors.sageInk);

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
        border: Border.all(color: fg.withValues(alpha: 0.25)),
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
