import 'dart:typed_data';
import 'package:test/test.dart';
import 'package:convert/convert.dart';
import 'package:dart_pact/src/kadena_keys.dart';
import 'package:dart_pact/src/kadena_exceptions.dart';

void main() {
  group('SigningKey', () {
    test('creates key from seed', () {
      final seed = Uint8List.fromList(List.generate(32, (i) => i));
      final key = SigningKey(seed);

      expect(key.secretKey.length, equals(32));
      expect(key.verifyKey.key.length, equals(32));
    });

    test('creates key from hex string', () {
      final hexSeed = '0102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f20';
      final key = SigningKey.fromHex(hexSeed);

      expect(key.secretKey.length, equals(32));
      expect(key.verifyKey.key.length, equals(32));
    });

    test('creates random key', () {
      final key1 = SigningKey.create();
      final key2 = SigningKey.create();

      expect(key1.secretKey, isNot(equals(key2.secretKey)));
      expect(key1.verifyKey.toHex(), isNot(equals(key2.verifyKey.toHex())));
    });

    test('signs and verifies message', () {
      final key = SigningKey.create();
      final message = Uint8List.fromList([1, 2, 3, 4, 5]);

      final signature = key.sign(message);
      expect(signature.length, equals(64));

      final isValid = key.verifyKey.verify(signature, message);
      expect(isValid, isTrue);
    });

    test('fromSecret creates key from secret and public key', () {
      final key1 = SigningKey.create();
      final secret = key1.secretKey;
      final public = key1.verifyKey.key;

      final key2 = SigningKey.fromSecret(secret, public);

      final message = Uint8List.fromList([1, 2, 3, 4, 5]);
      final sig1 = key1.sign(message);
      final sig2 = key2.sign(message);

      expect(sig1, equals(sig2));
    });

    test('encryption and decryption round trip', () {
      final key = SigningKey.create();
      final password = 'test-password';

      final encrypted = key.toEncrypted(password);
      expect(encrypted.length, greaterThan(32));

      final decrypted = SigningKey.fromEncrypted(encrypted, password);
      expect(decrypted.verifyKey.toHex(), equals(key.verifyKey.toHex()));
    });

    test('fails to decrypt with wrong password', () {
      final key = SigningKey.create();
      final encrypted = key.toEncrypted('correct-password');

      expect(
        () => SigningKey.fromEncrypted(encrypted, 'wrong-password'),
        throwsA(isA<DecryptionException>()),
      );
    });
  });

  group('VerifyKey', () {
    test('creates from bytes', () {
      final bytes = Uint8List.fromList(List.generate(32, (i) => i));
      final key = VerifyKey(bytes);

      expect(key.key, equals(bytes));
    });

    test('creates from hex string', () {
      final hexKey = '0102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f20';
      final key = VerifyKey.fromHex(hexKey);

      expect(key.toHex(), equals(hexKey));
    });

    test('exports to hex correctly', () {
      final bytes = Uint8List.fromList(List.generate(32, (i) => i));
      final key = VerifyKey(bytes);

      final hexString = key.toHex();
      expect(hexString, equals(hex.encode(bytes)));
    });

    test('verifies valid signature', () {
      final signingKey = SigningKey.create();
      final message = Uint8List.fromList([1, 2, 3, 4, 5]);
      final signature = signingKey.sign(message);

      final verifyKey = signingKey.verifyKey;
      expect(verifyKey.verify(signature, message), isTrue);
    });

    test('rejects invalid signature', () {
      final signingKey = SigningKey.create();
      final message = Uint8List.fromList([1, 2, 3, 4, 5]);
      final signature = signingKey.sign(message);

      // Corrupt signature
      signature[0] ^= 1;

      final verifyKey = signingKey.verifyKey;
      expect(verifyKey.verify(signature, message), isFalse);
    });
  });

  group('Key Encryption', () {
    test('decryptKey with password works', () {
      final key = SigningKey.create();
      final password = 'test-password';
      final encrypted = key.toEncrypted(password);

      final decrypted = decryptKey(password, encrypted);
      expect(decrypted.length, equals(32));
    });

    test('decryptKey without password uses empty string', () {
      final key = SigningKey.create();
      final encrypted = key.toEncrypted('');

      final decrypted = decryptKey(null, encrypted);
      expect(decrypted.length, equals(32));
    });

    test('PBKDF2 produces consistent results', () {
      final key = SigningKey.create();
      final password = 'test-password';

      final encrypted1 = key.toEncrypted(password);
      final encrypted2 = key.toEncrypted(password);

      // Different salt/IV should produce different encrypted output
      expect(encrypted1, isNot(equals(encrypted2)));

      // But both should decrypt to same key
      final decrypted1 = SigningKey.fromEncrypted(encrypted1, password);
      final decrypted2 = SigningKey.fromEncrypted(encrypted2, password);

      expect(decrypted1.verifyKey.toHex(), equals(decrypted2.verifyKey.toHex()));
    });
  });
}
