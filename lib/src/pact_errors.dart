/// Pact error types and handling
library;

import 'kadena_exceptions.dart';

enum PactErrorType {
  eval('EvalError'),
  args('ArgsError'),
  db('DbError'),
  txFailure('TxFailure'),
  syntax('SyntaxError'),
  gas('GasError');

  const PactErrorType(this.value);
  final String value;

  static PactErrorType fromString(String str) {
    return values.firstWhere(
      (e) => e.value == str,
      orElse: () => throw ArgumentError('Unknown error type: $str'),
    );
  }
}

class PactError {
  final String msg;
  final dynamic info;
  final PactErrorType type;
  final List<dynamic> callStack;

  PactError({
    required this.msg,
    required this.info,
    required this.type,
    required this.callStack,
  });

  factory PactError.fromJson(Map<String, dynamic> json) {
    return PactError(
      msg: json['message'] as String,
      info: json['info'],
      type: PactErrorType.fromString(json['type'] as String),
      callStack: json['callStack'] as List<dynamic>,
    );
  }

  @override
  String toString() => '${type.value}: $msg';

  PactErrorException toException() {
    switch (type) {
      case PactErrorType.eval:
        return EvalErrorException(this);
      case PactErrorType.args:
        return ArgsErrorException(this);
      case PactErrorType.db:
        return DbErrorException(this);
      case PactErrorType.txFailure:
        return TxFailureErrorException(this);
      case PactErrorType.syntax:
        return SyntaxErrorException(this);
      case PactErrorType.gas:
        return GasErrorException(this);
    }
  }
}

class PactErrorException extends PactResultException {
  final PactError pactError;

  PactErrorException(this.pactError) : super(pactError.msg);

  String get message => pactError.msg;
  List<dynamic> get callStack => pactError.callStack;
  dynamic get info => pactError.info;

  @override
  String toString() => pactError.toString();
}

class EvalErrorException extends PactErrorException {
  EvalErrorException(super.pactError);
}

class ArgsErrorException extends PactErrorException {
  ArgsErrorException(super.pactError);
}

class DbErrorException extends PactErrorException {
  DbErrorException(super.pactError);
}

class TxFailureErrorException extends PactErrorException {
  TxFailureErrorException(super.pactError);
}

class SyntaxErrorException extends PactErrorException {
  SyntaxErrorException(super.pactError);
}

class GasErrorException extends PactErrorException {
  GasErrorException(super.pactError);
}
