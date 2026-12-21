import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// P14a: research-backed copy only. These Grade D claims must never appear in
/// app code or strings (D07, R5 research notes).
const List<String> bannedPhrases = <String>[
  'zeigarnik',
  'willpower',
  'open loops',
  'achieve more',
  'ego depletion',
  'ego-depletion',
];

void main() {
  test('banned research claims appear nowhere in lib/', () {
    final offenders = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final file in files) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final lower = lines[i].toLowerCase();
        for (final phrase in bannedPhrases) {
          if (lower.contains(phrase)) {
            offenders.add('${file.path}:${i + 1} "$phrase"');
          }
        }
      }
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
