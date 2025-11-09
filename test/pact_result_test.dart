import 'package:test/test.dart';
import 'package:dart_pact/src/pact_result.dart';
import 'package:dart_pact/src/pact_errors.dart';

void main() {
  group('PactResult', () {
    test('parses successful result', () {
      final json = {
        'result': {
          'status': 'success',
          'data': {'balance': 100.5},
        },
        'reqKey': 'test-req-key',
        'txId': 123,
        'gas': 500,
      };

      final result = PactResult.fromJson(json);

      expect(result.successful, isTrue);
      expect(result.result, equals({'balance': 100.5}));
      expect(result.reqKey, equals('test-req-key'));
      expect(result.txId, equals(123));
      expect(result.gas, equals(500));
    });

    test('parses failure result', () {
      final json = {
        'result': {
          'status': 'failure',
          'error': {
            'message': 'Transaction failed',
            'type': 'TxFailure',
            'info': 'error info',
            'callStack': [],
          },
        },
        'reqKey': 'test-req-key',
        'gas': 100,
      };

      final result = PactResult.fromJson(json);

      expect(result.successful, isFalse);
      expect(result.error, isNotNull);
      expect(result.error!.type, equals(PactErrorType.txFailure));
    });

    test('parses result with events', () {
      final json = {
        'result': {
          'status': 'success',
          'data': 'result-data',
        },
        'reqKey': 'test-key',
        'gas': 100,
        'events': [
          {
            'name': 'TRANSFER',
            'params': ['alice', 'bob', 10.0],
            'module': {'name': 'coin', 'namespace': null},
          }
        ],
      };

      final result = PactResult.fromJson(json);

      expect(result.events.length, equals(1));
      expect(result.events[0].name, equals('TRANSFER'));
    });

    test('handles continuation result', () {
      final json = {
        'result': {
          'status': 'success',
          'data': null,
        },
        'reqKey': 'test-key',
        'gas': 100,
        'continuation': {
          'continuation': {},
          'executed': null,
          'pactId': 'test-pact-id',
          'step': 1,
          'stepCount': 2,
          'stepHasRollback': false,
        },
      };

      final result = PactResult.fromJson(json);

      expect(result.continuation, isNotNull);
      expect(result.continuation!.pactId, equals('test-pact-id'));
      expect(result.continuation!.step, equals(1));
    });

    test('handles metaData', () {
      final json = {
        'result': {
          'status': 'success',
          'data': 'test',
        },
        'reqKey': 'test-key',
        'gas': 100,
        'metaData': {
          'blockHash': 'hash123',
          'blockHeight': 12345,
          'blockTime': 1234567890,
        },
      };

      final result = PactResult.fromJson(json);

      expect(result.meta, isNotNull);
      expect(result.meta!.blockHeight, equals(12345));
    });

    test('extracts data field correctly', () {
      final json = {
        'result': {
          'status': 'success',
          'data': {'nested': {'value': 42}},
        },
        'reqKey': 'test-key',
        'gas': 100,
      };

      final result = PactResult.fromJson(json);

      expect(result.result, equals({'nested': {'value': 42}}));
    });

    test('handles null data', () {
      final json = {
        'result': {
          'status': 'success',
          'data': null,
        },
        'reqKey': 'test-key',
        'gas': 100,
      };

      final result = PactResult.fromJson(json);

      expect(result.result, isNull);
      expect(result.successful, isTrue);
    });
  });

  group('PactError', () {
    test('creates from error map', () {
      final errorMap = {
        'message': 'Transaction failed',
        'type': 'TxFailure',
        'info': 'Additional info',
        'callStack': [],
      };

      final error = PactError.fromJson(errorMap);

      expect(error.type, equals(PactErrorType.txFailure));
      expect(error.msg, equals('Transaction failed'));
      expect(error.info, equals('Additional info'));
    });

    test('toString includes type and message', () {
      final error = PactError(
        msg: 'Test message',
        info: 'Test info',
        type: PactErrorType.eval,
        callStack: [],
      );

      final str = error.toString();

      expect(str, contains('EvalError'));
      expect(str, contains('Test message'));
    });
  });

  group('PactErrorException', () {
    test('creates from PactError', () {
      final error = PactError(
        msg: 'Transaction failed',
        info: 'info',
        type: PactErrorType.txFailure,
        callStack: [],
      );

      final exception = error.toException();

      expect(exception, isA<PactErrorException>());
      expect(exception.toString(), contains('TxFailure'));
    });
  });

  group('Result Status Checks', () {
    test('successful returns true for success status', () {
      final json = {
        'result': {'status': 'success', 'data': 'test'},
        'reqKey': 'key',
        'gas': 100,
      };

      final result = PactResult.fromJson(json);
      expect(result.successful, isTrue);
    });

    test('successful returns false for failure status', () {
      final json = {
        'result': {
          'status': 'failure',
          'error': {
            'message': 'error',
            'type': 'TxFailure',
            'info': null,
            'callStack': [],
          },
        },
        'reqKey': 'key',
        'gas': 100,
      };

      final result = PactResult.fromJson(json);
      expect(result.successful, isFalse);
    });
  });

  group('PactEvent', () {
    test('parses event with module map', () {
      final eventJson = {
        'name': 'TRANSFER',
        'params': ['alice', 'bob', 10.0],
        'module': {'name': 'coin', 'namespace': null},
      };

      final event = PactEvent.fromJson(eventJson);

      expect(event.name, equals('TRANSFER'));
      expect(event.params.length, equals(3));
      expect(event.module, equals('coin'));
    });

    test('parses event with namespaced module', () {
      final eventJson = {
        'name': 'EVENT',
        'params': [],
        'module': {'name': 'contract', 'namespace': 'ns'},
      };

      final event = PactEvent.fromJson(eventJson);

      expect(event.module, equals('ns.contract'));
    });
  });
}
