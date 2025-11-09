# Dart Pact - Project Summary

## Overview

This is a complete Dart port of the pyPact Python library for interacting with the Kadena blockchain network. The library provides a pure Dart implementation with no native dependencies.

## Project Structure

```
dart_pact/
├── lib/
│   ├── dart_pact.dart                 # Main library export
│   └── src/
│       ├── chainweb.dart              # Chainweb network client
│       ├── chainweaver_wallet.dart    # ChainWeaver wallet support
│       ├── kadena_common.dart         # Common utilities (base64, hashing)
│       ├── kadena_exceptions.dart     # Exception types
│       ├── kadena_keys.dart           # Key management (SigningKey, VerifyKey)
│       ├── pact_errors.dart           # Pact error types
│       ├── pact_rest_api.dart         # Pact API commands
│       ├── pact_result.dart           # Result parsing
│       ├── signers.dart               # Transaction signers
│       └── crypto/
│           ├── chacha20.dart          # ChaCha20 encryption
│           ├── ed25519_basic.dart     # Ed25519 curve operations
│           └── ed25519_eddsa.dart     # Ed25519 signatures
├── example/
│   ├── query_balance.dart             # Query account balance example
│   └── create_key.dart                # Create key pair example
├── test/
│   └── dart_pact_test.dart            # Unit tests
├── pubspec.yaml                        # Package configuration
├── README_DART.md                      # Documentation
└── CHANGELOG.md                        # Version history
```

## Key Components

### Cryptographic Layer

1. **Ed25519 Implementation** (`ed25519_basic.dart`, `ed25519_eddsa.dart`)
   - Pure Dart implementation of Ed25519 elliptic curve
   - Signature generation and verification
   - Key generation from seeds
   - Extended key support

2. **ChaCha20 Encryption** (`chacha20.dart`)
   - ChaCha20 stream cipher implementation
   - Used for wallet encryption/decryption
   - PBKDF2 key derivation

### Key Management

3. **Key Classes** (`kadena_keys.dart`)
   - `SigningKey`: Ed25519 signing key with seed or extended key
   - `VerifyKey`: Public key for signature verification
   - Key encryption/decryption with password
   - Key generation and serialization

4. **Signers** (`signers.dart`)
   - `KdaSigner`: Kadena transaction signer
   - File-based key storage (YAML format)
   - ChainWeaver wallet integration
   - K-account address derivation

5. **ChainWeaver Wallet** (`chainweaver_wallet.dart`)
   - Load and decrypt ChainWeaver wallet files
   - Support for BIP storage and frontend storage
   - Multiple key management
   - Password-protected key extraction

### Pact Layer

6. **REST API** (`pact_rest_api.dart`)
   - `PactCommand`: Command builder
   - `PactPayload`: Exec and continuation payloads
   - `PactPublicMeta`: Transaction metadata
   - `SignerCapability`: Capability specifications
   - Request/response serialization

7. **Results** (`pact_result.dart`)
   - `PactResult`: Single transaction result
   - `PactResultList`: Multiple results
   - `PactEvent`: Event parsing
   - Result metadata and continuation support

8. **Errors** (`pact_errors.dart`)
   - Typed error handling (EvalError, ArgsError, etc.)
   - Error to exception conversion
   - Call stack preservation

### Network Layer

9. **Chainweb Client** (`chainweb.dart`)
   - `Chainweb`: Base network client
   - `ChainwebMainnet`: Mainnet connection
   - `ChainwebTestnet`: Testnet connection
   - `KadenaChain`: Per-chain operations
   - HTTP request handling with retry logic
   - Throttling and timeout handling

### Utilities

10. **Common Functions** (`kadena_common.dart`)
    - Base64 URL-safe encoding/decoding
    - BLAKE2b-256 hashing
    - Byte conversions

11. **Exceptions** (`kadena_exceptions.dart`)
    - Comprehensive exception hierarchy
    - Specific error types for different failures

## Features Implemented

✅ **Complete Feature Parity with Python Version**:
- Ed25519 signing and verification
- ChaCha20 encryption for wallets
- ChainWeaver wallet support
- Plain key files (YAML)
- Local execution (read-only queries)
- Transaction submission
- Transaction polling
- SPV proofs for cross-chain transfers
- Continuation support
- Module listing
- Comprehensive error handling

## Usage Patterns

### Basic Query
```dart
final chainweb = ChainwebTestnet();
await chainweb.connect();
final chain = chainweb.chain(0)!;
final result = await chain.localResult('(coin.get-balance "k:account")');
```

### Send Transaction
```dart
final cmd = chain.createCommand('(coin.transfer "a" "b" 1.0)');
cmd.addSigner(signer, [SignerCapability('coin.TRANSFER', ['a', 'b', 1.0])]);
final keys = await chain.send([cmd]);
final results = await chain.pollUntil(keys);
```

### Cross-Chain Transfer
```dart
// Step 1: Initiate on source chain
final result = await sourceChain.send([cmd]);
// Step 2: Get SPV proof
final proof = await targetChain.spvUntil(result);
// Step 3: Continue on target chain
final contCmd = PactCommand.createContinuation(...);
await targetChain.send([contCmd]);
```

## Dependencies

- `http`: HTTP client for network requests
- `crypto`: SHA-512 for PBKDF2 and Ed25519
- `convert`: Hex encoding/decoding
- `yaml`: YAML file support
- `collection`: Utility collections
- `pointycastle`: BLAKE2b hashing

## Testing

Run tests with:
```bash
dart test
```

## Performance Considerations

1. **Pure Dart Crypto**: All cryptographic operations are in pure Dart
2. **Async/Await**: Non-blocking I/O for network operations
3. **No Rate Limiting**: Unlike Python version, rate limiting needs to be added if required
4. **HTTP Connection Reuse**: Uses persistent HTTP client

## Known Limitations

1. **No Built-in Rate Limiting**: Python version uses aiolimiter; Dart version requires manual implementation
2. **Simplified JSON Validation**: Python uses fastjsonschema; Dart uses basic validation
3. **No Connection Pooling**: Uses single HTTP client per Chainweb instance

## Migration from Python

Key differences when migrating from pyPact:

| Python | Dart |
|--------|------|
| `async with Kadena()` | `await chainweb.connect()` + `chainweb.close()` |
| `asyncio.run(main())` | `void main() async { ... }` |
| `HexBytes` | `Uint8List` |
| `simplejson` | `dart:convert` |
| `aiohttp` | `package:http` |
| `.encode('ascii')` | `ascii.encode()` |

## Future Enhancements

Potential additions:
- [ ] Rate limiting support
- [ ] Connection pooling
- [ ] WebSocket support
- [ ] More comprehensive JSON schema validation
- [ ] Performance optimizations for crypto operations
- [ ] Additional examples and tutorials
- [ ] Integration tests with live networks

## License

Inherits license from original pyPact project.

## Credits

Original Python implementation: [pyPact](https://github.com/CryptoPascal31/pyPact) by CryptoPascal31
