import 'dart:typed_data';
import 'package:test/test.dart';
import 'package:dart_pact/src/crypto/chacha20.dart';

void main() {
  group('ChaCha20', () {
    test('encrypts and decrypts data correctly', () {
      final key = Uint8List.fromList(List.generate(32, (i) => i));
      final iv = Uint8List.fromList(List.generate(8, (i) => i));
      final plaintext = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8]);

      final encrypted = chacha20Encrypt(plaintext, key, iv: iv);
      expect(encrypted, isNot(equals(plaintext)));

      final decrypted = chacha20Encrypt(encrypted, key, iv: iv);
      expect(decrypted, equals(plaintext));
    });

    test('produces different output with different keys', () {
      final key1 = Uint8List.fromList(List.generate(32, (i) => i));
      final key2 = Uint8List.fromList(List.generate(32, (i) => i + 1));
      final iv = Uint8List.fromList(List.generate(8, (i) => 0));
      final plaintext = Uint8List.fromList([1, 2, 3, 4, 5]);

      final encrypted1 = chacha20Encrypt(plaintext, key1, iv: iv);
      final encrypted2 = chacha20Encrypt(plaintext, key2, iv: iv);

      expect(encrypted1, isNot(equals(encrypted2)));
    });

    test('produces different output with different IVs', () {
      final key = Uint8List.fromList(List.generate(32, (i) => i));
      final iv1 = Uint8List.fromList(List.generate(8, (i) => 0));
      final iv2 = Uint8List.fromList(List.generate(8, (i) => 1));
      final plaintext = Uint8List.fromList([1, 2, 3, 4, 5]);

      final encrypted1 = chacha20Encrypt(plaintext, key, iv: iv1);
      final encrypted2 = chacha20Encrypt(plaintext, key, iv: iv2);

      expect(encrypted1, isNot(equals(encrypted2)));
    });

    test('handles empty data', () {
      final key = Uint8List.fromList(List.generate(32, (i) => i));
      final iv = Uint8List.fromList(List.generate(8, (i) => 0));
      final plaintext = Uint8List(0);

      final encrypted = chacha20Encrypt(plaintext, key, iv: iv);
      expect(encrypted.length, equals(0));
    });

    test('handles large data', () {
      final key = Uint8List.fromList(List.generate(32, (i) => i));
      final iv = Uint8List.fromList(List.generate(8, (i) => 0));
      final plaintext = Uint8List.fromList(List.generate(1000, (i) => i % 256));

      final encrypted = chacha20Encrypt(plaintext, key, iv: iv);
      expect(encrypted.length, equals(plaintext.length));

      final decrypted = chacha20Encrypt(encrypted, key, iv: iv);
      expect(decrypted, equals(plaintext));
    });
  });
}
