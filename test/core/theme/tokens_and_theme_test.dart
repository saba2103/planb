import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:planb/core/theme/label_colour.dart';
import 'package:planb/core/theme/planb_theme.dart';
import 'package:planb/core/theme/theme_mode_provider.dart';
import 'package:planb/core/theme/tokens.dart';
import 'package:planb/core/widgets/hatched_fill.dart';
import 'package:planb/features/tasks/domain/task_kind.dart';

void main() {
  group('Figma tokens & generator', () {
    test('committed figma_variables.json matches generated token values', () {
      final jsonFile = File('tool/figma_variables.json');
      expect(jsonFile.existsSync(), isTrue);

      final data =
          jsonDecode(jsonFile.readAsStringSync()) as Map<String, dynamic>;
      final primitives = data['primitives'] as Map<String, dynamic>;
      final components = data['components'] as Map<String, dynamic>;

      expect(primitives['font/family/default'], PlanBTypography.fontFamily);
      expect(PlanBTypography.fontFamily, 'Montserrat');
      expect(PlanBColorTokens.light.surfaceBrand, const Color(0xFF002DFF));
      expect(PlanBColorTokens.light.semanticFixed, const Color(0xFFFA3532));
      expect(PlanBColorTokens.light.semanticFlexible, const Color(0xFFFDC633));
      expect(PlanBColorTokens.light.sectionCalendar, const Color(0xFF002DFF));
      expect(PlanBColorTokens.light.sectionTodo, const Color(0xFF37C058));
      expect(PlanBColorTokens.light.sectionTaskDump, const Color(0xFFFB8B28));
      expect(
        PlanBMetrics.buttonBorderRadius,
        (components['button/border-radius'] as num).toDouble(),
      );
      expect(PlanBMetrics.buttonBorderRadius, 8);
      expect(PlanBMetrics.taskListBorderRadius, 12);
      expect(PlanBTypography.h4.fontSize, 32);
      expect(PlanBTypography.h4.fontWeight, FontWeight.w700);
      expect(PlanBTypography.h5.fontSize, 24);
      expect(PlanBTypography.bodyRegular.fontSize, 14);
      expect(PlanBTypography.paragraphSmRegular.fontSize, 12);
      expect(PlanBTypography.captionsSmMedium.fontSize, 10);
    });

    test('dark mode textSecondary is dimmer than primary textDefault', () {
      const dark = PlanBColorTokens.dark;
      expect(
        dark.textSecondary.computeLuminance(),
        lessThan(dark.textDefault.computeLuminance()),
      );
      // Primary buttons and Charts icon stay white on brand blue in dark mode.
      expect(dark.textOnBrand, const Color(0xFFFFFFFF));
      expect(dark.iconOnBrand, const Color(0xFFFFFFFF));
    });
  });

  group('PlanBTheme & ThemeModeController', () {
    test(
      'buildPlanBThemeData attaches PlanBTheme extension for light/dark',
      () {
        final lightTheme = buildPlanBThemeData(Brightness.light);
        final darkTheme = buildPlanBThemeData(Brightness.dark);

        expect(lightTheme.brightness, Brightness.light);
        expect(darkTheme.brightness, Brightness.dark);
        expect(lightTheme.extension<PlanBTheme>()?.isDark, isFalse);
        expect(darkTheme.extension<PlanBTheme>()?.isDark, isTrue);
        expect(
          lightTheme.scaffoldBackgroundColor,
          PlanBColorTokens.light.surfaceDefault,
        );
        expect(
          darkTheme.scaffoldBackgroundColor,
          PlanBColorTokens.dark.surfaceDefault,
        );
      },
    );

    test('PlanBTheme.lerp interpolates cleanly between light and dark', () {
      final mid = PlanBTheme.light.lerp(PlanBTheme.dark, 0.5);
      expect(mid.brightness, Brightness.dark);
      expect(
        mid.colors.surfaceDefault,
        Color.lerp(
          PlanBColorTokens.light.surfaceDefault,
          PlanBColorTokens.dark.surfaceDefault,
          0.5,
        ),
      );
    });

    test('themeModeControllerProvider defaults to system and updates', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(themeModeControllerProvider), ThemeMode.system);
      container
          .read(themeModeControllerProvider.notifier)
          .setThemeMode(ThemeMode.dark);
      expect(container.read(themeModeControllerProvider), ThemeMode.dark);
      container
          .read(themeModeControllerProvider.notifier)
          .setThemeMode(ThemeMode.light);
      expect(container.read(themeModeControllerProvider), ThemeMode.light);
    });
  });

  group('LabelColour', () {
    test('all 8 palette keys round-trip via fromKey and resolve shades', () {
      expect(LabelColour.values.length, 8);
      for (final colour in LabelColour.values) {
        expect(LabelColour.fromKey(colour.key), colour);
        final light = colour.resolve(Brightness.light);
        final dark = colour.resolve(Brightness.dark);
        expect(light.a, 1);
        expect(dark.a, 1);
        expect(colour.foregroundOn(Brightness.light).a, 1);
        expect(colour.foregroundOn(Brightness.dark).a, 1);
      }
      expect(LabelColour.fromKey(null), isNull);
      expect(LabelColour.fromKey('unknown'), isNull);
      expect(
        LabelColour.resolveOrNoLabel(null, Brightness.light),
        LabelColour.noLabel(Brightness.light),
      );
      expect(
        LabelColour.resolveOrNoLabel('blue', Brightness.dark),
        LabelColour.blue.resolve(Brightness.dark),
      );
    });
  });

  group('TaskKind', () {
    test('resolves Fixed and Flexible keys and labels', () {
      expect(TaskKind.fromKey('fixed'), TaskKind.fixed);
      expect(TaskKind.fromKey('flexible'), TaskKind.flexible);
      expect(TaskKind.fromKey('other'), TaskKind.flexible);
      expect(TaskKind.fixed.label, 'Fixed');
      expect(TaskKind.flexible.label, 'Flexible');
    });
  });

  group('HatchedFillPainter', () {
    test('shouldRepaint responds to parameter changes', () {
      const a = HatchedFillPainter(
        baseColor: PlanBPrimitives.primaryNeutral50,
        hatchColor: PlanBPrimitives.primaryNeutral200,
      );
      const b = HatchedFillPainter(
        baseColor: PlanBPrimitives.primaryNeutral50,
        hatchColor: PlanBPrimitives.primaryNeutral200,
      );
      const c = HatchedFillPainter(
        baseColor: PlanBPrimitives.primaryNeutral900,
        hatchColor: PlanBPrimitives.primaryNeutral700,
      );
      expect(a.shouldRepaint(b), isFalse);
      expect(a.shouldRepaint(c), isTrue);
    });
  });
}
