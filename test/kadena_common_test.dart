import 'dart:convert';
import 'package:test/test.dart';
import 'package:dart_pact/src/kadena_common.dart';

void main() {
  group('Kadena Common Utilities', () {
    test('base64UrlEncode encodes correctly', () {
      final data = {'test': 'value', 'number': 123};
      final encoded = base64UrlEncode(data);

      expect(encoded, isA<String>());
      expect(encoded, isNot(contains('=')));
    });

    test('base64UrlEncode and decode round trip', () {
      final original = {'test': 'value', 'nested': {'key': 'val'}};
      final encoded = base64UrlEncode(original);

      final jsonStr = utf8.decode(base64Url.decode(encoded));
      final decoded = jsonDecode(jsonStr);

      expect(decoded, equals(original));
    });

    test('hashBin produces 32-byte hash', () {
      final data = 'test string';
      final hash = hashBin(data);

      expect(hash.length, equals(32));
    });

    test('hashBin produces consistent results', () {
      final data = 'test string';
      final hash1 = hashBin(data);
      final hash2 = hashBin(data);

      expect(hash1, equals(hash2));
    });

    test('hashBin produces different results for different input', () {
      final hash1 = hashBin('test1');
      final hash2 = hashBin('test2');

      expect(hash1, isNot(equals(hash2)));
    });

    test('hashStr produces 64-character hex string', () {
      final data = 'test string';
      final hash = hashStr(data);

      expect(hash.length, equals(64));
      expect(RegExp(r'^[0-9a-f]+$').hasMatch(hash), isTrue);
    });

    test('hashStr produces consistent results', () {
      final data = 'test string';
      final hash1 = hashStr(data);
      final hash2 = hashStr(data);

      expect(hash1, equals(hash2));
    });

    test('hashBin and hashStr are related', () {
      final data = 'test string';
      final binHash = hashBin(data);
      final strHash = hashStr(data);

      // Convert binary hash to hex string
      final hexFromBin = binHash.map((b) => b.toRadixString(16).padLeft(2, '0')).join('');

      expect(strHash, equals(hexFromBin));
    });

    test('handles empty string', () {
      final hash = hashStr('');
      expect(hash.length, equals(64));
    });

    test('handles unicode characters', () {
      final hash = hashStr('Hello 世界 🌍');
      expect(hash.length, equals(64));
    });
  });
}
