/// Example: Create and save a new Kadena key pair
import 'package:dart_pact/dart_pact.dart';

void main() {
  print('Creating new Kadena key pair...\n');
  
  // Create a new signing key
  final signer = KdaSigner.create();
  
  print('Public Key: ${signer.pubKey}');
  print('K-Account: ${signer.kAccount}');
  print('Address: ${signer.addr}');
  
  // Save to YAML file
  const filename = 'my-kadena-key.yaml';
  signer.saveToFile(filename);
  print('\nKey saved to: $filename');
  
  // Load it back
  print('\nLoading key from file...');
  final loaded = KdaSigner.fromFile(filename);
  print('Loaded public key: ${loaded.pubKey}');
  
  // Verify they match
  if (signer.pubKey == loaded.pubKey) {
    print('✓ Key successfully saved and loaded!');
  }
  
  print('\n⚠️  Keep your private key safe!');
  print('Never share the YAML file with anyone.');
}
