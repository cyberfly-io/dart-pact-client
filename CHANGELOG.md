# Changelog

## 0.1.1

### Initial Dart Port

- ✅ Complete port from Python (pyPact) to Dart
- ✅ Ed25519 signing and verification
- ✅ ChaCha20 encryption for wallet support
- ✅ ChainWeaver wallet file support
- ✅ Plain key file support (YAML format)
- ✅ Full Pact REST API implementation
- ✅ Chainweb network client (Mainnet & Testnet)
- ✅ Command creation and signing
- ✅ Local execution (read-only queries)
- ✅ Transaction submission and polling
- ✅ SPV proof support for cross-chain transfers
- ✅ Continuation support for multi-step transactions
- ✅ Module listing
- ✅ Comprehensive error handling
- ✅ Examples and documentation

### Known Limitations

- No rate limiting implementation (Python version uses aiolimiter)
- JSON schema validation is simplified
- No BLAKE2b support in standard Dart (using SHA256 for now)

### Differences from Python Version

- Async/await API instead of asyncio
- Uses `http` package instead of aiohttp
- Uses standard Dart crypto libraries
- Simplified PBKDF2 implementation
