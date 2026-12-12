import 'dart:ui' show Brightness;

import 'package:flutter/painting.dart';
import 'package:planb/core/theme/tokens.dart';

/// Palette keys owned by labels (stored in DB as [key], never a hex code).
///
/// Resolves to tuned shades for Light and Dark modes from [PlanBColorTokens].
enum LabelColour {
  red('red', 'Red'),
  green('green', 'Green'),
  pink('pink', 'Pink'),
  blue('blue', 'Blue'),
  yellow('yellow', 'Yellow'),
  orange('orange', 'Orange'),
  grey('grey', 'Grey'),
  light('light', 'Light');

  LabelColour(this.key, this.label);

  /// Stable database / serialization palette key (e.g. `'blue'`).
  final String key;

  /// Accessible name for colour swatch pickers and screen readers.
  final String label;

  /// Looks up a [LabelColour] by its [key], returning `null` if unset or
  /// unrecognized (representing "No label").
  static LabelColour? fromKey(String? key) {
    if (key == null || key.isEmpty) return null;
    for (final value in LabelColour.values) {
      if (value.key == key) return value;
    }
    return null;
  }

  /// Resolves this palette key to a theme-appropriate [Color].
  Color resolve(Brightness brightness) {
    final tokens = brightness == Brightness.dark
        ? PlanBColorTokens.dark
        : PlanBColorTokens.light;
    return switch (this) {
      LabelColour.red => tokens.colorsRed,
      LabelColour.green => tokens.colorsGreen,
      LabelColour.pink => tokens.colorsPink,
      LabelColour.blue => tokens.colorsBlue,
      LabelColour.yellow => tokens.colorsYellow,
      LabelColour.orange => tokens.colorsOrange,
      LabelColour.grey => tokens.colorsGrey,
      LabelColour.light => tokens.colorsLight,
    };
  }

  /// Contrasting text/icon colour when rendered on top of [resolve].
  Color foregroundOn(Brightness brightness) {
    final tokens = brightness == Brightness.dark
        ? PlanBColorTokens.dark
        : PlanBColorTokens.light;
    return switch (this) {
      LabelColour.yellow => PlanBPrimitives.primaryNeutral1000,
      LabelColour.light =>
        brightness == Brightness.dark
            ? PlanBPrimitives.primaryNeutral0
            : PlanBPrimitives.primaryNeutral1000,
      LabelColour.red ||
      LabelColour.green ||
      LabelColour.pink ||
      LabelColour.blue ||
      LabelColour.orange ||
      LabelColour.grey => tokens.textOnBrand,
    };
  }

  /// Subtle grey used when a task has no label (`label_id == null`).
  static Color noLabel(Brightness brightness) {
    return brightness == Brightness.dark
        ? PlanBColorTokens.dark.colorsLight
        : PlanBColorTokens.light.colorsLight;
  }

  /// Convenience resolver for nullable label keys.
  static Color resolveOrNoLabel(String? key, Brightness brightness) {
    final colour = fromKey(key);
    return colour?.resolve(brightness) ?? noLabel(brightness);
  }
}
