import 'package:test/test.dart';
import 'package:dart_pact/src/kadena_exceptions.dart';

void main() {
  group('KadenaException', () {
    test('creates with message', () {
      final exception = KadenaException('Test error');

      expect(exception.message, equals('Test error'));
      expect(exception.toString(), contains('Test error'));
    });
  });

  group('KadenaChainError', () {
    test('creates with message', () {
      final error = KadenaChainError('Chain error');

      expect(error, isA<KadenaException>());
      expect(error.message, equals('Chain error'));
    });

    test('toString includes KadenaChainError', () {
      final error = KadenaChainError('Network timeout');

      expect(error.toString(), contains('KadenaChainError'));
      expect(error.toString(), contains('Network timeout'));
    });
  });

  group('DecryptionException', () {
    test('creates with message', () {
      final exception = DecryptionException('Wrong password');

      expect(exception, isA<KadenaException>());
      expect(exception.message, equals('Wrong password'));
    });

    test('toString includes DecryptionException', () {
      final exception = DecryptionException('Invalid key');

      expect(exception.toString(), contains('DecryptionException'));
      expect(exception.toString(), contains('Invalid key'));
    });
  });

  group('Exception Hierarchy', () {
    test('all custom exceptions extend KadenaException', () {
      expect(KadenaChainError('test'), isA<KadenaException>());
      expect(DecryptionException('test'), isA<KadenaException>());
    });

    test('exceptions can be caught as KadenaException', () {
      void throwError() {
        throw KadenaChainError('test error');
      }

      expect(
        () => throwError(),
        throwsA(isA<KadenaException>()),
      );
    });

    test('exceptions can be caught by specific type', () {
      void throwError() {
        throw DecryptionException('decryption failed');
      }

      expect(
        () => throwError(),
        throwsA(isA<DecryptionException>()),
      );
    });
  });
}
