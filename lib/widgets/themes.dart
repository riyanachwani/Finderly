import 'package:finderly/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Light and dark themes built on the Ultraviolet & Marigold palette, with
/// Outfit for headings and Work Sans for body text (both bundled, so the app
/// looks the same offline).
class MyThemes {
  MyThemes._();

  static const headingFont = 'Outfit';
  static const bodyFont = 'WorkSans';

  static ThemeData lightTheme(BuildContext context) => _build(
        ColorScheme.fromSeed(
          seedColor: AppColors.ultraviolet,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.ultraviolet,
          onPrimary: Colors.white,
          primaryContainer: AppColors.lavender,
          onPrimaryContainer: AppColors.ultravioletDeep,
          secondary: AppColors.marigold,
          onSecondary: AppColors.ink,
          secondaryContainer: AppColors.marigoldSoft,
          onSecondaryContainer: AppColors.ink,
          surface: AppColors.paper,
          onSurface: AppColors.ink,
          onSurfaceVariant: AppColors.inkMuted,
          outlineVariant: AppColors.line,
          error: AppColors.danger,
        ),
      );

  static ThemeData darkTheme(BuildContext context) => _build(
        ColorScheme.fromSeed(
          seedColor: AppColors.ultraviolet,
          brightness: Brightness.dark,
        ).copyWith(
          primary: AppColors.lilac,
          onPrimary: AppColors.ultravioletDeep,
          primaryContainer: AppColors.ultraviolet,
          onPrimaryContainer: Colors.white,
          secondary: AppColors.marigold,
          onSecondary: AppColors.ink,
          surface: AppColors.night,
          onSurface: const Color(0xFFF1ECFA),
          surfaceContainerHighest: AppColors.nightRaised,
          outlineVariant: AppColors.nightLine,
        ),
      );

  static ThemeData _build(ColorScheme scheme) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: bodyFont,
      scaffoldBackgroundColor: scheme.surface,
    );
    final text = base.textTheme;
    TextStyle? heading(TextStyle? s) => s?.copyWith(
        fontFamily: headingFont,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        height: 1.15);
    TextStyle? body(TextStyle? s) => s?.copyWith(letterSpacing: 0.05);

    final isDark = scheme.brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.nightRaised : Colors.white;

    return base.copyWith(
      textTheme: text.copyWith(
        displaySmall: heading(text.displaySmall),
        headlineLarge: heading(text.headlineLarge),
        headlineMedium: heading(text.headlineMedium),
        headlineSmall: heading(text.headlineSmall),
        titleLarge: heading(text.titleLarge),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        bodyLarge: body(text.bodyLarge),
        bodyMedium: body(text.bodyMedium),
        bodySmall: body(text.bodySmall),
        labelLarge: body(text.labelLarge),
        labelMedium: body(text.labelMedium),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: headingFont,
          fontWeight: FontWeight.w700,
          fontSize: 22,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant),
        labelStyle: TextStyle(
            fontFamily: bodyFont,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardColor,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontFamily: headingFont,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: const TextStyle(
            fontFamily: headingFont,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardColor,
        indicatorColor:
            isDark ? AppColors.ultraviolet : AppColors.marigoldSoft,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
