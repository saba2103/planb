import 'dart:convert';
import 'dart:io';

/// Generates `lib/core/theme/tokens.dart` from `tool/figma_variables.json`.
///
/// Run from the repository root:
/// ```sh
/// fvm dart run tool/generate_tokens.dart
/// ```
/// Pass `--check` to exit with a non-zero code if `tokens.dart` is out of date.
void main(List<String> args) {
  final checkOnly = args.contains('--check');
  final inputFile = File('tool/figma_variables.json');
  final outputFile = File('lib/core/theme/tokens.dart');

  if (!inputFile.existsSync()) {
    stderr.writeln('Error: ${inputFile.path} not found.');
    exitCode = 1;
    return;
  }

  final raw = jsonDecode(inputFile.readAsStringSync()) as Map<String, dynamic>;
  final generated = _formatDart(generateTokensSource(raw));

  if (checkOnly) {
    if (!outputFile.existsSync()) {
      stderr.writeln('Error: ${outputFile.path} does not exist.');
      exitCode = 1;
      return;
    }
    final existing = outputFile.readAsStringSync();
    if (existing != generated) {
      stderr.writeln(
        'Error: ${outputFile.path} is out of date with ${inputFile.path}. '
        'Run `fvm dart run tool/generate_tokens.dart`.',
      );
      exitCode = 1;
      return;
    }
    stdout.writeln('${outputFile.path} is up to date.');
    return;
  }

  outputFile.parent.createSync(recursive: true);
  outputFile.writeAsStringSync(generated);
  stdout.writeln('Generated ${outputFile.path} from ${inputFile.path}.');
}

String _formatDart(String source) {
  final tmp = File('${Directory.systemTemp.path}/planb_tokens_$pid.dart');
  try {
    tmp.writeAsStringSync(source);
    final result = Process.runSync(Platform.resolvedExecutable, [
      'format',
      tmp.path,
    ]);
    if (result.exitCode != 0) {
      return source;
    }
    return tmp.readAsStringSync();
  } finally {
    if (tmp.existsSync()) {
      tmp.deleteSync();
    }
  }
}

String generateTokensSource(Map<String, dynamic> data) {
  final primitives = (data['primitives'] as Map<String, dynamic>).map(
    MapEntry.new,
  );
  final semantics = data['semantics'] as Map<String, dynamic>;
  final lightSemantics = semantics['light'] as Map<String, dynamic>;
  final darkSemantics = semantics['dark'] as Map<String, dynamic>;
  final components = data['components'] as Map<String, dynamic>;
  final textStyles = (data['textStyles'] as List<dynamic>)
      .cast<Map<String, dynamic>>();

  final fontFamily = primitives['font/family/default'] as String;
  final buffer = StringBuffer()
    ..writeln('// GENERATED CODE - DO NOT MODIFY BY HAND.')
    ..writeln(
      '// Source: tool/figma_variables.json (via tool/generate_tokens.dart)',
    )
    ..writeln()
    ..writeln("import 'package:flutter/painting.dart';")
    ..writeln()
    ..writeln('/// Raw Figma primitive tokens.')
    ..writeln('abstract final class PlanBPrimitives {')
    ..writeln("  static const String fontFamily = '$fontFamily';");

  final colorPrimitives =
      primitives.entries
          .where((e) => e.key.startsWith('color/') && e.value is String)
          .toList()
        ..sort((a, b) => a.key.compareTo(b.key));
  for (final entry in colorPrimitives) {
    final name = _camelFromPath(entry.key.replaceFirst('color/', ''));
    final colorLit = _hexToColorLiteral(entry.value as String);
    buffer.writeln('  static const Color $name = $colorLit;');
  }

  buffer.writeln();
  final spacingPrimitives =
      primitives.entries
          .where((e) => e.key.startsWith('values/spacing/'))
          .toList()
        ..sort(
          (a, b) => _trailingNumber(a.key).compareTo(_trailingNumber(b.key)),
        );
  for (final entry in spacingPrimitives) {
    final name = _camelFromPath(entry.key.replaceFirst('values/spacing/', ''));
    final numLit = _formatDouble(entry.value as num);
    buffer.writeln('  static const double $name = $numLit;');
  }

  buffer.writeln();
  final borderPrimitives =
      primitives.entries
          .where((e) => e.key.startsWith('values/border/'))
          .toList()
        ..sort(
          (a, b) => _trailingNumber(a.key).compareTo(_trailingNumber(b.key)),
        );
  for (final entry in borderPrimitives) {
    final name = _camelFromPath(entry.key.replaceFirst('values/border/', ''));
    final numLit = _formatDouble(entry.value as num);
    buffer.writeln('  static const double $name = $numLit;');
  }

  buffer.writeln();
  final sizePrimitives =
      primitives.entries.where((e) => e.key.startsWith('values/size/')).toList()
        ..sort(
          (a, b) => _trailingNumber(a.key).compareTo(_trailingNumber(b.key)),
        );
  for (final entry in sizePrimitives) {
    final name = _camelFromPath(entry.key.replaceFirst('values/size/', ''));
    final numLit = _formatDouble(entry.value as num);
    buffer.writeln('  static const double $name = $numLit;');
  }
  buffer
    ..writeln('}')
    ..writeln();

  final semanticKeys = lightSemantics.keys.toList()..sort();
  final semanticFields = <String, String>{
    for (final key in semanticKeys) key: _camelFromPath(key),
  };

  buffer
    ..writeln('/// Semantic colour tokens resolved for Light and Dark modes.')
    ..writeln('class PlanBColorTokens {')
    ..writeln('  const PlanBColorTokens({');
  for (final field in semanticFields.values) {
    buffer.writeln('    required this.$field,');
  }
  buffer
    ..writeln('  });')
    ..writeln();

  for (final field in semanticFields.values) {
    buffer.writeln('  final Color $field;');
  }

  buffer
    ..writeln()
    ..writeln('  static const PlanBColorTokens light = PlanBColorTokens(');
  for (final key in semanticKeys) {
    final field = semanticFields[key]!;
    final colorLit = _hexToColorLiteral(lightSemantics[key] as String);
    buffer.writeln('    $field: $colorLit,');
  }
  buffer
    ..writeln('  );')
    ..writeln()
    ..writeln('  static const PlanBColorTokens dark = PlanBColorTokens(');
  for (final key in semanticKeys) {
    final field = semanticFields[key]!;
    final colorLit = _hexToColorLiteral(darkSemantics[key] as String);
    buffer.writeln('    $field: $colorLit,');
  }
  buffer
    ..writeln('  );')
    ..writeln()
    ..writeln('  PlanBColorTokens lerp(PlanBColorTokens other, double t) {')
    ..writeln('    return PlanBColorTokens(');
  for (final field in semanticFields.values) {
    buffer.writeln(
      '      $field: Color.lerp($field, other.$field, t) ?? $field,',
    );
  }
  buffer
    ..writeln('    );')
    ..writeln('  }')
    ..writeln('}')
    ..writeln();

  final componentKeys = components.keys.toList()..sort();
  buffer
    ..writeln(
      '/// Component geometry, spacing, padding, and breakpoint tokens.',
    )
    ..writeln('abstract final class PlanBMetrics {');
  for (final key in componentKeys) {
    final name = _camelFromPath(key);
    final numLit = _formatDouble(components[key] as num);
    buffer.writeln('  static const double $name = $numLit;');
  }
  buffer
    ..writeln('}')
    ..writeln()
    ..writeln('/// Montserrat text style scale from Figma local text styles.')
    ..writeln('abstract final class PlanBTypography {')
    ..writeln("  static const String fontFamily = '$fontFamily';")
    ..writeln();
  for (final style in textStyles) {
    final name = style['name'] as String;
    final family = style['fontFamily'] as String;
    final weight = _fontWeightLiteral(style['fontWeight'] as int);
    final size = _formatDouble(style['fontSize'] as num);
    final height = _formatDouble(style['height'] as num);
    final letterSpacing = _formatDouble(style['letterSpacing'] as num);
    buffer
      ..writeln('  static const TextStyle $name = TextStyle(')
      ..writeln("    fontFamily: '$family',")
      ..writeln('    fontWeight: $weight,')
      ..writeln('    fontSize: $size,')
      ..writeln('    height: $height,')
      ..writeln('    letterSpacing: $letterSpacing,')
      ..writeln('  );')
      ..writeln();
  }
  buffer.writeln('}');

  return buffer.toString();
}

String _hexToColorLiteral(String hex) {
  final clean = hex.replaceFirst('#', '').toUpperCase();
  final argb = clean.length == 6 ? 'FF$clean' : clean;
  return 'Color(0x$argb)';
}

String _camelFromPath(String input) {
  final parts = input
      .split(RegExp(r'[/\-_\s]+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '';
  final first = parts.first.toLowerCase();
  final rest = parts.skip(1).map((p) {
    if (p.isEmpty) return '';
    return p[0].toUpperCase() + p.substring(1).toLowerCase();
  });
  return '$first${rest.join()}';
}

int _trailingNumber(String input) {
  final match = RegExp(r'(\d+)$').firstMatch(input);
  return match == null ? 0 : int.parse(match.group(1)!);
}

String _formatDouble(num value) {
  final d = value.toDouble();
  if (d == d.roundToDouble()) {
    return d.toInt().toString();
  }
  return d.toString();
}

String _fontWeightLiteral(int weight) {
  return switch (weight) {
    100 => 'FontWeight.w100',
    200 => 'FontWeight.w200',
    300 => 'FontWeight.w300',
    400 => 'FontWeight.w400',
    500 => 'FontWeight.w500',
    600 => 'FontWeight.w600',
    700 => 'FontWeight.w700',
    800 => 'FontWeight.w800',
    900 => 'FontWeight.w900',
    _ => 'FontWeight.w400',
  };
}
