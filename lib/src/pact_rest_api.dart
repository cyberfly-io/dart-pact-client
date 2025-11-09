/// Pact REST API commands and payloads
library;

import 'dart:convert';
import 'dart:typed_data';
import 'kadena_common.dart';
import 'kadena_exceptions.dart';
import 'signers.dart';

const Duration defaultTxTimeOffset = Duration(seconds: 10);

class SignerCapability {
  final String name;
  final List<dynamic> args;

  SignerCapability(this.name, [this.args = const []]);

  Map<String, dynamic> asDict() {
    return {
      'name': name,
      'args': args,
    };
  }
}

abstract class PactPayload {
  String get payloadType;

  Map<String, dynamic> _asInternalDict();

  Map<String, dynamic> asDict() {
    return {payloadType: _asInternalDict()};
  }

  bool isValid();
}

class ExecPayload extends PactPayload {
  @override
  String get payloadType => 'exec';

  final String? code;
  final Map<String, dynamic>? data;

  ExecPayload({this.code, this.data});

  @override
  Map<String, dynamic> _asInternalDict() {
    return {
      'data': data ?? {},
      'code': code ?? '',
    };
  }

  @override
  bool isValid() => code != null;
}

class ContPayload extends PactPayload {
  @override
  String get payloadType => 'cont';

  String? pactId;
  bool rollback = false;
  int? step;
  Map<String, dynamic> data = {};
  dynamic proof;

  ContPayload();

  factory ContPayload.continueFromResult(dynamic result, dynamic proof) {
    final payload = ContPayload();
    payload.pactId = result.continuation.pactId;
    payload.step = result.continuation.step + 1;

    if (payload.step! >= result.continuation.stepCount) {
      throw KadenaInvalidException('Continuation step invalid');
    }

    payload.proof = proof;
    return payload;
  }

  @override
  Map<String, dynamic> _asInternalDict() {
    return {
      'pactId': pactId,
      'rollback': rollback,
      'step': step,
      'data': data,
      'proof': proof,
    };
  }

  @override
  bool isValid() => pactId != null && step != null;
}

class PactPublicMeta {
  static const String defaultSender = 'DartPact';
  static const int defaultGasLimit = 400;
  static const double defaultGasPrice = 1e-8;
  static const int defaultTtl = 12 * 60 * 60;

  PactPublicMeta();

  String? _chainId;
  String? _sender;
  int? _gasLimit;
  double? _gasPrice;
  int? _ttl;
  DateTime? _creationTime;

  String? get chainId => _chainId;
  set chainId(dynamic val) => _chainId = val?.toString();

  String? get sender => _sender;
  set sender(String? val) => _sender = val;

  int? get gasLimit => _gasLimit;
  set gasLimit(int? val) => _gasLimit = val;

  double? get gasPrice => _gasPrice;
  set gasPrice(dynamic val) {
    if (val is num) {
      _gasPrice = val.toDouble();
    } else {
      throw InvalidPactType('Expected number for gasPrice');
    }
  }

  int? get ttl => _ttl;
  set ttl(int? val) => _ttl = val;

  int get creationTime {
    _creationTime ??= DateTime.now().subtract(defaultTxTimeOffset);
    return (_creationTime!.millisecondsSinceEpoch / 1000).floor();
  }

  set creationTime(dynamic val) {
    if (val is DateTime) {
      _creationTime = val;
    } else if (val is int) {
      _creationTime = DateTime.fromMillisecondsSinceEpoch(val * 1000);
    } else {
      throw InvalidPactType('Error in datetime');
    }
  }

  factory PactPublicMeta.basic({
    required dynamic chain,
    String? sender,
    int? gasLimit,
    double? gasPrice,
  }) {
    final meta = PactPublicMeta();
    meta.chainId = chain;
    meta.sender = sender ?? defaultSender;
    meta.gasLimit = gasLimit ?? defaultGasLimit;
    meta.gasPrice = gasPrice ?? defaultGasPrice;
    meta.ttl = defaultTtl;
    return meta;
  }

  factory PactPublicMeta.fromDict(Map<String, dynamic> dct) {
    final meta = PactPublicMeta();
    meta.chainId = dct['chainId'];
    meta.creationTime = dct['creationTime'] ?? 0;
    meta.gasLimit = dct['gasLimit'] ?? 0;
    meta.gasPrice = dct['gasPrice'] ?? 0.0;
    meta.sender = dct['sender'];
    meta.ttl = dct['ttl'] ?? 0;
    return meta;
  }

  bool isValid() {
    return chainId != null &&
        sender != null &&
        gasLimit != null &&
        gasPrice != null &&
        ttl != null;
  }

  Map<String, dynamic> asDict() {
    return {
      'chainId': chainId,
      'sender': sender,
      'gasLimit': gasLimit,
      'gasPrice': gasPrice,
      'ttl': ttl,
      'creationTime': creationTime,
    };
  }
}

class PactCommand {
  PactCommand();

  PactPublicMeta? _meta;
  final List<Signer> _signers = [];
  final List<List<SignerCapability>> _signersCaps = [];
  PactPayload? payload;
  String? _nonce;
  String? networkId;

  PactPublicMeta get meta {
    _meta ??= PactPublicMeta();
    return _meta!;
  }

  set meta(PactPublicMeta val) => _meta = val;

  String get nonce {
    _nonce ??= DateTime.now().toUtc().toIso8601String();
    return _nonce!;
  }

  set nonce(String val) => _nonce = val;

  String get hash {
    final cmdJson = _cmdJson;
    return kHashB64(Uint8List.fromList(utf8.encode(cmdJson)));
  }

  List<Map<String, dynamic>> get sigs {
    final msg = kHash(Uint8List.fromList(utf8.encode(_cmdJson)));
    return _signers.map((signer) {
      final sig = signer.sign(msg);
      return {'sig': _bytesToHex(sig)};
    }).toList();
  }

  String _bytesToHex(Uint8List bytes) {
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  void addSigner(Signer? sig, [List<SignerCapability> caps = const []]) {
    if (sig == null) return;

    final idx = _signers.indexOf(sig);
    if (idx >= 0) {
      _signersCaps[idx].addAll(caps);
    } else {
      _signers.add(sig);
      _signersCaps.add(List.from(caps));
    }
  }

  bool isValid() {
    return meta.isValid() && payload != null && nonce.isNotEmpty;
  }

  Map<String, dynamic> get _cmd {
    final signers = <Map<String, dynamic>>[];
    for (var i = 0; i < _signers.length; i++) {
      final data = _signers[i].asDict();
      if (_signersCaps[i].isNotEmpty) {
        data['clist'] = _signersCaps[i].map((c) => c.asDict()).toList();
      }
      signers.add(data);
    }

    return {
      'networkId': networkId,
      'payload': payload!.asDict(),
      'signers': signers,
      'meta': meta.asDict(),
      'nonce': nonce,
    };
  }

  String get _cmdJson {
    return jsonEncode(_cmd);
  }

  Map<String, dynamic> asDict({bool stringify = true}) {
    return {
      'hash': hash,
      'sigs': sigs,
      'cmd': stringify ? _cmdJson : _cmd,
    };
  }

  String get json {
    return jsonEncode(asDict(stringify: true));
  }

  ListenCommand get listenCmd => ListenCommand(hash);

  factory PactCommand.create({
    required String pactCode,
    required dynamic chain,
    required String networkId,
    String? sender,
    int? gasLimit,
    double? gasPrice,
  }) {
    final cmd = PactCommand();
    cmd.meta = PactPublicMeta.basic(
      chain: chain,
      sender: sender,
      gasLimit: gasLimit,
      gasPrice: gasPrice,
    );
    cmd.networkId = networkId;
    cmd.payload = ExecPayload(code: pactCode);
    return cmd;
  }

  factory PactCommand.createContinuation({
    required dynamic contResult,
    required dynamic proof,
    required String networkId,
    String? sender,
    int? gasLimit,
    double? gasPrice,
  }) {
    final cmd = PactCommand();
    final chain = int.parse(
      contResult.continuation.yieldProvenance['targetChainId'] as String,
    );
    cmd.meta = PactPublicMeta.basic(
      chain: chain,
      sender: sender,
      gasLimit: gasLimit,
      gasPrice: gasPrice,
    );
    cmd.networkId = networkId;
    cmd.payload = ContPayload.continueFromResult(contResult, proof);
    return cmd;
  }
}

class PactCommandList {
  final List<PactCommand> commands;

  PactCommandList(this.commands);

  Map<String, dynamic> asDict({bool stringify = true}) {
    return {
      'cmds': commands.map((c) => c.asDict(stringify: stringify)).toList(),
    };
  }

  String get json => jsonEncode(asDict(stringify: true));

  List<String> get hashes => commands.map((c) => c.hash).toList();
}

class ListenCommand {
  final String _key;

  ListenCommand(String key) : _key = key {
    if (key.length != 43) {
      throw InvalidPactType('Bad Request key format: should be 43 chars');
    }
  }

  Map<String, dynamic> asDict() {
    return {'listen': _key};
  }

  String get json => jsonEncode(asDict());
}

class RequestKeysList {
  final List<String> keys;

  RequestKeysList(this.keys) {
    final pattern = RegExp(r'^(\w|-){43}$');
    for (final key in keys) {
      if (!pattern.hasMatch(key)) {
        throw ArgumentError('Invalid Request Key: $key');
      }
    }
  }

  factory RequestKeysList.fromJson(String jsonStr) {
    final data = jsonDecode(jsonStr) as Map<String, dynamic>;
    final keys = (data['requestKeys'] as List).cast<String>();
    return RequestKeysList(keys);
  }

  Map<String, dynamic> asDict() {
    return {'requestKeys': keys};
  }

  String get json => jsonEncode(asDict());

  bool contains(String key) => keys.contains(key);
}

class SpvRequest {
  final String reqKey;
  final int targetChain;

  SpvRequest(this.reqKey, this.targetChain);

  factory SpvRequest.createFromResult(dynamic result) {
    if (!result.canBeContinued) {
      throw KadenaInvalidException('Result cannot be continued');
    }

    final targetChain = int.parse(
      result.continuation.yieldProvenance['targetChainId'] as String,
    );

    return SpvRequest(result.reqKey, targetChain);
  }

  Map<String, dynamic> asDict() {
    return {
      'requestKey': reqKey,
      'targetChainId': targetChain.toString(),
    };
  }

  String get json => jsonEncode(asDict());
}
