# dart_pact

A pure Kadena/Pact client implementation in Dart.

This is a Dart port of the [pyPact](https://github.com/CryptoPascal31/pyPact) Python library.

## Features

- ✅ Support for Chainweaver wallet files
- ✅ Plain key file support
- ✅ Ed25519 signing
- ✅ Pure Dart implementation (no native dependencies)
- ✅ Async/await API
- ✅ Full Pact REST API support
- ✅ Chainweb network communication

## Installation

Add this to your `pubspec.yaml`:

```yaml
dependencies:
  dart_pact: ^0.1.1
```

Then run:

```bash
dart pub get
```

## Usage

### Basic Example - Query Account Balance

```dart
import 'package:dart_pact/dart_pact.dart';

void main() async {
  // Connect to testnet
  final chainweb = ChainwebTestnet();
  await chainweb.connect();
  
  try {
    // Get chain 0
    final chain = chainweb.chain(0)!;
    
    // Query account balance
    final code = '(coin.get-balance "k:your-public-key-here")';
    final result = await chain.localResult(code);
    
    print('Balance: $result');
  } finally {
    chainweb.close();
  }
}
```

### Creating and Using Keys

```dart
import 'package:dart_pact/dart_pact.dart';

void main() {
  // Create a new signing key
  final signer = KdaSigner.create();
  
  print('Public key: ${signer.pubKey}');
  print('K-account: ${signer.kAccount}');
  
  // Save to file
  signer.saveToFile('my-key.yaml');
  
  // Load from file
  final loaded = KdaSigner.fromFile('my-key.yaml');
}
```

### Using ChainWeaver Wallet

```dart
import 'package:dart_pact/dart_pact.dart';

void main() {
  // Load ChainWeaver wallet
  final wallet = ChainWeaverWallet('wallet.json');
  wallet.decryptWallet('your-password');
  
  // Get signing key at index 0
  final signer = KdaSigner.fromWallet(
    'wallet.json',
    0,
    'your-password',
  );
  
  print('Public key: ${signer.pubKey}');
}
```

### Sending a Transaction

```dart
import 'package:dart_pact/dart_pact.dart';

void main() async {
  final chainweb = ChainwebTestnet();
  await chainweb.connect();
  
  try {
    final chain = chainweb.chain(0)!;
    
    // Create a signer
    final signer = KdaSigner.fromFile('my-key.yaml');
    
    // Create a command
    final cmd = chain.createCommand(
      '(coin.transfer "sender" "receiver" 1.0)',
      sender: signer.kAccount,
    );
    
    // Add signer with transfer capability
    cmd.addSigner(
      signer,
      [SignerCapability('coin.TRANSFER', ['sender', 'receiver', 1.0])],
    );
    
    // Send transaction
    final requestKeys = await chain.send([cmd]);
    print('Request key: ${requestKeys.keys.first}');
    
    // Poll for result
    final results = await chain.pollUntil(requestKeys);
    final result = results[requestKeys.keys.first]!;
    
    if (result.successful) {
      print('Transaction successful: ${result.result}');
    } else {
      print('Transaction failed: ${result.error}');
    }
  } finally {
    chainweb.close();
  }
}
```

### Working with Continuations (Cross-Chain Transfers)

```dart
import 'package:dart_pact/dart_pact.dart';

void main() async {
  final chainweb = ChainwebTestnet();
  await chainweb.connect();
  
  try {
    // Step 1: Initiate cross-chain transfer on source chain
    final sourceChain = chainweb.chain(0)!;
    final targetChain = chainweb.chain(1)!;
    
    final signer = KdaSigner.fromFile('my-key.yaml');
    
    final cmd = sourceChain.createCommand(
      '(coin.transfer-crosschain "sender" "receiver" (read-keyset "ks") "1" 1.0)',
      sender: signer.kAccount,
    );
    
    cmd.addSigner(signer, [
      SignerCapability('coin.TRANSFER_XCHAIN', ['sender', 'receiver', 1.0, '1'])
    ]);
    
    final requestKeys = await sourceChain.send([cmd]);
    final results = await sourceChain.pollUntil(requestKeys);
    final result = results[requestKeys.keys.first]!;
    
    if (!result.successful || !result.canBeContinued) {
      print('Cross-chain transfer initiation failed');
      return;
    }
    
    // Step 2: Get SPV proof
    final proof = await targetChain.spvUntil(result);
    
    // Step 3: Continue on target chain
    final contCmd = PactCommand.createContinuation(
      contResult: result,
      proof: proof,
      networkId: chainweb.networkId!,
      sender: signer.kAccount,
    );
    
    cmd.addSigner(signer);
    
    final contKeys = await targetChain.send([contCmd]);
    final contResults = await targetChain.pollUntil(contKeys);
    
    print('Cross-chain transfer completed!');
  } finally {
    chainweb.close();
  }
}
```

### List Modules

```dart
import 'package:dart_pact/dart_pact.dart';

void main() async {
  final chainweb = ChainwebTestnet();
  await chainweb.connect();
  
  try {
    final chain = chainweb.chain(0)!;
    
    // List all modules
    final allModules = await chain.listModules();
    print('All modules: $allModules');
    
    // List modules in specific namespace
    final coinModules = await chain.listModules(namespace: 'coin');
    print('Coin modules: $coinModules');
  } finally {
    chainweb.close();
  }
}
```

## API Reference

### Main Classes

- **`Chainweb`** - Base class for Chainweb network connections
- **`ChainwebMainnet`** - Mainnet connection
- **`ChainwebTestnet`** - Testnet connection
- **`KadenaChain`** - Represents a specific chain in the network
- **`PactCommand`** - Pact command builder
- **`PactResult`** - Result from Pact execution
- **`SigningKey`** - Ed25519 signing key
- **`VerifyKey`** - Ed25519 verification key
- **`KdaSigner`** - Kadena transaction signer
- **`ChainWeaverWallet`** - ChainWeaver wallet handler

### Key Methods

#### Chainweb
- `connect()` - Connect to the network
- `close()` - Close connection
- `chain(int id)` - Get specific chain

#### KadenaChain
- `createCommand(String code)` - Create a Pact command
- `local(cmd)` - Execute command locally (read-only)
- `localResult(cmd)` - Execute locally and return result
- `send(List<PactCommand>)` - Send commands to network
- `poll(RequestKeysList)` - Poll for results
- `pollUntil(RequestKeysList)` - Poll until all results available
- `listen(cmd)` - Listen for specific command result
- `spv(data)` - Get SPV proof
- `listModules()` - List deployed modules

#### PactCommand
- `addSigner(Signer, List<SignerCapability>)` - Add signer to command
- `asDict()` - Convert to dictionary
- `json` - Get JSON representation

## Error Handling

The library provides specific exception types:

- `KadenaChainError` - General chain errors
- `KadenaTimeoutError` - Request timeout
- `KadenaThrottlingError` - Rate limiting
- `KadenaInvalidRequestError` - Invalid request
- `PactResultException` - Pact execution error
- `ChainWeaverWalletError` - Wallet errors
- `KadenaKeysError` - Key management errors

## Status

**Experimental** - Works well but still in active development.

## Differences from Python Version

- Async/await instead of asyncio coroutines
- Uses `http` package instead of aiohttp
- No rate limiting implementation (add if needed)
- Some JSON schema validation is simplified

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project inherits the license from the original pyPact project.

## Credits

This is a Dart port of [pyPact](https://github.com/CryptoPascal31/pyPact) by CryptoPascal31.
