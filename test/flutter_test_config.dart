import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads PlanB's bundled Montserrat static fonts and MaterialIcons so golden
/// tests render real typography and icons, and configures a small cross-OS
/// diff threshold so macOS-generated goldens remain stable on Linux CI while
/// still catching layout, colour, and typography regressions.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await _loadAppFonts();

  final currentComparator = goldenFileComparator;
  if (currentComparator is LocalFileComparator) {
    goldenFileComparator = _TolerantGoldenFileComparator(
      currentComparator.basedir.resolve('flutter_test_config.dart'),
      tolerance: 0.02,
    );
  }

  await testMain();
}

Future<void> _loadAppFonts() async {
  final fontFiles = <String>[
    'assets/fonts/montserrat/Montserrat-Regular.ttf',
    'assets/fonts/montserrat/Montserrat-Medium.ttf',
    'assets/fonts/montserrat/Montserrat-SemiBold.ttf',
    'assets/fonts/montserrat/Montserrat-Bold.ttf',
  ];

  final montserratLoader = FontLoader('Montserrat');
  for (final path in fontFiles) {
    final file = File(path);
    if (file.existsSync()) {
      final bytes = await file.readAsBytes();
      montserratLoader.addFont(
        Future<ByteData>.syncValue(ByteData.sublistView(bytes)),
      );
    }
  }
  await montserratLoader.load();

  await _loadMaterialIcons();
}

Future<void> _loadMaterialIcons() async {
  try {
    final manifestJson = await rootBundle.loadString('FontManifest.json');
    final manifest = jsonDecode(manifestJson) as List<dynamic>;
    for (final entry in manifest.cast<Map<String, dynamic>>()) {
      final family = entry['family'] as String?;
      if (family != 'MaterialIcons') continue;
      final fonts = (entry['fonts'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      final loader = FontLoader(family!);
      for (final font in fonts) {
        final asset = font['asset'] as String;
        loader.addFont(rootBundle.load(asset));
      }
      await loader.load();
      return;
    }
  } on Object {
    // Fallback if FontManifest isn't generated in a custom test harness.
  }
}

class _TolerantGoldenFileComparator extends LocalFileComparator {
  _TolerantGoldenFileComparator(super.testFile, {required this.tolerance});

  final double tolerance;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (!result.passed && result.diffPercent <= tolerance) {
      return true;
    }
    if (!result.passed) {
      final error = await generateFailureOutput(result, golden, basedir);
      throw FlutterError(error);
    }
    return result.passed;
  }
}
