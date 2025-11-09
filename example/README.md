# Dart Pact Examples

This directory contains example code demonstrating how to use the `dart_pact` library to interact with the Kadena blockchain.

## Examples

### 1. Simple Transfer Example (`simple_transfer_example.dart`)

A minimal example showing the basic pattern for creating and sending a coin transfer transaction.

**Key concepts:**
- Connecting to testnet
- Creating a signing key
- Building a Pact command
- Adding capabilities
- Signing and sending

```bash
dart run example/simple_transfer_example.dart
```

### 2. Coin Transfer Example (`coin_transfer_example.dart`)

A complete, production-ready example replicating the Python pypact coin transfer pattern.

**Features:**
- Uses existing key pair (specify your own)
- Transfer with keyset creation
- Proper capability management
- Error handling
- Transaction polling

```bash
dart run example/coin_transfer_example.dart
```

## Getting Started

1. **Install dependencies:**
   ```bash
   dart pub get
   ```

2. **Review the code:**
   - Start with `simple_transfer_example.dart` for basic concepts
   - Review `coin_transfer_example.dart` for production patterns

3. **Modify for your use:**
   - Replace key pairs with your own
   - Update account names
   - Adjust gas settings as needed

## Security Notes

⚠️ **Never commit private keys to version control!**

In production:
- Load keys from secure environment variables
- Use key management services
- Store encrypted keys with proper access controls

## Common Patterns

### Creating a Signing Key

```dart
// Generate new key
final key = SigningKey.create();

// From existing seed/secret
final key = SigningKey.fromSecret(secretBytes);

// From encrypted key
final key = SigningKey.fromEncrypted(encryptedBytes, password);
```

### Building Pact Commands

```dart
final cmd = PactCommand();
cmd.networkId = 'testnet04';
cmd.nonce = DateTime.now().toIso8601String();

// Execution payload
cmd.payload = ExecPayload(
  code: '(coin.get-balance "k:account")',
  data: {},
);

// Continuation payload
cmd.payload = ContPayload()
  ..pactId = 'pact-id-here'
  ..step = 1
  ..rollback = false;
```

### Adding Capabilities

```dart
// Gas capability (always required)
final gasCap = SignerCapability('coin.GAS', []);

// Transfer capability
final transferCap = SignerCapability(
  'coin.TRANSFER',
  [fromAccount, toAccount, amount],
);

cmd.addCapSigner(signer, [gasCap, transferCap]);
```

### Sending and Polling

```dart
// Send transaction
final result = await chain.send(cmd);
final requestKey = result.requestKeys.first;

// Poll for result
final pollResult = await chain.poll([requestKey]);

// Listen for result
final listenResult = await chain.listen(requestKey);
```

## Network Endpoints

### Testnet
- Network ID: `testnet04`
- API: `https://api.testnet.chainweb.com`
- Explorer: https://explorer.chainweb.com/testnet

### Mainnet
- Network ID: `mainnet01`
- API: `https://api.chainweb.com`
- Explorer: https://explorer.chainweb.com/mainnet

## Resources

- [Kadena Documentation](https://docs.kadena.io/)
- [Pact Language](https://pact-language.readthedocs.io/)
- [Kadena Block Explorer](https://explorer.chainweb.com/)
- [Original Python Library](https://github.com/CryptoPascal31/pyPact)

## Troubleshooting

### "Connection refused"
- Check network connectivity
- Verify the API endpoint is correct
- Ensure testnet/mainnet is running

### "Gas limit exceeded"
- Increase `gasLimit` in metadata
- Typical values: 600-60000

### "Keyset failure"
- Verify capabilities match Pact code
- Check account names are correct
- Ensure all required signers are included

## License

See the main project LICENSE file.
