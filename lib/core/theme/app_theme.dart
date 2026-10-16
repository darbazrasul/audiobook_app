import 'package:flutter/material.dart';

/// Folio's visual language: warm paper surfaces, ink-dark text and a rust
/// accent, with Literata (a typeface designed for long-form reading) for
/// titles.
abstract final class AppTheme {
  static const Color seed = Color(0xFF9C4F2E);
  static const String displayFont = 'Literata';

  static ThemeData light() => _build(
        ColorScheme.fromSeed(seedColor: seed).copyWith(
          surface: const Color(0xFFFBF7F2),
          surfaceContainerLowest: const Color(0xFFFFFFFF),
          surfaceContainerLow: const Color(0xFFF6F0E8),
          surfaceContainer: const Color(0xFFF1EADF),
          surfaceContainerHigh: const Color(0xFFEBE3D7),
          surfaceContainerHighest: const Color(0xFFE5DCCF),
          onSurface: const Color(0xFF231A15),
        ),
      );

  static ThemeData dark() => _build(
        ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark).copyWith(
          surface: const Color(0xFF14110F),
          surfaceContainerLowest: const Color(0xFF0F0C0B),
          surfaceContainerLow: const Color(0xFF1B1714),
          surfaceContainer: const Color(0xFF211C18),
          surfaceContainerHigh: const Color(0xFF2A241F),
          surfaceContainerHighest: const Color(0xFF342C26),
        ),
      );

  static ThemeData _build(ColorScheme scheme) {
    final base = ThemeData(colorScheme: scheme, useMaterial3: true);
    final text = base.textTheme;

    TextStyle? display(TextStyle? style, FontWeight weight) =>
        style?.copyWith(fontFamily: displayFont, fontWeight: weight, letterSpacing: -0.2);

    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      textTheme: text.copyWith(
        displaySmall: display(text.displaySmall, FontWeight.w700),
        headlineLarge: display(text.headlineLarge, FontWeight.w700),
        headlineMedium: display(text.headlineMedium, FontWeight.w700),
        headlineSmall: display(text.headlineSmall, FontWeight.w600),
        titleLarge: display(text.titleLarge, FontWeight.w600),
      ),
      splashFactory: InkSparkle.splashFactory,
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primaryContainer,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium?.copyWith(
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 4,
        activeTrackColor: scheme.primary,
        inactiveTrackColor: scheme.primary.withValues(alpha: 0.18),
        thumbColor: scheme.primary,
        overlayShape: SliderComponentShape.noOverlay,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
      ),
      chipTheme: ChipThemeData(
        side: BorderSide(color: scheme.outlineVariant),
        shape: const StadiumBorder(),
        showCheckmark: false,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        showDragHandle: true,
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
