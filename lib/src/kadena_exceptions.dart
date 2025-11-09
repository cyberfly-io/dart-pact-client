/// Kadena and Pact exceptions
library;

class InvalidPactType implements Exception {
  final String message;
  InvalidPactType(this.message);

  @override
  String toString() => 'InvalidPactType: $message';
}

class KadenaInvalidException implements Exception {
  final String message;
  KadenaInvalidException(this.message);

  @override
  String toString() => 'KadenaInvalidException: $message';
}

class KadenaJsonException implements Exception {
  final String message;
  KadenaJsonException(this.message);

  @override
  String toString() => 'KadenaJsonException: $message';
}

class PactResultException implements Exception {
  final String message;
  PactResultException(this.message);

  @override
  String toString() => 'PactResultException: $message';
}

class KadenaChainError implements Exception {
  final String message;
  KadenaChainError(this.message);

  @override
  String toString() => 'KadenaChainError: $message';
}

class KadenaInvalidRequestError extends KadenaChainError {
  KadenaInvalidRequestError(super.message);
}

class KadenaThrottlingError extends KadenaChainError {
  KadenaThrottlingError() : super('Throttling error');
}

class KadenaTimeoutError extends KadenaChainError {
  KadenaTimeoutError() : super('Timeout error');
}

class KadenaKeysError implements Exception {
  final String message;
  KadenaKeysError(this.message);

  @override
  String toString() => 'KadenaKeysError: $message';
}

class ChainWeaverWalletPasswordError implements Exception {
  final String message;
  ChainWeaverWalletPasswordError(this.message);

  @override
  String toString() => 'ChainWeaverWalletPasswordError: $message';
}

class ChainWeaverWalletError implements Exception {
  final String message;
  ChainWeaverWalletError(this.message);

  @override
  String toString() => 'ChainWeaverWalletError: $message';
}
