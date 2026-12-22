import 'package:flutter_test/flutter_test.dart';
import 'package:planb/features/auth/data/auth_repository.dart';

void main() {
  group('hashNonce', () {
    test('returns the SHA-256 hex digest', () {
      expect(
        hashNonce('abc'),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
    });

    test('differs from the raw nonce and is 64 hex characters', () {
      const raw = 'planb-raw-nonce';
      final hashed = hashNonce(raw);
      expect(hashed, isNot(raw));
      expect(hashed, matches(RegExp(r'^[0-9a-f]{64}$')));
    });
  });
}
