import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const background = Color(0xFFF3F6F5);
  static const surface = Color(0xFFFFFFFF);
  static const green = Color(0xFF0B6B4C);
  static const greenSoft = Color(0xFFDDEBE5);
  static const text = Color(0xFF10231D);
  static const textSecondary = Color(0xFF4F625B);
  static const onGreen = Color(0xFFFFFFFF);
  static const border = Color(0xFFDCE5E1);
  static const track = Color(0xFFDCE5E1);
  static const cellBorder = Color(0xFFB4C2BC);
  static const danger = Color(0xFFB3261E);
}

abstract final class AppRadius {
  static const tile = 20.0;
  static const plate = 14.0;
  static const control = 14.0;
}

abstract final class AppMotion {
  static const fast = Duration(milliseconds: 200);
  static const slow = Duration(milliseconds: 400);

  /// Durée nulle quand l'utilisateur demande de réduire les animations.
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

/// Largeurs à partir desquelles la disposition change.
abstract final class AppBreakpoints {
  static const sidebar = 900.0;
}

ThemeData buildTheme() {
  const scheme = ColorScheme.light(
    primary: AppColors.green,
    onPrimary: AppColors.onGreen,
    secondary: AppColors.green,
    onSecondary: AppColors.onGreen,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.textSecondary,
    outline: AppColors.border,
  );
  TextStyle style(
    double size,
    FontWeight weight, {
    Color color = AppColors.text,
    double height = 1.3,
    double spacing = 0,
  }) => TextStyle(
    fontFamily: 'Manrope',
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: spacing,
  );

  final controlShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.control),
  );
  OutlineInputBorder inputBorder(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Manrope',
    scaffoldBackgroundColor: AppColors.background,
    textTheme: TextTheme(
      displayLarge: style(48, FontWeight.w700, height: 1.05, spacing: -1.5),
      headlineMedium: style(28, FontWeight.w700, height: 1.15, spacing: -0.7),
      titleLarge: style(20, FontWeight.w700, spacing: -0.3),
      titleMedium: style(16, FontWeight.w700, height: 1.25),
      bodyLarge: style(16, FontWeight.w500),
      bodyMedium: style(14, FontWeight.w500, color: AppColors.textSecondary),
      bodySmall: style(13, FontWeight.w500, color: AppColors.textSecondary),
      labelLarge: style(15, FontWeight.w700),
      labelSmall: style(12, FontWeight.w600, color: AppColors.textSecondary),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        textStyle: style(15, FontWeight.w700),
        shape: controlShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        textStyle: style(15, FontWeight.w700),
        side: const BorderSide(color: AppColors.cellBorder),
        shape: controlShape,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        minimumSize: const Size(48, 48),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.text,
        selectedBackgroundColor: AppColors.green,
        selectedForegroundColor: AppColors.onGreen,
        textStyle: style(14, FontWeight.w700),
        side: const BorderSide(color: AppColors.border),
        shape: controlShape,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.greenSoft,
      checkmarkColor: AppColors.green,
      side: const BorderSide(color: AppColors.border),
      labelStyle: style(14, FontWeight.w600),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      shape: controlShape,
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: AppColors.surface,
      border: inputBorder(AppColors.cellBorder),
      enabledBorder: inputBorder(AppColors.cellBorder),
      focusedBorder: inputBorder(AppColors.green, width: 2),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: AppColors.surface),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.text,
      contentTextStyle: style(14, FontWeight.w600, color: Colors.white),
      actionTextColor: const Color(0xFF8FE0BF),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.background,
      showDragHandle: true,
      constraints: BoxConstraints(maxWidth: 560),
    ),
  );
}
