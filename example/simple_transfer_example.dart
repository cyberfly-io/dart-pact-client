/// Simple Coin Transfer Example
/// 
/// A simplified version demonstrating the basic pattern for
/// creating and sending a Pact transaction on Kadena.
library;

import 'package:dart_pact/dart_pact.dart';

void main() async {
  // 1. Connect to testnet
  final testnet = ChainwebTestnet();
  testnet.networkId = 'testnet04';
  testnet.apiVersion = '0.0';
  
  // 2. Select chain
  final chain = KadenaChain(testnet, 1);
  
  // 3. Create or load your signing key
  final signingKey = SigningKey.create(); // Or load from secure storage
  final signer = KdaSigner(signingKey);
  final myAccount = signer.kAccount; // k:your_public_key
  
  print('Your account: $myAccount');
  
  // 4. Define transfer parameters
  final recipientAccount = 'k:recipient_public_key_here';
  final amount = 1.0; // KDA
  
  // 5. Create Pact command
  final pactCode = '''
(coin.transfer "$myAccount" "$recipientAccount" $amount)
''';
  
  // 6. Build and configure command
  final cmd = PactCommand();
  cmd.networkId = 'testnet04';
  cmd.nonce = DateTime.now().toIso8601String();
  cmd.payload = ExecPayload(code: pactCode);
  
  // 7. Set metadata
  cmd.meta
    ..sender = myAccount
    ..chainId = '1'
    ..gasPrice = 0.00000001
    ..gasLimit = 600
    ..creationTime = DateTime.now().millisecondsSinceEpoch ~/ 1000
    ..ttl = 28800; // 8 hours
  
  // 8. Add capabilities
  cmd.addSigner(signer, [
    SignerCapability('coin.GAS', []),
    SignerCapability('coin.TRANSFER', [myAccount, recipientAccount, amount]),
  ]);
  
  print('\nTransaction prepared. Ready to send.');
  print('To: $recipientAccount');
  print('Amount: $amount KDA');
  print('\nTo send: await chain.send([cmd]);');
}
