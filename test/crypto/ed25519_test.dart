import 'dart:typed_data';
import 'package:test/test.dart';
import 'package:dart_pact/src/kadena_keys.dart';

void main() {
  group('Ed25519 via SigningKey/VerifyKey', () {
    test('sign and verify message correctly', () {
      final key = SigningKey.create();
      final message = Uint8List.fromList([1, 2, 3, 4, 5]);

      final signature = key.sign(message);
      expect(signature.length, equals(64));

      final isValid = key.verifyKey.verify(message, signature);
      expect(isValid, isTrue);
    });

    test('rejects invalid signature', () {
      final key = SigningKey.create();
      final message = Uint8List.fromList([1, 2, 3, 4, 5]);

      final signature = key.sign(message);

      // Corrupt the signature
      signature[0] ^= 1;

      final isValid = key.verifyKey.verify(message, signature);
      expect(isValid, isFalse);
    });

    test('rejects signature for different message', () {
      final key = SigningKey.create();
      final message1 = Uint8List.fromList([1, 2, 3, 4, 5]);
      final message2 = Uint8List.fromList([1, 2, 3, 4, 6]);

      final signature = key.sign(message1);

      final isValid = key.verifyKey.verify(message2, signature);
      expect(isValid, isFalse);
    });

    test('generates deterministic signatures', () {
      final seed = Uint8List.fromList(List.generate(32, (i) => i));
      final key = SigningKey.fromSeed(seed);
      final message = Uint8List.fromList([1, 2, 3, 4, 5]);

      final sig1 = key.sign(message);
      final sig2 = key.sign(message);

      expect(sig1, equals(sig2));
    });

    test('different seeds produce different public keys', () {
      final seed1 = Uint8List.fromList(List.generate(32, (i) => i));
      final seed2 = Uint8List.fromList(List.generate(32, (i) => i + 1));
      final key1 = SigningKey.fromSeed(seed1);
      final key2 = SigningKey.fromSeed(seed2);

      expect(key1.verifyKey.toHex(), isNot(equals(key2.verifyKey.toHex())));
    });

    test('handles empty message', () {
      final key = SigningKey.create();
      final message = Uint8List(0);

      final signature = key.sign(message);
      expect(signature.length, equals(64));

      final isValid = key.verifyKey.verify(message, signature);
      expect(isValid, isTrue);
    });

    test('handles large message', () {
      final key = SigningKey.create();
      final message = Uint8List.fromList(List.generate(1000, (i) => i % 256));

      final signature = key.sign(message);
      expect(signature.length, equals(64));

      final isValid = key.verifyKey.verify(message, signature);
      expect(isValid, isTrue);
    });

    test('public key is 32 bytes', () {
      final key = SigningKey.create();

      expect(key.verifyKey.key.length, equals(32));
      expect(key.verifyKey.toHex().length, equals(64)); // hex = 2 chars per byte
    });

    test('from/to hex round trip for verify key', () {
      final key = SigningKey.create();
      final hexKey = key.verifyKey.toHex();

      final recreated = VerifyKey(hexKey);

      expect(recreated.toHex(), equals(hexKey));
    });
  });
}
