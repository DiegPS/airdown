import 'package:flutter/material.dart';

@immutable
class AirDownPalette {
  final Color bgObsidian;
  final Color bgSurface;
  final Color cardDark;
  final Color cardDarkElevated;
  final Color cardHover;
  final Color borderSubtle;
  final Color borderMedium;
  final Color borderHighlight;
  final Color accentTeal;
  final Color accentTealDark;
  final Color accentTealSubtle;
  final Color accentBlue;
  final Color accentPurple;
  final Color accentWarning;
  final Color accentError;
  final Color accentSuccess;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  const AirDownPalette({
    required this.bgObsidian,
    required this.bgSurface,
    required this.cardDark,
    required this.cardDarkElevated,
    required this.cardHover,
    required this.borderSubtle,
    required this.borderMedium,
    required this.borderHighlight,
    required this.accentTeal,
    required this.accentTealDark,
    required this.accentTealSubtle,
    required this.accentBlue,
    required this.accentPurple,
    required this.accentWarning,
    required this.accentError,
    required this.accentSuccess,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
  });
}

class AirDownTheme {
  static const darkPalette = AirDownPalette(
    bgObsidian: Color(0xFF0C0E12),
    bgSurface: Color(0xFF12151B),
    cardDark: Color(0xFF171B23),
    cardDarkElevated: Color(0xFF1E232E),
    cardHover: Color(0xFF262C3A),
    borderSubtle: Color(0xFF232834),
    borderMedium: Color(0xFF2E3545),
    borderHighlight: Color(0xFF3C455A),
    accentTeal: Color(0xFF00D2B4),
    accentTealDark: Color(0xFF008975),
    accentTealSubtle: Color(0x1A00D2B4),
    accentBlue: Color(0xFF388BFD),
    accentPurple: Color(0xFFA371F7),
    accentWarning: Color(0xFFF59E0B),
    accentError: Color(0xFFF85149),
    accentSuccess: Color(0xFF2EA043),
    textPrimary: Color(0xFFF0F6FC),
    textSecondary: Color(0xFF8B949E),
    textMuted: Color(0xFF7D8590),
  );

  static const lightPalette = AirDownPalette(
    bgObsidian: Color(0xFFF4F7F9),
    bgSurface: Color(0xFFFFFFFF),
    cardDark: Color(0xFFFFFFFF),
    cardDarkElevated: Color(0xFFEDF2F5),
    cardHover: Color(0xFFE4EBEF),
    borderSubtle: Color(0xFFDCE4E9),
    borderMedium: Color(0xFFC4D0D8),
    borderHighlight: Color(0xFF9DADB8),
    accentTeal: Color(0xFF007A68),
    accentTealDark: Color(0xFF006D5D),
    accentTealSubtle: Color(0x1F008F7A),
    accentBlue: Color(0xFF1769C2),
    accentPurple: Color(0xFF7048B5),
    accentWarning: Color(0xFFB86A00),
    accentError: Color(0xFFC9362E),
    accentSuccess: Color(0xFF208237),
    textPrimary: Color(0xFF17212B),
    textSecondary: Color(0xFF526170),
    textMuted: Color(0xFF687887),
  );

  static AirDownPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.light
        ? lightPalette
        : darkPalette;
  }

  static TextStyle monoStyle(
    BuildContext context, {
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: 'JetBrains Mono',
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? of(context).textPrimary,
      letterSpacing: letterSpacing ?? -0.2,
    );
  }

  static ThemeData get darkTheme =>
      _buildTheme(brightness: Brightness.dark, palette: darkPalette);

  static ThemeData get lightTheme =>
      _buildTheme(brightness: Brightness.light, palette: lightPalette);

  static ThemeData _buildTheme({
    required Brightness brightness,
    required AirDownPalette palette,
  }) {
    final baseTheme = brightness == Brightness.dark
        ? ThemeData.dark()
        : ThemeData.light();
    final baseTextTheme = baseTheme.textTheme.apply(
      fontFamily: 'Plus Jakarta Sans',
    );
    final colorScheme = ColorScheme.fromSeed(
      seedColor: palette.accentTeal,
      brightness: brightness,
      primary: palette.accentTeal,
      secondary: palette.accentBlue,
      surface: palette.bgSurface,
      error: palette.accentError,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: palette.bgObsidian,
      focusColor: palette.accentTeal.withAlpha(30),
      hoverColor: palette.cardHover,
      highlightColor: Colors.transparent,
      colorScheme: colorScheme.copyWith(
        onPrimary: brightness == Brightness.dark
            ? const Color(0xFF051714)
            : Colors.white,
        onSurface: palette.textPrimary,
      ),
      dividerColor: palette.borderSubtle,
      textTheme: baseTextTheme.copyWith(
        displayLarge: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          color: palette.textPrimary,
          fontWeight: FontWeight.w800,
        ),
        displayMedium: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          color: palette.textPrimary,
          fontWeight: FontWeight.w800,
        ),
        displaySmall: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          color: palette.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        headlineLarge: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          color: palette.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        headlineMedium: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          color: palette.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        headlineSmall: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          color: palette.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        titleLarge: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          color: palette.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          color: palette.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        titleSmall: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          color: palette.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          color: palette.textPrimary,
          fontWeight: FontWeight.w400,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          color: palette.textSecondary,
          fontWeight: FontWeight.w400,
        ),
        bodySmall: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          color: palette.textMuted,
          fontWeight: FontWeight.w400,
        ),
        labelLarge: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          color: palette.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.cardDark,
        elevation: brightness == Brightness.light ? 1 : 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: palette.borderSubtle),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.cardDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: palette.borderSubtle, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: palette.borderSubtle, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: palette.accentTeal, width: 1.5),
        ),
        hintStyle: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          color: palette.textMuted,
          fontSize: 13,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.accentTeal,
          foregroundColor: brightness == Brightness.dark
              ? const Color(0xFF051714)
              : Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.textPrimary,
          minimumSize: const Size(0, 40),
          side: BorderSide(color: palette.borderMedium),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
          foregroundColor: WidgetStatePropertyAll(palette.textSecondary),
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.focused) ||
                states.contains(WidgetState.hovered)) {
              return palette.accentTeal.withAlpha(22);
            }
            return null;
          }),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size.square(40)),
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.focused) ||
                states.contains(WidgetState.hovered)) {
              return palette.accentTeal.withAlpha(22);
            }
            return null;
          }),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: palette.borderMedium),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: palette.textPrimary,
        ),
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(palette.cardDarkElevated),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(color: palette.borderMedium),
            ),
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: palette.accentTeal,
        inactiveTrackColor: palette.cardDarkElevated,
        activeTickMarkColor: Colors.white,
        inactiveTickMarkColor: palette.borderHighlight,
        thumbColor: brightness == Brightness.light
            ? palette.accentTeal
            : Colors.white,
        overlayColor: palette.accentTeal.withAlpha(40),
        tickMarkShape: const RoundSliderTickMarkShape(tickMarkRadius: 2),
      ),
    );
  }
}
