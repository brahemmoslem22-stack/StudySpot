import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colors from the Study Spot design.
class AppColors {
  static const ink = Color(0xFF13384A); // titles, selected chips
  static const blue = Color(0xFF227C9D); // main buttons, headers
  static const teal = Color(0xFF17C3B2); // success, match score
  static const sun = Color(0xFFFFCB77); // pending, "Create group"
  static const coral = Color(0xFFFE6D73); // declined, errors
  static const cream = Color(0xFFFEF9EF); // page background
  static const white = Colors.white;
  static const border = Color(0xFFF0E6D2);
  static const muted = Color(0xFF5E7480); // secondary text
  static const blueLight = Color(0xFFDDEEF3);
  static const sunLight = Color(0xFFFFF0D6);
  static const sunDark = Color(0xFF8A5A00);
  static const errorFill = Color(0xFFFFEEEE);
  static const errorText = Color(0xFFC62828);

  /// Avatar colors, picked from the name so the same person always has the same color.
  static const avatarColors = [blue, teal, sun, coral];
  static Color forName(String name) =>
      avatarColors[name.codeUnits.fold(0, (a, b) => a + b) %
          avatarColors.length];
  static Color onAvatar(Color c) =>
      (c == sun || c == teal || c == coral) ? ink : white;
}

ThemeData buildTheme() {
  final text = GoogleFonts.poppinsTextTheme().apply(
    bodyColor: AppColors.ink,
    displayColor: AppColors.ink,
  );
  final roundedField = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: AppColors.border),
  );
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.cream,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.blue,
      primary: AppColors.blue,
      secondary: AppColors.teal,
      error: AppColors.coral,
      surface: AppColors.cream,
    ),
    textTheme: text,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.cream,
      foregroundColor: AppColors.ink,
      elevation: 0,
      centerTitle: true,
      scrolledUnderElevation: 0,
      titleTextStyle: GoogleFonts.poppins(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.white,
      hintStyle: GoogleFonts.poppins(
        color: AppColors.muted.withValues(alpha: 0.8),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: roundedField,
      enabledBorder: roundedField,
      focusedBorder: roundedField.copyWith(
        borderSide: const BorderSide(color: AppColors.blue, width: 1.5),
      ),
      errorBorder: roundedField.copyWith(
        borderSide: const BorderSide(color: AppColors.coral),
      ),
      focusedErrorBorder: roundedField.copyWith(
        borderSide: const BorderSide(color: AppColors.coral, width: 1.5),
      ),
      errorStyle: GoogleFonts.poppins(
        color: AppColors.errorText,
        fontWeight: FontWeight.w500,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.blue,
        foregroundColor: AppColors.white,
        minimumSize: const Size.fromHeight(60),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: GoogleFonts.poppins(
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.ink,
        minimumSize: const Size.fromHeight(60),
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: GoogleFonts.poppins(
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.white,
      indicatorColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => GoogleFonts.poppins(
          fontSize: 13,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: s.contains(WidgetState.selected)
              ? AppColors.blue
              : AppColors.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected)
              ? AppColors.blue
              : AppColors.muted,
        ),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
