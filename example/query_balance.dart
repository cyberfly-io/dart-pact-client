/// Example: Query account balance on Kadena testnet
import 'package:dart_pact/dart_pact.dart';

void main() async {
  // Connect to Kadena testnet
  final chainweb = ChainwebTestnet();
  await chainweb.connect();
  
  print('Connected to ${chainweb.networkId}');
  print('Available chains: ${chainweb.chains.keys.toList()}');
  
  try {
    // Get chain 0
    final chain = chainweb.chain(0)!;
    
    // Query the coin contract balance for an account
    // Replace with an actual account address
    const account = 'k:your-public-key-here';
    final code = '(coin.get-balance "$account")';
    
    print('\nQuerying balance for: $account');
    
    // Execute locally (read-only, no gas required)
    final result = await chain.local(code);
    
    if (result.successful) {
      print('Balance: ${result.result}');
      print('Gas used: ${result.gas}');
    } else {
      print('Error: ${result.error}');
    }
    
    // List all deployed modules
    print('\nListing coin namespace modules...');
    final modules = await chain.listModules(namespace: 'coin');
    print('Modules: $modules');
    
  } catch (e) {
    print('Error: $e');
  } finally {
    // Always close the connection
    chainweb.close();
  }
}
