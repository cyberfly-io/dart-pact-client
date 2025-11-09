/// Example: Coin Transfer on Kadena Testnet
/// 
/// This example demonstrates how to:
/// - Create a signing key pair
/// - Build a Pact command for coin transfer
/// - Add signers with capabilities
/// - Send the transaction to testnet
library;

import 'dart:typed_data';
import 'package:dart_pact/dart_pact.dart';
import 'package:convert/convert.dart';

void main() async {
  // Setup testnet connection
  final testnet = ChainwebTestnet();
  final chain = KadenaChain(testnet, 1);
  
  // Set network configuration
  testnet.networkId = 'testnet04';
  testnet.apiVersion = '0.0';

  // Define the key pair (in production, load securely)
  final publicKey = '10375651f1ca0110468152bb8f47b7b8a469e36dfab1c83adf60cab84b5726d3';
  final secretKeyHex = '18d3a823139cf60cab0b738e7605bb9e4a2f3ff245c270fa55d197f9b3c4c004';
  
  // Create signing key from secret
  final signingKey = SigningKey.fromSecret(
    Uint8List.fromList(hex.decode(secretKeyHex)),
  );
  
  // Create KdaSigner with capabilities
  final signer = KdaSigner(signingKey);
  
  // Define transfer details
  final amount = 10.0;
  final fromAccount = 'k:$publicKey';
  final toAccount = 'k:03df480e0b300c52901fdff265f0460913fea495f39972321698740536cc38e3';
  final toPublicKey = '03df480e0b300c52901fdff265f0460913fea495f39972321698740536cc38e3';
  
  // Build the Pact command
  final pactCode = '''
(coin.transfer-create 
  "$fromAccount" 
  "$toAccount" 
  (read-keyset "ks") 
  $amount)
''';

  // Create command with metadata
  final cmd = PactCommand();
  cmd.networkId = 'testnet04';
  cmd.nonce = DateTime.now().toIso8601String();
  
  // Set up metadata
  cmd.meta.sender = fromAccount;
  cmd.meta.chainId = '1';
  cmd.meta.gasPrice = 0.0000001;
  cmd.meta.gasLimit = 60000;
  cmd.meta.creationTime = (DateTime.now().millisecondsSinceEpoch ~/ 1000) - 100;
  cmd.meta.ttl = 15000;
  
  // Set up payload with environment data
  final payload = ExecPayload(
    code: pactCode,
    data: {
      'ks': {
        'pred': 'keys-all',
        'keys': [toPublicKey]
      }
    },
  );
  cmd.payload = payload;
  
  // Add signers with capabilities
  final gasCapability = SignerCapability('coin.GAS', []);
  final transferCapability = SignerCapability(
    'coin.TRANSFER',
    [fromAccount, toAccount, amount],
  );
  
  cmd.addSigner(
    signer,
    [gasCapability, transferCapability],
  );
  
  print('Command prepared:');
  print('- From: $fromAccount');
  print('- To: $toAccount');
  print('- Amount: $amount KDA');
  print('- Chain: ${cmd.meta.chainId}');
  print('- Gas Price: ${cmd.meta.gasPrice}');
  print('- Gas Limit: ${cmd.meta.gasLimit}');
  print('\nTransaction ready to send to testnet...\n');
  
  // Note: Actual sending requires completing the signing flow
  // and network connectivity. See the simplified example for basic usage.
  print('To send this transaction:');
  print('1. Complete the signing implementation in PactCommand');
  print('2. Create a List<PactCommand> with this command');
  print('3. Call: await chain.send([cmd])');
  print('4. Poll result with: await chain.poll(result)');
}
