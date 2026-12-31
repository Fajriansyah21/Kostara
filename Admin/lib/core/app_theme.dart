import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class KostaraColors {
  const KostaraColors._();

  // Palet utama & permukaan (sesuai mockup HTML)
  static const Color warmIvory = Color(0xFFF3EFE6);
  static const Color surfaceCard = Color(0xFFFEFCF8);
  static const Color surfaceMuted = Color(0xFFE6E2D9);

  // Palet aksen & teks
  static const Color deepOcean = Color(0xFF3A4F66);
  static const Color onSurfaceDeep = Color(0xFF1C3248);
  static const Color dustyBlue = Color.fromARGB(255, 0, 3, 6);
  static const Color onSecondary = Color(0xFF1C1C1D);
  static const Color sandyBeige = Color(0xFFD8C6A6);
  static const Color softTaupe = Color(0xFFB7B1A6);
  static const Color onSurfaceMuted = Color(0xFF605E58);

  // Error & status semantik (tone kalem selaras Warm Ivory)
  static const Color error = Color(0xFFBA1A1A);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color success = Color(0xFF2D6A4F);
  static const Color warning = Color(0xFF9A6324);
}

class KostaraRadius {
  const KostaraRadius._();

  static const double sm = 8;
  static const double base = 16;
  static const double md = 20;
  static const double lg = 24;
  static const double xl = 28;
  static const double full = 9999;
}

class KostaraSpacing {
  const KostaraSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double page = 20;
  static const double xl = 24;
  static const double section = 32;
}

class KostaraTextStyles {
  const KostaraTextStyles._();

  /// Untuk kode unit, nomor kuitansi, periode/tanggal, dan label micro FR.
  static TextStyle mono({
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w500,
    Color color = KostaraColors.onSurfaceMuted,
    double height = 16 / 12,
    double letterSpacing = 0.2,
  }) {
    return GoogleFonts.sourceCodePro(
      fontSize: fontSize,
      height: height,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }
}

class AppTheme {
  const AppTheme._();

  static ThemeData light() {
    final baseBody = ThemeData.light(useMaterial3: true).textTheme;
    final instrumentBody = baseBody.apply(
      fontFamily: GoogleFonts.instrumentSans().fontFamily,
    );

    final textTheme = instrumentBody.copyWith(
      displaySmall: GoogleFonts.plusJakartaSans(
        fontSize: 32,
        height: 36 / 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
        color: KostaraColors.deepOcean,
      ),
      headlineMedium: GoogleFonts.plusJakartaSans(
        fontSize: 26,
        height: 32 / 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: KostaraColors.onSurfaceDeep,
      ),
      titleLarge: GoogleFonts.plusJakartaSans(
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: KostaraColors.onSurfaceDeep,
      ),
      titleMedium: GoogleFonts.plusJakartaSans(
        fontSize: 18,
        height: 24 / 18,
        fontWeight: FontWeight.w600,
        color: KostaraColors.onSurfaceDeep,
      ),
      titleSmall: GoogleFonts.plusJakartaSans(
        fontSize: 15,
        height: 21 / 15,
        fontWeight: FontWeight.w700,
        color: KostaraColors.onSurfaceDeep,
      ),
      bodyLarge: GoogleFonts.instrumentSans(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w400,
        color: KostaraColors.onSurfaceDeep,
      ),
      bodyMedium: GoogleFonts.instrumentSans(
        fontSize: 14,
        height: 21 / 14,
        fontWeight: FontWeight.w400,
        color: KostaraColors.onSurfaceDeep,
      ),
      bodySmall: GoogleFonts.instrumentSans(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        color: KostaraColors.onSurfaceMuted,
      ),
      labelLarge: GoogleFonts.instrumentSans(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        color: KostaraColors.onSurfaceDeep,
      ),
      labelMedium: GoogleFonts.instrumentSans(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w600,
        color: KostaraColors.onSurfaceMuted,
      ),
      labelSmall: GoogleFonts.instrumentSans(
        fontSize: 11,
        height: 14 / 11,
        fontWeight: FontWeight.w600,
        color: KostaraColors.onSurfaceMuted,
      ),
    );

    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: KostaraColors.deepOcean,
      onPrimary: KostaraColors.warmIvory,
      secondary: KostaraColors.dustyBlue,
      onSecondary: KostaraColors.onSecondary,
      error: KostaraColors.error,
      onError: KostaraColors.onError,
      surface: KostaraColors.warmIvory,
      onSurface: KostaraColors.onSurfaceDeep,
      outline: KostaraColors.softTaupe,
      surfaceContainerLow: KostaraColors.surfaceCard,
      surfaceContainerHighest: KostaraColors.surfaceMuted,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: KostaraColors.warmIvory,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: KostaraColors.warmIvory,
        foregroundColor: KostaraColors.onSurfaceDeep,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleMedium,
      ),
      cardTheme: CardThemeData(
        color: KostaraColors.surfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KostaraRadius.lg),
          side: BorderSide(
            color: KostaraColors.softTaupe.withValues(alpha: 0.45),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: KostaraColors.softTaupe.withValues(alpha: 0.4),
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: KostaraColors.surfaceCard,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: KostaraColors.onSurfaceMuted.withValues(alpha: 0.75),
        ),
        labelStyle: textTheme.bodyMedium?.copyWith(
          color: KostaraColors.onSurfaceMuted,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: KostaraSpacing.lg,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KostaraRadius.base),
          borderSide: const BorderSide(color: KostaraColors.softTaupe),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KostaraRadius.base),
          borderSide: BorderSide(
            color: KostaraColors.softTaupe.withValues(alpha: 0.75),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KostaraRadius.base),
          borderSide: const BorderSide(
            color: KostaraColors.deepOcean,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KostaraRadius.base),
          borderSide: const BorderSide(color: KostaraColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KostaraRadius.base),
          borderSide: const BorderSide(color: KostaraColors.error, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: KostaraColors.deepOcean,
          foregroundColor: KostaraColors.warmIvory,
          disabledBackgroundColor: KostaraColors.softTaupe.withValues(
            alpha: 0.5,
          ),
          disabledForegroundColor: KostaraColors.onSurfaceMuted,
          elevation: 0,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: const StadiumBorder(),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: KostaraColors.deepOcean,
          side: const BorderSide(color: KostaraColors.softTaupe),
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: const StadiumBorder(),
          textStyle: textTheme.labelLarge,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: KostaraColors.deepOcean,
        foregroundColor: KostaraColors.warmIvory,
        elevation: 2,
        shape: const StadiumBorder(),
        extendedTextStyle: textTheme.labelLarge?.copyWith(
          color: KostaraColors.warmIvory,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: KostaraColors.onSurfaceDeep,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: KostaraColors.warmIvory,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KostaraRadius.base),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: KostaraColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KostaraRadius.lg),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: KostaraColors.surfaceCard,
        selectedColor: KostaraColors.deepOcean,
        labelStyle: textTheme.labelMedium,
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: KostaraColors.warmIvory,
        ),
        side: BorderSide(color: KostaraColors.softTaupe.withValues(alpha: 0.6)),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
    );
  }
}
