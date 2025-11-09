/// Chainweb network client
library;

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'pact_rest_api.dart';
import 'pact_result.dart';
import 'kadena_exceptions.dart';

const String defaultSender = 'dartKadena';

String _urljoin(List<String> parts) => parts.join('/');

class KadenaChain {
  final Chainweb _kad;
  final int chainId;

  KadenaChain(this._kad, this.chainId);

  String get chainUrl => _urljoin([
        _kad.apiUrl,
        _kad.networkId!,
        'chain',
        chainId.toString(),
      ]);

  String get pactUrl => _urljoin([chainUrl, 'pact']);

  String get apiUrl => _urljoin([pactUrl, 'api', 'v1']);

  http.Client get session => _kad.client;

  String get netId => _kad.networkId!;

  Future<String> _request(
    String reqType,
    String dataIn, {
    bool isApi = true,
    Duration timeout = const Duration(seconds: 600),
  }) async {
    final url = isApi ? apiUrl : pactUrl;
    final endpoint = _urljoin([url, reqType]);
    final startTime = DateTime.now();

    while (true) {
      try {
        final response = await session.post(
          Uri.parse(endpoint),
          headers: {'Content-Type': 'application/json'},
          body: dataIn,
        );

        if (response.statusCode == 200) {
          return response.body;
        } else if (response.statusCode == 400) {
          throw KadenaInvalidRequestError(
            'Request Error=${response.statusCode}/${response.body}',
          );
        } else if (response.statusCode == 503) {
          // Throttling - wait and retry
          await Future.delayed(const Duration(milliseconds: 500));
          continue;
        } else if (response.statusCode == 504) {
          // Timeout - retry immediately
          await Future.delayed(Duration.zero);
          continue;
        } else {
          throw KadenaChainError(
            'HTTP Request code=${response.statusCode}/${response.reasonPhrase}',
          );
        }
      } catch (e) {
        if (e is KadenaChainError) rethrow;
        throw KadenaChainError('Network error: $e');
      }
    }
  }

  PactCommand createCommand(
    String pactCode, {
    String? sender,
    int? gasLimit,
    double? gasPrice,
  }) {
    return PactCommand.create(
      pactCode: pactCode,
      chain: chainId,
      networkId: netId,
      sender: sender ?? defaultSender,
      gasLimit: gasLimit,
      gasPrice: gasPrice,
    );
  }

  Future<PactResult> local(
    dynamic cmdIn, {
    String? sender,
    int? gasLimit,
    double? gasPrice,
  }) async {
    PactCommand cmd;
    if (cmdIn is String) {
      cmd = createCommand(
        cmdIn,
        sender: sender,
        gasLimit: gasLimit,
        gasPrice: gasPrice,
      );
    } else {
      cmd = cmdIn as PactCommand;
    }

    final response = await _request('local', cmd.json);
    return PactResult.fromJson(response);
  }

  Future<dynamic> localResult(
    dynamic cmdIn, {
    String? sender,
    int? gasLimit,
    double? gasPrice,
  }) async {
    final resp = await local(
      cmdIn,
      sender: sender,
      gasLimit: gasLimit,
      gasPrice: gasPrice,
    );

    if (resp.successful) {
      return resp.result;
    } else {
      throw KadenaChainError(resp.error.toString());
    }
  }

  Future<RequestKeysList> send(List<PactCommand> commands) async {
    final cl = PactCommandList(commands);
    final response = await _request('send', cl.json);
    return RequestKeysList.fromJson(response);
  }

  Future<PactResultList> poll(RequestKeysList keys) async {
    final response = await _request('poll', keys.json);
    return PactResultList.fromJson(response);
  }

  Future<PactResultList> pollUntil(
    RequestKeysList keys, {
    Duration pollInterval = const Duration(seconds: 2),
  }) async {
    while (true) {
      final prl = await poll(keys);

      var allPresent = true;
      for (final key in keys.keys) {
        if (!prl.contains(key)) {
          allPresent = false;
          break;
        }
      }

      if (allPresent) {
        return prl;
      }

      await Future.delayed(pollInterval);
    }
  }

  Future<Map<String, dynamic>> spv(dynamic data) async {
    SpvRequest request;
    if (data is PactResult) {
      request = SpvRequest.createFromResult(data);
    } else {
      request = data as SpvRequest;
    }

    final response = await _request('spv', request.json, isApi: false);
    return jsonDecode(response) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> spvUntil(
    dynamic data, {
    Duration pollInterval = const Duration(seconds: 2),
  }) async {
    while (true) {
      try {
        return await spv(data);
      } on KadenaInvalidRequestError {
        await Future.delayed(pollInterval);
      }
    }
  }

  Future<PactResult?> listen(
    dynamic arg, {
    int maxRetries = 10,
  }) async {
    ListenCommand requestKey;

    if (arg is ListenCommand) {
      requestKey = arg;
    } else if (arg is String) {
      requestKey = ListenCommand(arg);
    } else if (arg is PactCommand) {
      requestKey = arg.listenCmd;
    } else {
      throw ArgumentError('Invalid argument type');
    }

    for (var i = 0; i < maxRetries; i++) {
      try {
        final response = await _request('listen', requestKey.json);
        return PactResult.fromJson(response);
      } on KadenaTimeoutError {
        // Timeout - retry
        continue;
      }
    }

    return null;
  }

  Future<List<String>> listModules({String? namespace}) async {
    final data = await localResult('(list-modules)');
    final modules = (data as List).cast<String>();

    if (namespace == null) {
      return modules;
    } else {
      return modules.where((m) {
        final parts = m.split('.');
        if (parts.length == 1) return namespace == '.';
        return parts[0] == namespace;
      }).toList();
    }
  }
}

class Chainweb {
  static const String name = 'Kadena';
  static const double minimumGasPrice = 0.0;

  final String? server;
  late http.Client client;
  String? apiVersion;
  String? networkId;
  final Map<int, KadenaChain> chains = {};

  Chainweb(this.server);

  String get apiUrl => _urljoin([server!, 'chainweb', apiVersion!]);

  Future<void> connect() async {
    client = http.Client();
    try {
      await _updateInfo();
    } catch (e) {
      client.close();
      rethrow;
    }
  }

  void close() {
    client.close();
  }

  Future<void> _updateInfo() async {
    if (server == null) {
      throw KadenaChainError('Server undefined');
    }

    try {
      final response = await client.get(Uri.parse(_urljoin([server!, 'info'])));

      if (response.statusCode != 200) {
        throw KadenaChainError(
          'HTTP Request code=${response.statusCode}/${response.reasonPhrase}',
        );
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      apiVersion = data['nodeApiVersion'] as String;
      networkId = data['nodeVersion'] as String;

      final chainsList = (data['nodeChains'] as List)
          .map((c) => int.parse(c.toString()))
          .toList()
        ..sort();

      for (final i in chainsList) {
        chains[i] = KadenaChain(this, i);
      }
    } catch (e) {
      if (e is KadenaChainError) rethrow;
      throw KadenaChainError('Failed to update info: $e');
    }
  }

  @override
  String toString() {
    var str = name;
    if (networkId != null) str += '/$networkId';
    if (server != null) str += '($server)';
    return str;
  }

  KadenaChain? chain(int id) => chains[id];
}

class ChainwebMainnet extends Chainweb {
  static const String nameStr = 'Kadena Mainnet';
  static const double minimumGasPriceValue = 1e-8;

  ChainwebMainnet() : super('https://api.chainweb.com');
}

class ChainwebTestnet extends Chainweb {
  static const String nameStr = 'Kadena Testnet';
  static const double minimumGasPriceValue = 1e-9;

  ChainwebTestnet() : super('https://api.testnet.chainweb.com');
}
