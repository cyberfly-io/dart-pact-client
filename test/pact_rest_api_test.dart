import 'dart:convert';
import 'dart:typed_data';
import 'package:test/test.dart';
import 'package:dart_pact/src/pact_rest_api.dart';
import 'package:dart_pact/src/signers.dart';
import 'package:dart_pact/src/kadena_keys.dart';

void main() {
  group('PactCommand', () {
    test('creates command with minimal parameters', () {
      final cmd = PactCommand();

      expect(cmd.nonce, isNotEmpty);
      expect(cmd.meta, isA<PactPublicMeta>());
      expect(cmd.signers, isEmpty);
      expect(cmd.networkId, isNull);
    });

    test('creates command with custom parameters', () {
      final meta = PactPublicMeta(
        chainId: '1',
        sender: 'sender-account',
        gasLimit: 1000,
        gasPrice: 0.01,
        ttl: 600,
      );

      final cmd = PactCommand(
        nonce: 'test-nonce',
        meta: meta,
        networkId: 'mainnet01',
      );

      expect(cmd.nonce, equals('test-nonce'));
      expect(cmd.meta.chainId, equals('1'));
      expect(cmd.networkId, equals('mainnet01'));
    });

    test('addSigner adds signer correctly', () {
      final cmd = PactCommand();
      final key = SigningKey.create();
      final signer = KdaSigner(key);

      cmd.addSigner(signer);

      expect(cmd.signers.length, equals(1));
      expect(cmd.signers.first.pubKey, equals(signer.pubKey));
    });

    test('addSigner with capabilities', () {
      final cmd = PactCommand();
      final key = SigningKey.create();
      final signer = KdaSigner(key);
      final caps = [
        SignerCapability(name: 'coin.TRANSFER', args: ['from', 'to', 1.0]),
        SignerCapability(name: 'coin.GAS', args: []),
      ];

      cmd.addSigner(signer, capabilities: caps);

      expect(cmd.signers.length, equals(1));
      expect(cmd.signers.first.clist!.length, equals(2));
      expect(cmd.signers.first.clist![0].name, equals('coin.TRANSFER'));
    });

    test('addData adds key-value pairs', () {
      final cmd = PactCommand();
      cmd.addData('key1', 'value1');
      cmd.addData('key2', 123);

      expect(cmd.envData['key1'], equals('value1'));
      expect(cmd.envData['key2'], equals(123));
    });

    test('setPayload with ExecPayload', () {
      final cmd = PactCommand();
      final payload = ExecPayload(
        pactCode: '(+ 1 2)',
        envData: {'test': 'data'},
      );

      cmd.setPayload(payload);

      expect(cmd.payload, equals(payload));
    });

    test('setPayload with ContPayload', () {
      final cmd = PactCommand();
      final payload = ContPayload(
        pactId: 'test-pact-id',
        step: 1,
        rollback: false,
      );

      cmd.setPayload(payload);

      expect(cmd.payload, equals(payload));
    });
  });

  group('PactPublicMeta', () {
    test('creates with default values', () {
      final meta = PactPublicMeta();

      expect(meta.chainId, equals('0'));
      expect(meta.sender, isEmpty);
      expect(meta.gasLimit, equals(2500));
      expect(meta.gasPrice, equals(1.0e-8));
      expect(meta.ttl, equals(28800));
    });

    test('creates with custom values', () {
      final meta = PactPublicMeta(
        chainId: '5',
        sender: 'k:abc123',
        gasLimit: 5000,
        gasPrice: 0.001,
        ttl: 3600,
        creationTime: 1234567890,
      );

      expect(meta.chainId, equals('5'));
      expect(meta.sender, equals('k:abc123'));
      expect(meta.gasLimit, equals(5000));
      expect(meta.gasPrice, equals(0.001));
      expect(meta.ttl, equals(3600));
      expect(meta.creationTime, equals(1234567890));
    });

    test('toJson serializes correctly', () {
      final meta = PactPublicMeta(
        chainId: '1',
        sender: 'sender',
        gasLimit: 1000,
      );

      final json = meta.toJson();

      expect(json['chainId'], equals('1'));
      expect(json['sender'], equals('sender'));
      expect(json['gasLimit'], equals(1000));
      expect(json['gasPrice'], isA<num>());
      expect(json['ttl'], isA<int>());
      expect(json['creationTime'], isA<int>());
    });
  });

  group('ExecPayload', () {
    test('creates with pact code', () {
      final payload = ExecPayload(
        pactCode: '(+ 1 2)',
        envData: {'key': 'value'},
      );

      expect(payload.pactCode, equals('(+ 1 2)'));
      expect(payload.envData, equals({'key': 'value'}));
    });

    test('toJson serializes correctly', () {
      final payload = ExecPayload(
        pactCode: '(coin.transfer "from" "to" 1.0)',
        envData: {'from': 'alice', 'to': 'bob'},
      );

      final json = payload.toJson();

      expect(json['exec'], isA<Map>());
      expect(json['exec']['code'], equals('(coin.transfer "from" "to" 1.0)'));
      expect(json['exec']['data'], equals({'from': 'alice', 'to': 'bob'}));
    });
  });

  group('ContPayload', () {
    test('creates continuation payload', () {
      final payload = ContPayload(
        pactId: 'test-id',
        step: 2,
        rollback: true,
        envData: {'key': 'value'},
      );

      expect(payload.pactId, equals('test-id'));
      expect(payload.step, equals(2));
      expect(payload.rollback, isTrue);
      expect(payload.envData, equals({'key': 'value'}));
    });

    test('toJson serializes correctly', () {
      final payload = ContPayload(
        pactId: 'abc123',
        step: 1,
        rollback: false,
      );

      final json = payload.toJson();

      expect(json['cont'], isA<Map>());
      expect(json['cont']['pactId'], equals('abc123'));
      expect(json['cont']['step'], equals(1));
      expect(json['cont']['rollback'], isFalse);
    });

    test('with proof', () {
      final payload = ContPayload(
        pactId: 'test-id',
        step: 1,
        rollback: false,
        proof: 'proof-data',
      );

      final json = payload.toJson();
      expect(json['cont']['proof'], equals('proof-data'));
    });
  });

  group('SignerCapability', () {
    test('creates capability with args', () {
      final cap = SignerCapability(
        name: 'coin.TRANSFER',
        args: ['alice', 'bob', 1.0],
      );

      expect(cap.name, equals('coin.TRANSFER'));
      expect(cap.args.length, equals(3));
      expect(cap.args[2], equals(1.0));
    });

    test('toJson serializes correctly', () {
      final cap = SignerCapability(
        name: 'coin.GAS',
        args: [],
      );

      final json = cap.toJson();

      expect(json['name'], equals('coin.GAS'));
      expect(json['args'], isEmpty);
    });
  });

  group('PactSigner', () {
    test('creates from KdaSigner', () {
      final key = SigningKey.create();
      final kdaSigner = KdaSigner(key);
      final pactSigner = PactSigner.fromKdaSigner(kdaSigner);

      expect(pactSigner.pubKey, equals(kdaSigner.pubKey));
      expect(pactSigner.scheme, equals('ED25519'));
    });

    test('creates with capabilities', () {
      final key = SigningKey.create();
      final kdaSigner = KdaSigner(key);
      final caps = [
        SignerCapability(name: 'coin.TRANSFER', args: ['a', 'b', 1.0]),
      ];

      final pactSigner = PactSigner.fromKdaSigner(kdaSigner, capabilities: caps);

      expect(pactSigner.clist, isNotNull);
      expect(pactSigner.clist!.length, equals(1));
    });

    test('toJson serializes correctly', () {
      final key = SigningKey.create();
      final kdaSigner = KdaSigner(key);
      final pactSigner = PactSigner.fromKdaSigner(kdaSigner);

      final json = pactSigner.toJson();

      expect(json['pubKey'], equals(kdaSigner.pubKey));
      expect(json['scheme'], equals('ED25519'));
    });
  });

  group('Command Building', () {
    test('builds complete exec command', () {
      final cmd = PactCommand(
        nonce: 'test-nonce',
        networkId: 'testnet04',
      );

      final key = SigningKey.create();
      final signer = KdaSigner(key);
      cmd.addSigner(signer);

      final payload = ExecPayload(
        pactCode: '(+ 1 2)',
        envData: {},
      );
      cmd.setPayload(payload);

      final json = cmd.toJson();

      expect(json['nonce'], equals('test-nonce'));
      expect(json['networkId'], equals('testnet04'));
      expect(json['signers'], isA<List>());
      expect(json['payload'], isA<Map>());
      expect(json['meta'], isA<Map>());
    });

    test('generates unique nonces', () {
      final cmd1 = PactCommand();
      final cmd2 = PactCommand();

      expect(cmd1.nonce, isNot(equals(cmd2.nonce)));
    });
  });
}
