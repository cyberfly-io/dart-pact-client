import 'package:test/test.dart';
import 'package:dart_pact/dart_pact.dart';
import 'dart:typed_data';

void main() {
  group('Kadena Common Tests', () {
    test('b64Encode should encode correctly', () {
      final data = Uint8List.fromList([72, 101, 108, 108, 111]);
      final encoded = b64Encode(data);
      expect(encoded, isNotEmpty);
      expect(encoded.contains('='), isFalse);
    });

    test('b64Decode should decode correctly', () {
      final encoded = 'SGVsbG8';
      final decoded = b64Decode(encoded);
      expect(decoded, isNotEmpty);
    });

    test('kHash should produce 32-byte hash', () {
      final data = Uint8List.fromList([1, 2, 3, 4, 5]);
      final hash = kHash(data);
      expect(hash.length, equals(32));
    });
  });

  group('Key Management Tests', () {
    test('SigningKey.create should create valid key', () {
      final key = SigningKey.create();
      expect(key.verifyKey, isNotNull);
      expect(key.verifyKey.key.length, equals(32));
    });

    test('Signature should verify correctly', () {
      final key = SigningKey.create();
      final message = Uint8List.fromList([1, 2, 3, 4, 5]);
      final signature = key.sign(message);
      
      expect(signature.length, equals(64));
      expect(key.verifyKey.verify(message, signature), isTrue);
    });

    test('KdaSigner should have valid k-account', () {
      final signer = KdaSigner.create();
      expect(signer.kAccount.startsWith('k:'), isTrue);
      expect(signer.kAccount.length, equals(66)); // 'k:' + 64 hex chars
    });
  });

  group('Pact Command Tests', () {
    test('PactCommand should create valid command', () {
      final cmd = PactCommand.create(
        pactCode: '(+ 1 2)',
        chain: 0,
        networkId: 'testnet04',
      );
      
      expect(cmd.isValid(), isTrue);
      expect(cmd.networkId, equals('testnet04'));
      expect(cmd.meta.chainId, equals('0'));
    });

    test('PactCommand should generate valid JSON', () {
      final cmd = PactCommand.create(
        pactCode: '(+ 1 2)',
        chain: 0,
        networkId: 'testnet04',
      );
      
      final json = cmd.json;
      expect(json, isNotEmpty);
      expect(json, contains('hash'));
      expect(json, contains('sigs'));
      expect(json, contains('cmd'));
    });

    test('SignerCapability should serialize correctly', () {
      final cap = SignerCapability('coin.TRANSFER', ['sender', 'receiver', 1.0]);
      final dict = cap.asDict();
      
      expect(dict['name'], equals('coin.TRANSFER'));
      expect(dict['args'], hasLength(3));
    });
  });

  group('Pact Errors Tests', () {
    test('PactErrorType should parse correctly', () {
      final type = PactErrorType.fromString('EvalError');
      expect(type, equals(PactErrorType.eval));
    });

    test('PactError should create exception', () {
      final error = PactError(
        msg: 'Test error',
        info: null,
        type: PactErrorType.eval,
        callStack: [],
      );
      
      final exception = error.toException();
      expect(exception, isA<EvalErrorException>());
    });
  });

  group('Exception Tests', () {
    test('KadenaChainError should have message', () {
      final error = KadenaChainError('Test error');
      expect(error.message, equals('Test error'));
    });

    test('KadenaTimeoutError should extend KadenaChainError', () {
      final error = KadenaTimeoutError();
      expect(error, isA<KadenaChainError>());
    });
  });
}
