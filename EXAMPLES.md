# Dart Pact - Complete Examples Guide

This guide demonstrates how to use every module in the Dart Pact library with practical examples.

## Table of Contents

1. [Cryptographic Modules](#cryptographic-modules)
2. [Key Management](#key-management)
3. [Signers](#signers)
4. [ChainWeaver Wallet](#chainweaver-wallet)
5. [Pact Commands](#pact-commands)
6. [Pact Results](#pact-results)
7. [Pact Errors](#pact-errors)
8. [Chainweb Client](#chainweb-client)
9. [Common Utilities](#common-utilities)
10. [Advanced Use Cases](#advanced-use-cases)

---

## Cryptographic Modules

### ChaCha20 Encryption

```dart
import 'dart:typed_data';
import 'package:dart_pact/src/crypto/chacha20.dart';

void chacha20Example() {
  // Prepare data
  final plaintext = Uint8List.fromList('Hello, Kadena!'.codeUnits);
  final key = Uint8List(32); // 32-byte key
  final iv = Uint8List(8);   // 8-byte IV
  
  // Fill with random data (in production, use secure random)
  for (var i = 0; i < key.length; i++) {
    key[i] = i;
  }
  
  // Encrypt
  final ciphertext = chacha20Encrypt(plaintext, key, iv: iv);
  print('Ciphertext: $ciphertext');
  
  // Decrypt (same operation)
  final decrypted = chacha20Encrypt(ciphertext, key, iv: iv);
  print('Decrypted: ${String.fromCharCodes(decrypted)}');
}
```

### Ed25519 Basic Operations

```dart
import 'dart:typed_data';
import 'package:dart_pact/src/crypto/ed25519_basic.dart';

void ed25519BasicExample() {
  // Create an element (point on the curve)
  final element = Element.base();
  
  // Scalar multiplication
  final scalar = BigInt.from(123456);
  final result = element.scalarmult(scalar);
  
  // Convert to bytes
  final bytes = result.toBytes();
  print('Element bytes (32): ${bytes.length}');
  
  // Decode back from bytes
  final decoded = bytesToElement(bytes);
  print('Decoded successfully: ${decoded == result}');
  
  // Scalar conversions
  final seed = Uint8List(32);
  for (var i = 0; i < 32; i++) {
    seed[i] = i;
  }
  final scalarValue = bytesToScalar(seed);
  print('Scalar: $scalarValue');
}
```

### Ed25519 Signatures

```dart
import 'dart:typed_data';
import 'package:dart_pact/src/crypto/ed25519_eddsa.dart';

void ed25519SignatureExample() {
  // Generate key pair from seed
  final seed = Uint8List(32);
  for (var i = 0; i < 32; i++) {
    seed[i] = i + 1;
  }
  
  // Get extended key and public key
  final extendedKey = extendedKey(seed);
  final publicKey = publickey(seed);
  
  print('Extended key length: ${extendedKey.length}');
  print('Public key length: ${publicKey.length}');
  
  // Sign a message
  final message = Uint8List.fromList('Test message'.codeUnits);
  final sig = signature(message, extendedKey, publicKey);
  
  print('Signature length: ${sig.length}');
  
  // Verify signature
  final isValid = checkvalid(sig, message, publicKey);
  print('Signature valid: $isValid');
  
  // Verify fails with wrong message
  final wrongMessage = Uint8List.fromList('Wrong message'.codeUnits);
  final isInvalid = checkvalid(sig, wrongMessage, publicKey);
  print('Wrong message fails: ${!isInvalid}');
}
```

---

## Key Management

### Creating and Using Keys

```dart
import 'package:dart_pact/dart_pact.dart';
import 'dart:typed_data';

void keyManagementExample() {
  print('=== Key Creation ===');
  
  // Create a new random signing key
  final signingKey = SigningKey.create();
  print('Created signing key');
  
  // Access the verify key (public key)
  final verifyKey = signingKey.verifyKey;
  print('Public key (hex): ${verifyKey.toHex()}');
  print('Public key length: ${verifyKey.key.length} bytes');
  
  // Sign a message
  final message = Uint8List.fromList('Hello Kadena'.codeUnits);
  final signature = signingKey.sign(message);
  print('Signature length: ${signature.length} bytes');
  
  // Verify the signature
  final isValid = verifyKey.verify(message, signature);
  print('Signature valid: $isValid');
  
  print('\n=== Key from Seed ===');
  
  // Create key from a specific seed (32 bytes)
  final seed = Uint8List(32);
  for (var i = 0; i < 32; i++) {
    seed[i] = i;
  }
  
  final keyFromSeed = SigningKey.fromSeed(seed);
  print('Key from seed: ${keyFromSeed.verifyKey.toHex()}');
  
  print('\n=== Encrypted Keys ===');
  
  // Simulate encrypted key (in reality, this would come from a wallet)
  final password = 'my-secure-password';
  
  // Note: In practice, you'd load encrypted keys from a wallet file
  print('Encrypted keys require password for decryption');
}
```

### Key Serialization

```dart
import 'package:dart_pact/dart_pact.dart';
import 'package:convert/convert.dart';

void keySerializationExample() {
  // Create a key
  final key = SigningKey.create();
  
  // Get hex representation
  final hexKey = key.toHex();
  print('Key (hex): $hexKey');
  
  // Get bytes
  final bytes = key.toBytes();
  print('Key (bytes): ${bytes.length}');
  
  // Public key operations
  final pubKeyHex = key.verifyKey.toHex();
  print('Public key: $pubKeyHex');
  
  // Recreate key from hex
  final secretBytes = hex.decode(hexKey);
  final recreated = SigningKey.fromSecret(secretBytes);
  print('Keys match: ${key == recreated}');
}
```

---

## Signers

### KdaSigner - Basic Usage

```dart
import 'package:dart_pact/dart_pact.dart';

void kdaSignerBasicExample() {
  print('=== Creating KdaSigner ===');
  
  // Create a new signer
  final signer = KdaSigner.create();
  
  print('Public Key: ${signer.pubKey}');
  print('K-Account: ${signer.kAccount}');
  print('Address: ${signer.addr}');
  print('Scheme: ${signer.scheme}');
}
```

### Saving and Loading Keys

```dart
import 'package:dart_pact/dart_pact.dart';
import 'dart:io';

void kdaSignerFileExample() {
  print('=== Save and Load Key File ===');
  
  // Create a signer
  final signer = KdaSigner.create();
  final originalPubKey = signer.pubKey;
  
  // Save to YAML file
  const filename = 'test-key.yaml';
  signer.saveToFile(filename);
  print('Saved key to: $filename');
  
  // Load from file
  final loaded = KdaSigner.fromFile(filename);
  print('Loaded public key: ${loaded.pubKey}');
  print('Keys match: ${originalPubKey == loaded.pubKey}');
  
  // Clean up
  File(filename).deleteSync();
  print('Cleaned up test file');
}
```

### Signing Transaction Data

```dart
import 'package:dart_pact/dart_pact.dart';
import 'dart:typed_data';

void kdaSignerSigningExample() {
  // Create signer
  final signer = KdaSigner.create();
  
  // Sign some data
  final data = Uint8List.fromList('transaction-data'.codeUnits);
  final signature = signer.sign(data);
  
  print('Signature length: ${signature.length}');
  
  // Verify signature
  final isValid = signer.verify(data, signature);
  print('Signature valid: $isValid');
  
  // Get signer as dictionary (for JSON serialization)
  final signerDict = signer.asDict();
  print('Signer dict: $signerDict');
}
```

---

## ChainWeaver Wallet

### Loading and Using ChainWeaver Wallet

```dart
import 'package:dart_pact/dart_pact.dart';

void chainweaverWalletExample() {
  // Note: This example assumes you have a ChainWeaver wallet file
  const walletFile = 'path/to/wallet.json';
  const password = 'your-wallet-password';
  
  try {
    print('=== Loading ChainWeaver Wallet ===');
    
    // Load wallet
    final wallet = ChainWeaverWallet(walletFile);
    
    // Decrypt wallet
    wallet.decryptWallet(password);
    print('Wallet decrypted successfully');
    
    // Get number of keys
    print('Number of keys: ${wallet.length}');
    
    // Get specific key by index
    final key0 = wallet.getKey(0);
    print('Key 0 public key: ${key0.verifyKey.toHex()}');
    
    // Iterate through all keys
    print('\nAll keys in wallet:');
    for (final key in wallet.keys) {
      print('- ${key.verifyKey.toHex()}');
    }
    
    // Use wallet key with signer
    final signer = KdaSigner.fromWallet(walletFile, 0, password);
    print('\nSigner from wallet:');
    print('K-account: ${signer.kAccount}');
    
  } catch (e) {
    print('Wallet error: $e');
    print('(This is expected if wallet file does not exist)');
  }
}
```

---

## Pact Commands

### Creating Basic Commands

```dart
import 'package:dart_pact/dart_pact.dart';

void pactCommandBasicExample() {
  print('=== Basic Pact Command ===');
  
  // Create a simple command
  final cmd = PactCommand.create(
    pactCode: '(+ 1 2)',
    chain: 0,
    networkId: 'testnet04',
  );
  
  print('Command valid: ${cmd.isValid()}');
  print('Network ID: ${cmd.networkId}');
  print('Chain ID: ${cmd.meta.chainId}');
  print('Nonce: ${cmd.nonce}');
  print('Hash: ${cmd.hash}');
}
```

### Command with Custom Metadata

```dart
import 'package:dart_pact/dart_pact.dart';

void pactCommandMetadataExample() {
  print('=== Command with Custom Metadata ===');
  
  // Create command
  final cmd = PactCommand.create(
    pactCode: '(coin.get-balance "k:account")',
    chain: 1,
    networkId: 'mainnet01',
    sender: 'my-gas-station',
    gasLimit: 600,
    gasPrice: 0.00000001,
  );
  
  // Access metadata
  print('Sender: ${cmd.meta.sender}');
  print('Gas Limit: ${cmd.meta.gasLimit}');
  print('Gas Price: ${cmd.meta.gasPrice}');
  print('TTL: ${cmd.meta.ttl}');
  print('Creation Time: ${cmd.meta.creationTime}');
  
  // Modify metadata
  cmd.meta.ttl = 3600; // 1 hour
  cmd.nonce = 'custom-nonce-123';
  
  print('\nModified TTL: ${cmd.meta.ttl}');
  print('Modified Nonce: ${cmd.nonce}');
}
```

### Adding Signers and Capabilities

```dart
import 'package:dart_pact/dart_pact.dart';

void pactCommandSignersExample() {
  print('=== Command with Signers ===');
  
  // Create signers
  final signer1 = KdaSigner.create();
  final signer2 = KdaSigner.create();
  
  // Create command
  final cmd = PactCommand.create(
    pactCode: '(coin.transfer "${signer1.kAccount}" "${signer2.kAccount}" 10.0)',
    chain: 0,
    networkId: 'testnet04',
    sender: signer1.kAccount,
  );
  
  // Add signer with capabilities
  cmd.addSigner(signer1, [
    SignerCapability('coin.GAS'),
    SignerCapability('coin.TRANSFER', [
      signer1.kAccount,
      signer2.kAccount,
      10.0,
    ]),
  ]);
  
  print('Command hash: ${cmd.hash}');
  print('Number of signatures: ${cmd.sigs.length}');
  
  // Get JSON representation
  final json = cmd.json;
  print('Command JSON length: ${json.length} characters');
}
```

### Exec and Cont Payloads

```dart
import 'package:dart_pact/dart_pact.dart';

void pactPayloadExample() {
  print('=== Exec Payload ===');
  
  // Create exec payload
  final execPayload = ExecPayload(
    code: '(coin.get-balance "k:account")',
    data: {'user-ks': {'keys': ['pubkey'], 'pred': 'keys-all'}},
  );
  
  print('Payload type: ${execPayload.payloadType}');
  print('Payload valid: ${execPayload.isValid()}');
  print('Payload dict: ${execPayload.asDict()}');
  
  print('\n=== Cont Payload ===');
  
  // Create continuation payload
  final contPayload = ContPayload();
  contPayload.pactId = 'test-pact-id';
  contPayload.step = 1;
  contPayload.rollback = false;
  contPayload.data = {};
  
  print('Pact ID: ${contPayload.pactId}');
  print('Step: ${contPayload.step}');
  print('Rollback: ${contPayload.rollback}');
  print('Payload valid: ${contPayload.isValid()}');
}
```

### Command List

```dart
import 'package:dart_pact/dart_pact.dart';

void pactCommandListExample() {
  print('=== Command List ===');
  
  // Create multiple commands
  final cmd1 = PactCommand.create(
    pactCode: '(+ 1 2)',
    chain: 0,
    networkId: 'testnet04',
  );
  
  final cmd2 = PactCommand.create(
    pactCode: '(* 3 4)',
    chain: 0,
    networkId: 'testnet04',
  );
  
  // Create command list
  final cmdList = PactCommandList([cmd1, cmd2]);
  
  print('Number of commands: ${cmdList.commands.length}');
  print('Command hashes: ${cmdList.hashes}');
  
  // Get JSON
  final json = cmdList.json;
  print('JSON length: ${json.length} characters');
}
```

### Listen and SPV Requests

```dart
import 'package:dart_pact/dart_pact.dart';

void pactRequestsExample() {
  print('=== Listen Command ===');
  
  // Create listen command
  final requestKey = 'abcdefghijklmnopqrstuvwxyz1234567890ABCDE'; // 43 chars
  final listen = ListenCommand(requestKey);
  
  print('Listen JSON: ${listen.json}');
  
  print('\n=== Request Keys List ===');
  
  final keys = RequestKeysList([requestKey]);
  print('Keys: ${keys.keys}');
  print('Contains key: ${keys.contains(requestKey)}');
  print('JSON: ${keys.json}');
  
  print('\n=== SPV Request ===');
  
  final spv = SpvRequest(requestKey, 1); // target chain 1
  print('Request key: ${spv.reqKey}');
  print('Target chain: ${spv.targetChain}');
  print('JSON: ${spv.json}');
}
```

---

## Pact Results

### Parsing Results

```dart
import 'package:dart_pact/dart_pact.dart';

void pactResultExample() {
  // Example result JSON
  final resultJson = '''
  {
    "gas": 123,
    "reqKey": "test-request-key-1234567890123456789012345",
    "events": [],
    "txId": 12345,
    "result": {
      "status": "success",
      "data": 42
    }
  }
  ''';
  
  try {
    print('=== Parsing Pact Result ===');
    
    final result = PactResult.fromJson(resultJson);
    
    print('Gas used: ${result.gas}');
    print('Request key: ${result.reqKey}');
    print('Transaction ID: ${result.txId}');
    print('Successful: ${result.successful}');
    
    if (result.successful) {
      print('Result data: ${result.result}');
    }
    
    print('Can be continued: ${result.canBeContinued}');
    print('Number of events: ${result.events.length}');
    
  } catch (e) {
    print('Error parsing result: $e');
  }
}
```

### Handling Failed Results

```dart
import 'package:dart_pact/dart_pact.dart';

void pactResultErrorExample() {
  // Example error result
  final errorJson = '''
  {
    "gas": 50,
    "reqKey": "test-request-key-1234567890123456789012345",
    "events": [],
    "result": {
      "status": "failure",
      "error": {
        "message": "Account does not exist",
        "type": "EvalError",
        "info": null,
        "callStack": ["coin.get-balance"]
      }
    }
  }
  ''';
  
  try {
    print('=== Failed Result ===');
    
    final result = PactResult.fromJson(errorJson);
    
    print('Successful: ${result.successful}');
    print('Gas used: ${result.gas}');
    
    if (!result.successful) {
      print('Error: ${result.error}');
      print('Error message: ${result.error!.msg}');
      print('Error type: ${result.error!.type}');
      print('Call stack: ${result.error!.callStack}');
    }
    
  } catch (e) {
    print('Error: $e');
  }
}
```

### Working with Events

```dart
import 'package:dart_pact/dart_pact.dart';

void pactEventsExample() {
  final resultWithEventsJson = '''
  {
    "gas": 200,
    "reqKey": "test-request-key-1234567890123456789012345",
    "events": [
      {
        "name": "TRANSFER",
        "params": ["sender", "receiver", 10.0],
        "module": {"namespace": "coin", "name": "coin"}
      }
    ],
    "result": {
      "status": "success",
      "data": "Write succeeded"
    }
  }
  ''';
  
  print('=== Events in Result ===');
  
  final result = PactResult.fromJson(resultWithEventsJson);
  
  print('Number of events: ${result.events.length}');
  
  for (final event in result.events) {
    print('Event: $event');
    print('- Name: ${event.name}');
    print('- Module: ${event.module}');
    print('- Params: ${event.params}');
  }
}
```

### Result List

```dart
import 'package:dart_pact/dart_pact.dart';

void pactResultListExample() {
  // Example result list JSON (poll response)
  final resultListJson = '''
  {
    "key1-1234567890123456789012345678901234567": {
      "gas": 100,
      "reqKey": "key1-1234567890123456789012345678901234567",
      "result": {"status": "success", "data": 10}
    },
    "key2-1234567890123456789012345678901234567": {
      "gas": 150,
      "reqKey": "key2-1234567890123456789012345678901234567",
      "result": {"status": "success", "data": 20}
    }
  }
  ''';
  
  print('=== Result List ===');
  
  final results = PactResultList.fromJson(resultListJson);
  
  print('Number of results: ${results.values.length}');
  
  for (final key in results.keys) {
    final result = results[key]!;
    print('Key: $key');
    print('  Gas: ${result.gas}');
    print('  Result: ${result.result}');
  }
  
  // Check if specific key exists
  final key1 = 'key1-1234567890123456789012345678901234567';
  print('\nContains $key1: ${results.contains(key1)}');
}
```

---

## Pact Errors

### Error Types

```dart
import 'package:dart_pact/dart_pact.dart';

void pactErrorTypesExample() {
  print('=== Pact Error Types ===');
  
  // All error types
  final types = PactErrorType.values;
  for (final type in types) {
    print('- ${type.value}');
  }
  
  // Parse from string
  final evalError = PactErrorType.fromString('EvalError');
  print('\nParsed EvalError: ${evalError.value}');
}
```

### Creating and Handling Errors

```dart
import 'package:dart_pact/dart_pact.dart';

void pactErrorHandlingExample() {
  print('=== Creating Pact Errors ===');
  
  // Create error from JSON
  final errorJson = {
    'message': 'Division by zero',
    'type': 'EvalError',
    'info': {'line': 42, 'column': 10},
    'callStack': ['calculate', 'divide'],
  };
  
  final error = PactError.fromJson(errorJson);
  
  print('Message: ${error.msg}');
  print('Type: ${error.type}');
  print('Info: ${error.info}');
  print('Call stack: ${error.callStack}');
  
  // Convert to exception
  final exception = error.toException();
  print('Exception type: ${exception.runtimeType}');
  print('Is EvalError: ${exception is EvalErrorException}');
  
  print('\n=== Throwing and Catching ===');
  
  try {
    throw exception;
  } on EvalErrorException catch (e) {
    print('Caught EvalError: ${e.message}');
    print('Call stack: ${e.callStack}');
  } on PactErrorException catch (e) {
    print('Caught PactError: $e');
  }
}
```

---

## Chainweb Client

### Connecting to Networks

```dart
import 'package:dart_pact/dart_pact.dart';

void chainwebConnectionExample() async {
  print('=== Testnet Connection ===');
  
  final testnet = ChainwebTestnet();
  await testnet.connect();
  
  print('Network: ${testnet}');
  print('Network ID: ${testnet.networkId}');
  print('API Version: ${testnet.apiVersion}');
  print('Available chains: ${testnet.chains.keys.toList()}');
  
  testnet.close();
  
  print('\n=== Mainnet Connection ===');
  
  final mainnet = ChainwebMainnet();
  await mainnet.connect();
  
  print('Network: ${mainnet}');
  print('Network ID: ${mainnet.networkId}');
  print('Gas price minimum: ${ChainwebMainnet.minimumGasPrice}');
  
  mainnet.close();
}
```

### Working with Chains

```dart
import 'package:dart_pact/dart_pact.dart';

void chainOperationsExample() async {
  final chainweb = ChainwebTestnet();
  await chainweb.connect();
  
  try {
    print('=== Chain Operations ===');
    
    // Get specific chain
    final chain0 = chainweb.chain(0)!;
    print('Chain 0 ID: ${chain0.chainId}');
    print('Chain 0 URL: ${chain0.chainUrl}');
    print('Pact API URL: ${chain0.apiUrl}');
    
    // Access by property (chains 0-19 are available)
    final chain1 = chainweb.chain(1)!;
    print('\nChain 1 ID: ${chain1.chainId}');
    
  } finally {
    chainweb.close();
  }
}
```

### Local Execution (Read-Only)

```dart
import 'package:dart_pact/dart_pact.dart';

void localExecutionExample() async {
  final chainweb = ChainwebTestnet();
  await chainweb.connect();
  
  try {
    final chain = chainweb.chain(0)!;
    
    print('=== Local Execution ===');
    
    // Simple calculation
    final calcResult = await chain.local('(+ 1 2)');
    print('1 + 2 = ${calcResult.result}');
    print('Gas used: ${calcResult.gas}');
    
    // Using localResult (throws on error)
    final balance = await chain.localResult(
      '(coin.details "k:someaccount")',
    ).catchError((e) {
      print('Expected error (account might not exist): $e');
      return null;
    });
    
    // With custom sender
    final customCmd = chain.createCommand(
      '(coin.get-balance "k:account")',
      sender: 'custom-sender',
    );
    final result = await chain.local(customCmd);
    print('\nCustom sender result gas: ${result.gas}');
    
  } finally {
    chainweb.close();
  }
}
```

### Sending Transactions

```dart
import 'package:dart_pact/dart_pact.dart';

void sendTransactionExample() async {
  final chainweb = ChainwebTestnet();
  await chainweb.connect();
  
  try {
    final chain = chainweb.chain(0)!;
    final signer = KdaSigner.create();
    
    print('=== Sending Transaction ===');
    
    // Create command
    final cmd = chain.createCommand(
      '(+ 1 2)',
      sender: signer.kAccount,
    );
    
    cmd.addSigner(signer, [SignerCapability('coin.GAS')]);
    
    // Send (note: will likely fail without funds)
    try {
      final keys = await chain.send([cmd]);
      print('Request keys: ${keys.keys}');
      
      // Poll for result
      final results = await chain.poll(keys);
      for (final key in results.keys) {
        final result = results[key]!;
        print('Result for $key: ${result.successful}');
      }
    } catch (e) {
      print('Expected error (no funds): $e');
    }
    
  } finally {
    chainweb.close();
  }
}
```

### Polling for Results

```dart
import 'package:dart_pact/dart_pact.dart';

void pollingExample() async {
  final chainweb = ChainwebTestnet();
  await chainweb.connect();
  
  try {
    final chain = chainweb.chain(0)!;
    
    print('=== Polling Methods ===');
    
    // Example request key (43 characters)
    final requestKey = 'example-request-key-1234567890123456789AB';
    final keys = RequestKeysList([requestKey]);
    
    // poll() - Returns available results immediately
    print('Using poll() - returns immediately');
    final pollResults = await chain.poll(keys);
    print('Results available: ${pollResults.keys.length}');
    
    // pollUntil() - Waits until all results are available
    // Note: This will wait indefinitely for the example key
    // In practice, use with real request keys
    print('\npolling would wait for all results...');
    
  } finally {
    chainweb.close();
  }
}
```

### Listening for Results

```dart
import 'package:dart_pact/dart_pact.dart';

void listenExample() async {
  final chainweb = ChainwebTestnet();
  await chainweb.connect();
  
  try {
    final chain = chainweb.chain(0)!;
    
    print('=== Listen for Result ===');
    
    // Listen can be called with:
    // - ListenCommand
    // - String (request key)
    // - PactCommand
    
    final requestKey = 'example-request-key-1234567890123456789AB';
    
    try {
      final result = await chain.listen(requestKey);
      print('Result: ${result?.successful}');
    } catch (e) {
      print('Expected error (key does not exist): $e');
    }
    
  } finally {
    chainweb.close();
  }
}
```

### SPV Proofs

```dart
import 'package:dart_pact/dart_pact.dart';

void spvExample() async {
  final chainweb = ChainwebTestnet();
  await chainweb.connect();
  
  try {
    print('=== SPV Proof ===');
    
    // SPV is used for cross-chain transfers
    // You need a result from a source chain that yields to a target chain
    
    final sourceChain = chainweb.chain(0)!;
    final targetChain = chainweb.chain(1)!;
    
    // Create SPV request manually
    final requestKey = 'example-request-key-1234567890123456789AB';
    final spvReq = SpvRequest(requestKey, 1);
    
    try {
      // Get SPV proof (will fail without actual cross-chain tx)
      final proof = await targetChain.spv(spvReq);
      print('SPV proof: $proof');
    } catch (e) {
      print('Expected error (no cross-chain tx): $e');
    }
    
    // spvUntil() waits until proof is available
    print('\nspvUntil() would wait for proof to be available');
    
  } finally {
    chainweb.close();
  }
}
```

### Listing Modules

```dart
import 'package:dart_pact/dart_pact.dart';

void listModulesExample() async {
  final chainweb = ChainwebTestnet();
  await chainweb.connect();
  
  try {
    final chain = chainweb.chain(0)!;
    
    print('=== List All Modules ===');
    final allModules = await chain.listModules();
    print('Total modules: ${allModules.length}');
    print('First 5 modules: ${allModules.take(5).toList()}');
    
    print('\n=== List Modules by Namespace ===');
    final coinModules = await chain.listModules(namespace: 'coin');
    print('Coin namespace modules: $coinModules');
    
    // Try other namespaces
    final freeModules = await chain.listModules(namespace: 'free');
    print('Free namespace modules count: ${freeModules.length}');
    
  } finally {
    chainweb.close();
  }
}
```

---

## Common Utilities

### Base64 Encoding

```dart
import 'package:dart_pact/dart_pact.dart';
import 'dart:typed_data';

void base64Example() {
  print('=== Base64 URL-safe Encoding ===');
  
  // Encode string
  final text = 'Hello, Kadena!';
  final encoded = b64Encode(text);
  print('Encoded: $encoded');
  print('No padding: ${!encoded.contains('=')}');
  
  // Encode bytes
  final bytes = Uint8List.fromList([1, 2, 3, 4, 5]);
  final encodedBytes = b64Encode(bytes);
  print('Encoded bytes: $encodedBytes');
  
  // Decode
  final decoded = b64Decode(encoded);
  final decodedText = String.fromCharCodes(decoded);
  print('Decoded: $decodedText');
  print('Match: ${text == decodedText}');
}
```

### Hashing

```dart
import 'package:dart_pact/dart_pact.dart';
import 'dart:typed_data';

void hashingExample() {
  print('=== BLAKE2b-256 Hashing ===');
  
  // Hash bytes
  final data = Uint8List.fromList('test data'.codeUnits);
  final hash = kHash(data);
  
  print('Hash length: ${hash.length} bytes');
  print('Hash (first 8 bytes): ${hash.sublist(0, 8)}');
  
  // Hash and encode as base64
  final hashB64 = kHashB64(data);
  print('Hash (base64): $hashB64');
  
  // Verify deterministic
  final hash2 = kHashB64(data);
  print('Hashes match: ${hashB64 == hash2}');
}
```

---

## Advanced Use Cases

### Complete Transfer Transaction

```dart
import 'package:dart_pact/dart_pact.dart';

void completeTransferExample() async {
  final chainweb = ChainwebTestnet();
  await chainweb.connect();
  
  try {
    final chain = chainweb.chain(0)!;
    
    // Create sender and receiver signers
    final sender = KdaSigner.create();
    final receiver = KdaSigner.create();
    
    print('=== Complete Transfer Transaction ===');
    print('Sender: ${sender.kAccount}');
    print('Receiver: ${receiver.kAccount}');
    
    // Build transfer command
    final transferCode = '''
      (coin.transfer 
        "${sender.kAccount}" 
        "${receiver.kAccount}" 
        1.0)
    ''';
    
    final cmd = chain.createCommand(
      transferCode,
      sender: sender.kAccount,
      gasLimit: 600,
      gasPrice: 0.0000001,
    );
    
    // Add sender signature with capabilities
    cmd.addSigner(sender, [
      SignerCapability('coin.GAS'),
      SignerCapability('coin.TRANSFER', [
        sender.kAccount,
        receiver.kAccount,
        1.0,
      ]),
    ]);
    
    print('\nCommand hash: ${cmd.hash}');
    print('Gas limit: ${cmd.meta.gasLimit}');
    
    // First, test locally
    print('\n=== Testing Locally ===');
    try {
      final localResult = await chain.local(cmd);
      print('Local test: ${localResult.successful ? 'SUCCESS' : 'FAILED'}');
      if (!localResult.successful) {
        print('Error: ${localResult.error}');
      }
    } catch (e) {
      print('Local test error (expected without funds): $e');
    }
    
    // To actually send:
    // final keys = await chain.send([cmd]);
    // final results = await chain.pollUntil(keys);
    
  } finally {
    chainweb.close();
  }
}
```

### Cross-Chain Transfer

```dart
import 'package:dart_pact/dart_pact.dart';

void crossChainTransferExample() async {
  final chainweb = ChainwebTestnet();
  await chainweb.connect();
  
  try {
    print('=== Cross-Chain Transfer Example ===');
    
    final sourceChain = chainweb.chain(0)!;
    final targetChain = chainweb.chain(1)!;
    
    final sender = KdaSigner.create();
    final receiver = KdaSigner.create();
    
    print('Source chain: ${sourceChain.chainId}');
    print('Target chain: ${targetChain.chainId}');
    print('Sender: ${sender.kAccount}');
    print('Receiver: ${receiver.kAccount}');
    
    // Step 1: Initiate cross-chain transfer
    print('\n=== Step 1: Initiate Transfer ===');
    
    final transferCode = '''
      (coin.transfer-crosschain
        "${sender.kAccount}"
        "${receiver.kAccount}"
        (read-keyset "receiver-ks")
        "${targetChain.chainId}"
        1.0)
    ''';
    
    final cmd = sourceChain.createCommand(
      transferCode,
      sender: sender.kAccount,
    );
    
    // Add keyset to data
    if (cmd.payload is ExecPayload) {
      (cmd.payload as ExecPayload).data!['receiver-ks'] = {
        'keys': [receiver.pubKey],
        'pred': 'keys-all',
      };
    }
    
    cmd.addSigner(sender, [
      SignerCapability('coin.GAS'),
      SignerCapability('coin.TRANSFER_XCHAIN', [
        sender.kAccount,
        receiver.kAccount,
        1.0,
        targetChain.chainId,
      ]),
    ]);
    
    print('Initiate command hash: ${cmd.hash}');
    
    // Would send and get result:
    // final keys = await sourceChain.send([cmd]);
    // final results = await sourceChain.pollUntil(keys);
    // final result = results[keys.keys.first]!;
    
    // Step 2: Get SPV proof (after step 1 succeeds)
    print('\n=== Step 2: Get SPV Proof ===');
    print('Would call: await targetChain.spvUntil(result)');
    
    // Step 3: Continue on target chain
    print('\n=== Step 3: Continue on Target Chain ===');
    
    // Would create continuation:
    // final contCmd = PactCommand.createContinuation(
    //   contResult: result,
    //   proof: proof,
    //   networkId: chainweb.networkId!,
    //   sender: receiver.kAccount,
    // );
    
    print('Cross-chain transfer requires 3 steps:');
    print('1. Initiate on source chain');
    print('2. Get SPV proof');
    print('3. Continue on target chain');
    
  } finally {
    chainweb.close();
  }
}
```

### Multi-Signature Transaction

```dart
import 'package:dart_pact/dart_pact.dart';

void multiSigExample() async {
  final chainweb = ChainwebTestnet();
  await chainweb.connect();
  
  try {
    print('=== Multi-Signature Transaction ===');
    
    final chain = chainweb.chain(0)!;
    
    // Create multiple signers
    final signer1 = KdaSigner.create();
    final signer2 = KdaSigner.create();
    final signer3 = KdaSigner.create();
    
    print('Signer 1: ${signer1.pubKey}');
    print('Signer 2: ${signer2.pubKey}');
    print('Signer 3: ${signer3.pubKey}');
    
    // Define keyset requiring 2 of 3 signatures
    final multiSigKeyset = {
      'keys': [
        signer1.pubKey,
        signer2.pubKey,
        signer3.pubKey,
      ],
      'pred': 'keys-2', // Requires 2 signatures
    };
    
    // Create command
    final code = '''
      (define-keyset "multisig-ks" (read-keyset "multisig-ks"))
      (coin.transfer-create
        "sender-account"
        "receiver-account"
        (read-keyset "multisig-ks")
        10.0)
    ''';
    
    final cmd = chain.createCommand(
      code,
      sender: 'sender-account',
    );
    
    // Add keyset to command data
    if (cmd.payload is ExecPayload) {
      (cmd.payload as ExecPayload).data!['multisig-ks'] = multiSigKeyset;
    }
    
    // Add two signers (satisfying 2-of-3 requirement)
    cmd.addSigner(signer1);
    cmd.addSigner(signer2);
    
    print('\nNumber of signers: ${cmd.sigs.length}');
    print('Command hash: ${cmd.hash}');
    
    print('\nThis transaction would require 2 signatures to execute');
    
  } finally {
    chainweb.close();
  }
}
```

### Gas Station Pattern

```dart
import 'package:dart_pact/dart_pact.dart';

void gasStationExample() async {
  final chainweb = ChainwebTestnet();
  await chainweb.connect();
  
  try {
    print('=== Gas Station Pattern ===');
    
    final chain = chainweb.chain(0)!;
    
    // Gas station pays for user's gas
    final gasStation = KdaSigner.create();
    final user = KdaSigner.create();
    
    print('Gas Station: ${gasStation.kAccount}');
    print('User: ${user.kAccount}');
    
    // User's transaction
    final userTxCode = '(coin.transfer "${user.kAccount}" "receiver" 1.0)';
    
    final cmd = chain.createCommand(
      userTxCode,
      sender: gasStation.kAccount, // Gas station pays
      gasLimit: 700,
    );
    
    // Gas station signs for gas
    cmd.addSigner(gasStation, [
      SignerCapability('coin.GAS'),
    ]);
    
    // User signs for transfer
    cmd.addSigner(user, [
      SignerCapability('coin.TRANSFER', [
        user.kAccount,
        'receiver',
        1.0,
      ]),
    ]);
    
    print('\nSender (gas payer): ${cmd.meta.sender}');
    print('Number of signers: ${cmd.sigs.length}');
    print('Gas station covers gas fees for user transaction');
    
  } finally {
    chainweb.close();
  }
}
```

### Error Recovery and Retry

```dart
import 'package:dart_pact/dart_pact.dart';

void errorRecoveryExample() async {
  final chainweb = ChainwebTestnet();
  await chainweb.connect();
  
  try {
    final chain = chainweb.chain(0)!;
    
    print('=== Error Recovery Example ===');
    
    // Retry logic for network errors
    Future<PactResult?> sendWithRetry(
      PactCommand cmd,
      {int maxRetries = 3}
    ) async {
      for (var i = 0; i < maxRetries; i++) {
        try {
          final keys = await chain.send([cmd]);
          final results = await chain.pollUntil(keys);
          return results[keys.keys.first];
        } on KadenaTimeoutError {
          print('Timeout, retrying... (${i + 1}/$maxRetries)');
          if (i == maxRetries - 1) rethrow;
          await Future.delayed(Duration(seconds: 2));
        } on KadenaThrottlingError {
          print('Throttled, waiting... (${i + 1}/$maxRetries)');
          if (i == maxRetries - 1) rethrow;
          await Future.delayed(Duration(seconds: 5));
        }
      }
      return null;
    }
    
    // Test with a command
    final cmd = chain.createCommand('(+ 1 2)');
    
    try {
      final result = await sendWithRetry(cmd);
      print('Result: ${result?.successful}');
    } catch (e) {
      print('Failed after retries: $e');
    }
    
  } finally {
    chainweb.close();
  }
}
```

---

## Running the Examples

To run these examples:

1. Save any example to a `.dart` file
2. Add the imports at the top:
   ```dart
   import 'package:dart_pact/dart_pact.dart';
   ```
3. Run with:
   ```bash
   dart run your_example.dart
   ```

## Notes

- Most network operations require actual funds in accounts
- Many examples will fail with "account does not exist" or similar errors
- Use testnet for experiments
- Always close connections with `chainweb.close()`
- Handle exceptions appropriately in production code

## Additional Resources

- [README_DART.md](README_DART.md) - Complete documentation
- [QUICKSTART.md](QUICKSTART.md) - Quick start guide
- [PROJECT_SUMMARY.md](PROJECT_SUMMARY.md) - Architecture details
