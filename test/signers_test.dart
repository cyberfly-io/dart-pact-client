import 'dart:typed_data';
import 'dart:io';
import 'package:test/test.dart';
import 'package:dart_pact/src/signers.dart';
import 'package:dart_pact/src/kadena_keys.dart';

void main() {
  group('KdaSigner', () {
    test('creates signer from SigningKey', () {
      final key = SigningKey.create();
      final signer = KdaSigner(key);

      expect(signer.scheme, equals('ED25519'));
      expect(signer.pubKey.length, equals(64));
      expect(signer.addr.startsWith('k:'), isTrue);
    });

    test('generates k-account address correctly', () {
      final key = SigningKey.create();
      final signer = KdaSigner(key);

      final addr = signer.addr;
      expect(addr.startsWith('k:'), isTrue);
      expect(addr.length, equals(66)); // "k:" + 64 hex chars
    });

    test('signs data correctly', () {
      final key = SigningKey.create();
      final signer = KdaSigner(key);
      final data = Uint8List.fromList([1, 2, 3, 4, 5]);

      final signature = signer.sign(data);
      expect(signature.length, equals(64));

      // Verify signature
      final isValid = key.verifyKey.verify(signature, data);
      expect(isValid, isTrue);
    });

    test('asDict returns correct structure', () {
      final key = SigningKey.create();
      final signer = KdaSigner(key);

      final dict = signer.asDict();
      expect(dict['scheme'], equals('ED25519'));
      expect(dict['pubKey'], equals(signer.pubKey));
      expect(dict['addr'], equals(signer.addr));
    });

    test('fromFile and saveToFile round trip', () {
      final key = SigningKey.create();
      final signer1 = KdaSigner(key);

      final tempFile = '${Directory.systemTemp.path}/test-key-${DateTime.now().millisecondsSinceEpoch}.yaml';

      try {
        // Save to file
        signer1.saveToFile(tempFile);
        expect(File(tempFile).existsSync(), isTrue);

        // Load from file
        final signer2 = KdaSigner.fromFile(tempFile);

        // Verify keys match
        expect(signer2.pubKey, equals(signer1.pubKey));
        expect(signer2.addr, equals(signer1.addr));

        // Verify signing produces same results
        final data = Uint8List.fromList([1, 2, 3, 4, 5]);
        final sig1 = signer1.sign(data);
        final sig2 = signer2.sign(data);
        expect(sig1, equals(sig2));
      } finally {
        // Cleanup
        if (File(tempFile).existsSync()) {
          File(tempFile).deleteSync();
        }
      }
    });

    test('fromEncryptedKey with password', () {
      final key = SigningKey.create();
      final password = 'test-password';
      final encrypted = key.toEncrypted(password);

      final signer = KdaSigner.fromEncryptedKey(encrypted, password);

      expect(signer.pubKey, equals(key.verifyKey.toHex()));
    });

    test('produces deterministic signatures', () {
      final key = SigningKey.create();
      final signer = KdaSigner(key);
      final data = Uint8List.fromList([1, 2, 3, 4, 5]);

      final sig1 = signer.sign(data);
      final sig2 = signer.sign(data);

      expect(sig1, equals(sig2));
    });

    test('different signers produce different signatures', () {
      final key1 = SigningKey.create();
      final key2 = SigningKey.create();
      final signer1 = KdaSigner(key1);
      final signer2 = KdaSigner(key2);
      final data = Uint8List.fromList([1, 2, 3, 4, 5]);

      final sig1 = signer1.sign(data);
      final sig2 = signer2.sign(data);

      expect(sig1, isNot(equals(sig2)));
    });
  });

  group('Signer Interface', () {
    test('KdaSigner implements Signer interface', () {
      final key = SigningKey.create();
      final signer = KdaSigner(key);

      expect(signer, isA<Signer>());
    });

    test('scheme is always ED25519', () {
      final key = SigningKey.create();
      final signer = KdaSigner(key);

      expect(signer.scheme, equals('ED25519'));
    });
  });
}
