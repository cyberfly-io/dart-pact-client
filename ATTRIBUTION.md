# Attribution

This project is a Dart port of **pyPact**, the Python Kadena/Pact blockchain client library.

## Original Project

- **Project**: pyPact
- **Author**: CryptoPascal31
- **Repository**: https://github.com/CryptoPascal31/pyPact
- **License**: MIT

## Acknowledgments

Full credit goes to **CryptoPascal31** for the original design, implementation, and documentation of pyPact. This Dart port follows the same architecture and API patterns established in the Python version.

The original pyPact library provided the foundation for:
- Key management and cryptographic operations
- Pact command structure and signing
- Chainweb network interaction patterns
- ChainWeaver wallet integration
- Overall API design

## Differences from Original

While maintaining API compatibility where possible, this Dart port includes:
- Use of Dart's type system and null safety
- Integration with `ed25519_edwards` package for cryptographic operations
- Dart-idiomatic patterns and conventions
- Native Dart async/await for asynchronous operations

## License

This Dart port maintains the same MIT license as the original pyPact project. See the LICENSE file for details.

## Links

- Original Python Library: https://github.com/CryptoPascal31/pyPact
- Kadena Network: https://kadena.io/
- Pact Language: https://pact-language.readthedocs.io/
