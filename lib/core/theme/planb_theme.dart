import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/tokens.dart';

/// PlanB's custom [ThemeExtension] backed by generated Figma tokens.
class PlanBTheme extends ThemeExtension<PlanBTheme> {
  const PlanBTheme({required this.brightness, required this.colors});

  final Brightness brightness;
  final PlanBColorTokens colors;

  bool get isDark => brightness == Brightness.dark;

  static const PlanBTheme light = PlanBTheme(
    brightness: Brightness.light,
    colors: PlanBColorTokens.light,
  );

  static const PlanBTheme dark = PlanBTheme(
    brightness: Brightness.dark,
    colors: PlanBColorTokens.dark,
  );

  @override
  PlanBTheme copyWith({Brightness? brightness, PlanBColorTokens? colors}) {
    return PlanBTheme(
      brightness: brightness ?? this.brightness,
      colors: colors ?? this.colors,
    );
  }

  @override
  PlanBTheme lerp(covariant ThemeExtension<PlanBTheme>? other, double t) {
    if (other is! PlanBTheme) return this;
    return PlanBTheme(
      brightness: t < 0.5 ? brightness : other.brightness,
      colors: colors.lerp(other.colors, t),
    );
  }
}

/// Builds standalone `material_ui` [ThemeData] for PlanB in Light or Dark mode.
ThemeData buildPlanBThemeData(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final extension = isDark ? PlanBTheme.dark : PlanBTheme.light;
  final c = extension.colors;

  final colorScheme = ColorScheme(
    brightness: brightness,
    primary: c.surfaceBrand,
    onPrimary: c.textOnBrand,
    secondary: c.surfaceBrandSecondary,
    onSecondary: c.textOnBrand,
    tertiary: c.surfaceBrandTertiary,
    onTertiary: c.textOnBrand,
    error: c.surfaceError,
    onError: c.textOnBrand,
    surface: c.surfaceDefault,
    onSurface: c.textDefault,
    onSurfaceVariant: c.textSecondary,
    outline: c.borderTertiaryLight,
    outlineVariant: c.borderDefault,
    surfaceContainerLowest: c.surfaceDefault,
    surfaceContainerLow: c.surfaceTertiaryLight2,
    surfaceContainer: c.surfaceTertiaryLight,
    surfaceContainerHigh: c.surfaceSecondary,
    surfaceContainerHighest: c.surfaceTertiaryLight3,
  );

  final textTheme = TextTheme(
    displayLarge: PlanBTypography.h1.copyWith(color: c.textDefault),
    displayMedium: PlanBTypography.h2.copyWith(color: c.textDefault),
    displaySmall: PlanBTypography.h3.copyWith(color: c.textDefault),
    headlineLarge: PlanBTypography.h4.copyWith(color: c.textDefault),
    headlineMedium: PlanBTypography.h5.copyWith(color: c.textDefault),
    headlineSmall: PlanBTypography.h6.copyWith(color: c.textDefault),
    titleLarge: PlanBTypography.displayBold.copyWith(color: c.textDefault),
    titleMedium: PlanBTypography.displaySemiBold.copyWith(color: c.textDefault),
    titleSmall: PlanBTypography.bodySemiBold.copyWith(color: c.textDefault),
    bodyLarge: PlanBTypography.displayRegular.copyWith(color: c.textDefault),
    bodyMedium: PlanBTypography.bodyRegular.copyWith(color: c.textDefault),
    bodySmall: PlanBTypography.paragraphSmRegular.copyWith(
      color: c.textSecondary,
    ),
    labelLarge: PlanBTypography.buttonDefault.copyWith(color: c.textDefault),
    labelMedium: PlanBTypography.captionsMedium.copyWith(color: c.textDefault),
    labelSmall: PlanBTypography.captionsSmMedium.copyWith(color: c.textDefault),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: PlanBTypography.fontFamily,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: c.surfaceDefault,
    canvasColor: c.surfaceDefault,
    dividerColor: c.borderDefault,
    focusColor: c.surfaceBrand.withValues(alpha: isDark ? 0.28 : 0.16),
    hoverColor: c.textDefault.withValues(alpha: isDark ? 0.08 : 0.05),
    highlightColor: c.surfaceBrand.withValues(alpha: isDark ? 0.16 : 0.10),
    textTheme: textTheme,
    extensions: <ThemeExtension<dynamic>>[extension],
  );
}

/// Ergonomic access to [PlanBTheme] tokens on any [BuildContext].
extension PlanBThemeContext on BuildContext {
  PlanBTheme get planB {
    final ext = Theme.of(this).extension<PlanBTheme>();
    if (ext != null) return ext;
    return Theme.of(this).brightness == Brightness.dark
        ? PlanBTheme.dark
        : PlanBTheme.light;
  }

  PlanBColorTokens get planBColors => planB.colors;
}
