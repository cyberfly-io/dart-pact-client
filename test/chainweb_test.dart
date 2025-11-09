import 'package:test/test.dart';
import 'package:dart_pact/src/chainweb.dart';

void main() {
  group('Chainweb Networks', () {
    test('ChainwebMainnet has correct server URL', () {
      final mainnet = ChainwebMainnet();

      expect(mainnet.server, equals('https://api.chainweb.com'));
      expect(mainnet.name, equals('Kadena Mainnet'));
    });

    test('ChainwebTestnet has correct server URL', () {
      final testnet = ChainwebTestnet();

      expect(testnet.server, equals('https://api.testnet.chainweb.com'));
      expect(testnet.name, equals('Kadena Testnet'));
    });

    test('can create custom Chainweb instance', () {
      final custom = Chainweb('https://custom.node.com');
      custom.networkId = 'development';

      expect(custom.networkId, equals('development'));
      expect(custom.server, equals('https://custom.node.com'));
    });
  });

  group('KadenaChain', () {
    test('creates chain with correct chainId', () {
      final chainweb = Chainweb('https://test.com');
      chainweb.networkId = 'test-net';
      chainweb.apiVersion = '0.0';
      final chain = KadenaChain(chainweb, 1);

      expect(chain.chainId, equals(1));
    });

    test('builds correct URLs', () {
      final chainweb = Chainweb('https://test.com');
      chainweb.networkId = 'test-net';
      chainweb.apiVersion = '0.0';
      final chain = KadenaChain(chainweb, 3);

      expect(chain.chainUrl, contains('/test-net/chain/3'));
      expect(chain.pactUrl, contains('/test-net/chain/3/pact'));
      expect(chain.apiUrl, contains('/test-net/chain/3/pact/api/v1'));
    });

    test('accesses parent network ID', () {
      final chainweb = Chainweb('https://test.com');
      chainweb.networkId = 'custom-network';
      final chain = KadenaChain(chainweb, 0);

      expect(chain.netId, equals('custom-network'));
    });
  });

  group('URL Building', () {
    test('builds correct chain URLs', () {
      final chainweb = Chainweb('https://example.com');
      chainweb.networkId = 'net01';
      chainweb.apiVersion = '0.0';
      final chain = KadenaChain(chainweb, 5);

      expect(chain.chainUrl, equals('https://example.com/chainweb/0.0/net01/chain/5'));
      expect(chain.pactUrl, equals('https://example.com/chainweb/0.0/net01/chain/5/pact'));
      expect(chain.apiUrl, equals('https://example.com/chainweb/0.0/net01/chain/5/pact/api/v1'));
    });

    test('handles different chain IDs', () {
      final chainweb = Chainweb('https://api.test');
      chainweb.networkId = 'testnet';
      chainweb.apiVersion = '0.0';

      final chain0 = KadenaChain(chainweb, 0);
      final chain19 = KadenaChain(chainweb, 19);

      expect(chain0.chainUrl, contains('/chain/0'));
      expect(chain19.chainUrl, contains('/chain/19'));
    });
  });

  group('Chain Configuration', () {
    test('mainnet minimum gas price is correct', () {
      expect(ChainwebMainnet.minimumGasPriceValue, equals(1e-8));
    });

    test('testnet minimum gas price is correct', () {
      expect(ChainwebTestnet.minimumGasPriceValue, equals(1e-9));
    });

    test('mainnet has correct name', () {
      expect(ChainwebMainnet.nameStr, equals('Kadena Mainnet'));
    });

    test('testnet has correct name', () {
      expect(ChainwebTestnet.nameStr, equals('Kadena Testnet'));
    });
  });

  group('Network Initialization', () {
    test('networkId is null before connect', () {
      final chainweb = Chainweb('https://test.com');
      expect(chainweb.networkId, isNull);
    });

    test('can manually set networkId', () {
      final chainweb = Chainweb('https://test.com');
      chainweb.networkId = 'manual-network';
      expect(chainweb.networkId, equals('manual-network'));
    });

    test('toString includes server', () {
      final chainweb = Chainweb('https://test.com');
      chainweb.name = 'Test Network';

      final str = chainweb.toString();
      expect(str, contains('Test Network'));
      expect(str, contains('https://test.com'));
    });
  });
}

