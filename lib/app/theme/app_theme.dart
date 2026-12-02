import 'package:material_ui/material_ui.dart';

/// LocalMind brand palette.
///
/// The workspace is white; blue is reserved for primary actions and the
/// selected navigation item; the pastels mark status, sparingly.
abstract final class AppColors {
  static const primary = Color(0xFF02569B);
  static const lightBlue = Color(0xFFCCEEFD);
  static const green = Color(0xFFCDE9CE);
  static const yellow = Color(0xFFFFEAA9);
  static const coral = Color(0xFFFFD6C9);

  static const background = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFF0B0D12);

  // Neutrals derived from the primary text colour.
  static const textSecondary = Color(0xFF5A606B);
  static const border = Color(0xFFE6E8EC);
  static const surfaceMuted = Color(0xFFF5F7F9);
  static const sidebar = background;

  // Text on the pastel backgrounds, dark enough for 4.5:1 contrast.
  static const onLightBlue = primary;
  static const onGreen = Color(0xFF1D5C27);
  static const onYellow = Color(0xFF6B4E00);
  static const onCoral = Color(0xFF8A2D12);

  static const error = Color(0xFFB42318);

  /// "Red Horizon", used for the sidebar's header band.
  static const redHorizon = LinearGradient(
    colors: [
      Color(0xFF0C0B0C),
      Color(0xFF7A2621),
      Color(0xFFD7585E),
      Color(0xFFEEB0BD),
      Color(0xFFC2C6CD),
    ],
    stops: [0, 0.25, 0.5, 0.75, 1],
  );
}

abstract final class AppTheme {
  static const radius = 10.0;
  static const fontFamily = 'LocalMindSans';

  static ThemeData light() {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.primary,
          onPrimary: Colors.white,
          primaryContainer: AppColors.lightBlue,
          onPrimaryContainer: AppColors.onLightBlue,
          secondaryContainer: AppColors.lightBlue,
          onSecondaryContainer: AppColors.onLightBlue,
          surface: AppColors.background,
          onSurface: AppColors.textPrimary,
          onSurfaceVariant: AppColors.textSecondary,
          surfaceContainerHighest: AppColors.surfaceMuted,
          outline: AppColors.border,
          outlineVariant: AppColors.border,
          error: AppColors.error,
          errorContainer: AppColors.coral,
          onErrorContainer: AppColors.onCoral,
        );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: fontFamily,
    );
    final textTheme = base.textTheme.apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    );

    return base.copyWith(
      textTheme: textTheme,
      scaffoldBackgroundColor: AppColors.background,
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: AppColors.background,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: shape.copyWith(side: const BorderSide(color: AppColors.border)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: shape,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          shape: shape,
          side: const BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          shape: shape,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.background,
        side: const BorderSide(color: AppColors.border),
        shape: shape,
        labelStyle: textTheme.labelMedium,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: shape,
        dense: true,
        iconColor: AppColors.textSecondary,
        textColor: AppColors.textPrimary,
        selectedColor: AppColors.primary,
        selectedTileColor: AppColors.lightBlue,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.lightBlue,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimary,
        shape: shape,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius * 1.6),
        ),
      ),
      tooltipTheme: const TooltipThemeData(
        waitDuration: Duration(milliseconds: 400),
      ),
    );
  }
}
