# Quick Start Guide - Dart Pact

## Installation

1. Add to your `pubspec.yaml`:
```yaml
dependencies:
  dart_pact: ^0.1.1
```

2. Install dependencies:
```bash
dart pub get
```

## 5-Minute Tutorial

### 1. Create a New Key

```dart
import 'package:dart_pact/dart_pact.dart';

void main() {
  // Create and save a new key
  final signer = KdaSigner.create();
  signer.saveToFile('my-key.yaml');
  
  print('Your k-account: ${signer.kAccount}');
}
```

### 2. Query Account Balance

```dart
import 'package:dart_pact/dart_pact.dart';

void main() async {
  final chainweb = ChainwebTestnet();
  await chainweb.connect();
  
  final chain = chainweb.chain(0)!;
  final balance = await chain.localResult(
    '(coin.get-balance "k:your-public-key")'
  );
  
  print('Balance: $balance');
  chainweb.close();
}
```

### 3. Send a Simple Transaction

```dart
import 'package:dart_pact/dart_pact.dart';

void main() async {
  // Setup
  final chainweb = ChainwebTestnet();
  await chainweb.connect();
  final chain = chainweb.chain(0)!;
  final signer = KdaSigner.fromFile('my-key.yaml');
  
  // Create command
  final cmd = chain.createCommand(
    '(coin.transfer "sender" "receiver" 1.0)',
    sender: signer.kAccount,
  );
  
  // Add signer with capability
  cmd.addSigner(signer, [
    SignerCapability('coin.TRANSFER', ['sender', 'receiver', 1.0])
  ]);
  
  // Send and wait for result
  final keys = await chain.send([cmd]);
  final results = await chain.pollUntil(keys);
  
  print(results[keys.keys.first]);
  chainweb.close();
}
```

## Common Patterns

### Error Handling

```dart
try {
  final result = await chain.local(cmd);
  if (result.successful) {
    print('Success: ${result.result}');
  } else {
    print('Failed: ${result.error}');
  }
} on KadenaChainError catch (e) {
  print('Network error: $e');
} on PactResultException catch (e) {
  print('Pact error: $e');
}
```

### Multiple Chains

```dart
final chain0 = chainweb.chain(0)!;
final chain1 = chainweb.chain(1)!;

final results = await Future.wait([
  chain0.localResult('(coin.get-balance "account1")'),
  chain1.localResult('(coin.get-balance "account2")'),
]);
```

### ChainWeaver Wallet

```dart
final signer = KdaSigner.fromWallet(
  'wallet.json',
  0,  // key index
  'password',
);
```

## Next Steps

- Read the full [README_DART.md](README_DART.md)
- Check out [examples](example/)
- See [PROJECT_SUMMARY.md](PROJECT_SUMMARY.md) for architecture details

## Need Help?

- Check the examples in the `example/` directory
- Read the API documentation
- Review the original pyPact documentation
