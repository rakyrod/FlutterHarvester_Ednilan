import 'package:material_ui/material_ui.dart';

class AppColors {
  // Farmer / rice field owner side (green + gold, from the wireframes)
  static const green = Color(0xFF3F6E44);
  static const gold = Color(0xFFD6A644);
  static const cream = Color(0xFFF4F1E6);
  static const farmerInk = Color(0xFF1F2A1F);

  // Harvester owner (admin) side (navy + orange)
  static const navy = Color(0xFF22355A);
  static const orange = Color(0xFFE5913F);
  static const ownerBg = Color(0xFFEEF1F6);
  static const ownerInk = Color(0xFF1E2533);

  static const muted = Color(0xFF6B7069);
  static const border = Color(0xFFDDDDD4);
}

class AppTheme {
  static final ThemeData farmer = _build(
    primary: AppColors.green,
    accent: AppColors.gold,
    background: AppColors.cream,
    ink: AppColors.farmerInk,
  );

  static final ThemeData owner = _build(
    primary: AppColors.navy,
    accent: AppColors.orange,
    background: AppColors.ownerBg,
    ink: AppColors.ownerInk,
  );

  static ThemeData _build({
    required Color primary,
    required Color accent,
    required Color background,
    required Color ink,
  }) {
    final radius = BorderRadius.circular(12);
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      secondary: accent,
      surface: Colors.white,
    );
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: c, width: w),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: const TextStyle(
            fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: border(const Color(0xFFB9BDB5)),
        enabledBorder: border(const Color(0xFFB9BDB5)),
        focusedBorder: border(primary, 2),
        errorBorder: border(Colors.red.shade400),
        focusedErrorBorder: border(Colors.red.shade400, 2),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: ink,
          elevation: 0,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          backgroundColor: Colors.white,
          side: BorderSide(color: primary, width: 1.5),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}

/// Opens a new screen and keeps the current side's colors (farmer or owner).
Future<T?> pushThemed<T>(BuildContext context, Widget screen) {
  final theme = Theme.of(context);
  return Navigator.of(context).push<T>(
    MaterialPageRoute(builder: (_) => Theme(data: theme, child: screen)),
  );
}
