import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tokens oficiales de color del sistema de diseño "Andino Nocturno" para ¡Baja!
abstract final class BajaColors {
  static const Color negroCarbon = Color(0xFF121318);
  static const Color mapaFondo = Color(0xFF171923);
  static const Color grafito = Color(0xFF1D1F27);
  static const Color dockOscuro = Color(0xFF0B0C10);
  static const Color ledNegro = Color(0xFF090A0D);

  static const Color fucsiaChicha = Color(0xFFFF2A85);
  static const Color fucsiaOscuro = Color(0xFFBA005C);
  static const Color amarilloSol = Color(0xFFFFD000);
  static const Color cianElectrico = Color(0xFF22D3EE);
  static const Color azulCobalto = Color(0xFF2563EB);

  static const Color blanco = Color(0xFFFFFFFF);
  static const Color grisPlata = Color(0xFF94A3B8);
  static const Color bordeSutil = Color(0x1AFFFFFF);
  static const Color bordeHover = Color(0x40FFFFFF);
  static const Color outline = Color(0xFF334155);

  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
}

abstract final class BajaRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double card = 20;
  static const double sheet = 28;
  static const double full = 9999;
}

abstract final class BajaSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double pageMargin = 16;
}

abstract final class BajaDurations {
  static const Duration stateChange = Duration(milliseconds: 120);
  static const Duration surfaceEnter = Duration(milliseconds: 220);
}

abstract final class BajaTextStyles {
  static const String _headlineFamily = 'Plus Jakarta Sans';
  static const String _bodyFamily = 'Inter';
  static const List<String> _fallback = ['Roboto', 'sans-serif'];

  static const List<FontFeature> tabularFeatures = [
    FontFeature.tabularFigures(),
  ];

  static const TextStyle headlineLg = TextStyle(
    fontFamily: _headlineFamily,
    fontFamilyFallback: _fallback,
    fontSize: 28,
    height: 34 / 28,
    letterSpacing: -0.5,
    fontWeight: FontWeight.w700,
    color: BajaColors.blanco,
  );

  static const TextStyle headlineMd = TextStyle(
    fontFamily: _headlineFamily,
    fontFamilyFallback: _fallback,
    fontSize: 20,
    height: 26 / 20,
    letterSpacing: -0.25,
    fontWeight: FontWeight.w700,
    color: BajaColors.blanco,
  );

  static const TextStyle titleMd = TextStyle(
    fontFamily: _headlineFamily,
    fontFamilyFallback: _fallback,
    fontSize: 16,
    height: 22 / 16,
    letterSpacing: 0,
    fontWeight: FontWeight.w700,
    color: BajaColors.blanco,
  );

  static const TextStyle bodyMd = TextStyle(
    fontFamily: _bodyFamily,
    fontFamilyFallback: _fallback,
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0,
    fontWeight: FontWeight.w400,
    color: BajaColors.blanco,
  );

  static const TextStyle bodySm = TextStyle(
    fontFamily: _bodyFamily,
    fontFamilyFallback: _fallback,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.2,
    fontWeight: FontWeight.w500,
    color: BajaColors.grisPlata,
  );

  static const TextStyle labelLg = TextStyle(
    fontFamily: _headlineFamily,
    fontFamilyFallback: _fallback,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.1,
    fontWeight: FontWeight.w600,
    color: BajaColors.blanco,
  );

  static const TextStyle labelSm = TextStyle(
    fontFamily: _headlineFamily,
    fontFamilyFallback: _fallback,
    fontSize: 12,
    height: 14 / 12,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: BajaColors.blanco,
  );
}

abstract final class BajaTheme {
  static ThemeData get darkTheme {
    const colorScheme = ColorScheme.dark(
      surface: BajaColors.negroCarbon,
      onSurface: BajaColors.blanco,
      surfaceContainerHighest: BajaColors.grafito,
      surfaceContainerLow: BajaColors.mapaFondo,
      surfaceContainerLowest: BajaColors.dockOscuro,
      onSurfaceVariant: BajaColors.grisPlata,
      primary: BajaColors.fucsiaChicha,
      onPrimary: BajaColors.blanco,
      secondary: BajaColors.amarilloSol,
      onSecondary: BajaColors.negroCarbon,
      tertiary: BajaColors.cianElectrico,
      onTertiary: BajaColors.negroCarbon,
      outline: BajaColors.outline,
      error: BajaColors.error,
      onError: BajaColors.blanco,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: BajaColors.negroCarbon,
      canvasColor: BajaColors.negroCarbon,
      dividerColor: BajaColors.bordeSutil,
      textTheme: TextTheme(
        headlineLarge: GoogleFonts.plusJakartaSans(
          textStyle: BajaTextStyles.headlineLg,
        ),
        headlineMedium: GoogleFonts.plusJakartaSans(
          textStyle: BajaTextStyles.headlineMd,
        ),
        titleMedium: GoogleFonts.plusJakartaSans(
          textStyle: BajaTextStyles.titleMd,
        ),
        bodyMedium: GoogleFonts.inter(
          textStyle: BajaTextStyles.bodyMd,
        ),
        bodySmall: GoogleFonts.inter(
          textStyle: BajaTextStyles.bodySm,
        ),
        labelLarge: GoogleFonts.plusJakartaSans(
          textStyle: BajaTextStyles.labelLg,
        ),
        labelSmall: GoogleFonts.plusJakartaSans(
          textStyle: BajaTextStyles.labelSm,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: BajaColors.negroCarbon,
        foregroundColor: BajaColors.blanco,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: BajaColors.negroCarbon,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(BajaRadius.sheet),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: BajaColors.grafito,
        contentTextStyle: BajaTextStyles.bodyMd,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BajaRadius.lg),
          side: const BorderSide(color: BajaColors.bordeSutil),
        ),
      ),
    );
  }
}
