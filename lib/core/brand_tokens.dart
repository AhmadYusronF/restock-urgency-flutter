import 'package:flutter/material.dart';

/// Shared design tokens from `docs/brand-design.md` & `DEC-22` (Dir F3).
class BrandColors {
  BrandColors._();

  static const Color background = Color(0xFF151613);
  static const Color onBackground = Color(0xFFE5E7DF);
  static const Color surface = Color(0xFF1D1F1A);
  static const Color onSurface = Color(0xFFE5E7DF);
  static const Color surfaceElevated = Color(0xFF252720);
  static const Color border = Color(0xFF303229);
  static const Color textSecondary = Color(0xFF929587);

  static const Color primary = Color(0xFFB5CC45);
  static const Color onPrimary = Color(0xFF151613);
  static const Color mutedAccent = Color(0xFF78883A);
  static const Color darkAccent = Color(0xFF30391B);

  static const Color warning = Color(0xFFF5B841);
  static const Color warningContainer = Color(0xFF2B2416);
  static const Color warningBorder = Color(0xFF5A461C);

  static const Color error = Color(0xFFFF897D);
  static const Color errorContainer = Color(0xFF331B19);
  static const Color errorBorder = Color(0xFF692B26);

  // Semantic category badge colors (DEC-22)
  static const Color tundaBeli = Color(0xFF929587);
  static const Color pertimbangkan = Color(0xFFF5B841);
  static const Color beliBal = Color(0xFFB5CC45);
}

class CategoryVisual {
  const CategoryVisual({
    required this.id,
    required this.label,
    required this.color,
    required this.containerColor,
    required this.borderColor,
    required this.icon,
    required this.shortAdvice,
  });

  final String id;
  final String label;
  final Color color;
  final Color containerColor;
  final Color borderColor;
  final IconData icon;
  final String shortAdvice;

  static const CategoryVisual tundaBeli = CategoryVisual(
    id: 'tunda_beli',
    label: 'Tunda Beli',
    color: BrandColors.tundaBeli,
    containerColor: Color(0xFF22241F),
    borderColor: Color(0xFF45483F),
    icon: Icons.pause_circle_outline_rounded,
    shortAdvice: 'Stok masih cukup atau permintaan belum mendesak.',
  );

  static const CategoryVisual pertimbangkan = CategoryVisual(
    id: 'pertimbangkan',
    label: 'Pertimbangkan',
    color: BrandColors.pertimbangkan,
    containerColor: BrandColors.warningContainer,
    borderColor: BrandColors.warningBorder,
    icon: Icons.balance_rounded,
    shortAdvice: 'Evaluasi stok fisik dan pergerakan bulan ini sebelum restock.',
  );

  static const CategoryVisual beliBal = CategoryVisual(
    id: 'beli_bal',
    label: 'Beli Bal',
    color: BrandColors.beliBal,
    containerColor: BrandColors.darkAccent,
    borderColor: Color(0xFF556625),
    icon: Icons.check_circle_outline_rounded,
    shortAdvice: 'Prioritas restock tinggi berdasarkan kombinasi parameter saat ini.',
  );

  static CategoryVisual fromId(String? categoryId) {
    switch (categoryId) {
      case 'tunda_beli':
        return tundaBeli;
      case 'pertimbangkan':
        return pertimbangkan;
      case 'beli_bal':
        return beliBal;
      default:
        return pertimbangkan;
    }
  }
}

/// Format number with Indonesian decimal comma (e.g., `69,81`).
String formatIdDecimal(double value, {int decimals = 2}) {
  return value.toStringAsFixed(decimals).replaceAll('.', ',');
}

/// Format ISO-8601 timestamp into compact readable Bahasa Indonesia style.
String formatCompactTimestamp(String iso) {
  final parsed = DateTime.tryParse(iso)?.toLocal();
  if (parsed == null) return iso;
  String two(int n) => n.toString().padLeft(2, '0');
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  final month = months[parsed.month - 1];
  return '${two(parsed.day)} $month ${parsed.year}, ${two(parsed.hour)}:${two(parsed.minute)}';
}

/// Builds the Tactile Back-Room Instrument dark theme (Dir F3).
ThemeData buildRestockTheme() {
  const colorScheme = ColorScheme.dark(
    brightness: Brightness.dark,
    primary: BrandColors.primary,
    onPrimary: BrandColors.onPrimary,
    secondary: BrandColors.mutedAccent,
    onSecondary: BrandColors.onBackground,
    surface: BrandColors.surface,
    onSurface: BrandColors.onSurface,
    error: BrandColors.error,
    onError: BrandColors.background,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: BrandColors.background,
    dividerColor: BrandColors.border,
    canvasColor: BrandColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: BrandColors.background,
      foregroundColor: BrandColors.onBackground,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    textTheme: const TextTheme(
      displayLarge: TextStyle(
        fontFamily: 'Crimson Pro',
        fontFamilyFallback: ['Georgia', 'serif'],
        fontSize: 44,
        fontWeight: FontWeight.w700,
        height: 1.09,
        letterSpacing: -0.5,
        color: BrandColors.onBackground,
      ),
      displayMedium: TextStyle(
        fontFamily: 'Crimson Pro',
        fontFamilyFallback: ['Georgia', 'serif'],
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.12,
        letterSpacing: -0.25,
        color: BrandColors.onBackground,
      ),
      headlineMedium: TextStyle(
        fontFamily: 'Crimson Pro',
        fontFamilyFallback: ['Georgia', 'serif'],
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 1.2,
        letterSpacing: -0.2,
        color: BrandColors.onBackground,
      ),
      titleMedium: TextStyle(
        fontFamily: 'Commissioner',
        fontFamilyFallback: ['sans-serif'],
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: BrandColors.onBackground,
      ),
      bodyMedium: TextStyle(
        fontFamily: 'Commissioner',
        fontFamilyFallback: ['sans-serif'],
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.43,
        color: BrandColors.onBackground,
      ),
      bodySmall: TextStyle(
        fontFamily: 'Commissioner',
        fontFamilyFallback: ['sans-serif'],
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.33,
        color: BrandColors.textSecondary,
      ),
      labelLarge: TextStyle(
        fontFamily: 'Commissioner',
        fontFamilyFallback: ['sans-serif'],
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.4,
        letterSpacing: 0.1,
        color: BrandColors.onBackground,
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: BrandColors.primary,
      inactiveTrackColor: BrandColors.border,
      thumbColor: BrandColors.primary,
      overlayColor: BrandColors.primary.withValues(alpha: 0.18),
      trackHeight: 4,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 11),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 22),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: BrandColors.surfaceElevated,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: BrandColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: BrandColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: BrandColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: BrandColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: BrandColors.error, width: 1.5),
      ),
      hintStyle: const TextStyle(color: BrandColors.textSecondary, fontSize: 13),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: BrandColors.surfaceElevated,
      contentTextStyle: const TextStyle(
        color: BrandColors.onBackground,
        fontSize: 13,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: BrandColors.border),
      ),
      behavior: SnackBarBehavior.floating,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: BrandColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: BrandColors.border),
      ),
      titleTextStyle: const TextStyle(
        fontFamily: 'Crimson Pro',
        fontFamilyFallback: ['Georgia', 'serif'],
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: BrandColors.onBackground,
      ),
      contentTextStyle: const TextStyle(
        fontFamily: 'Commissioner',
        fontFamilyFallback: ['sans-serif'],
        fontSize: 14,
        height: 1.45,
        color: BrandColors.onBackground,
      ),
    ),
  );
}

/// Tabular monospace style for numeric readouts, scores, and bounds.
TextStyle monoStyle({
  double fontSize = 14,
  FontWeight fontWeight = FontWeight.w600,
  Color color = BrandColors.onBackground,
  double? letterSpacing,
}) {
  return TextStyle(
    fontFamily: 'Spline Sans Mono',
    fontFamilyFallback: const ['monospace'],
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    letterSpacing: letterSpacing,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

/// 2×2 rounded-square logo mark with top-right lime `#B5CC45` `+` tile.
class RestockLogoMark extends StatelessWidget {
  const RestockLogoMark({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) {
    final gap = size * 0.1;
    final tileSize = (size - gap) / 2;
    final radius = BorderRadius.circular(tileSize * 0.28);

    return SizedBox(
      width: size,
      height: size,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: tileSize,
                height: tileSize,
                decoration: BoxDecoration(
                  color: BrandColors.surfaceElevated,
                  borderRadius: radius,
                  border: Border.all(color: BrandColors.border, width: 0.75),
                ),
              ),
              SizedBox(width: gap),
              Container(
                width: tileSize,
                height: tileSize,
                decoration: BoxDecoration(
                  color: BrandColors.primary,
                  borderRadius: radius,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.add_rounded,
                  size: tileSize * 0.78,
                  color: BrandColors.onPrimary,
                ),
              ),
            ],
          ),
          SizedBox(height: gap),
          Row(
            children: [
              Container(
                width: tileSize,
                height: tileSize,
                decoration: BoxDecoration(
                  color: BrandColors.surfaceElevated,
                  borderRadius: radius,
                  border: Border.all(color: BrandColors.border, width: 0.75),
                ),
              ),
              SizedBox(width: gap),
              Container(
                width: tileSize,
                height: tileSize,
                decoration: BoxDecoration(
                  color: BrandColors.border,
                  borderRadius: radius,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
