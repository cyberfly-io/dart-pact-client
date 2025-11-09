/// Pact result types and parsing
library;

import 'dart:convert';
import 'pact_errors.dart';
import 'kadena_exceptions.dart';
import 'pact_rest_api.dart';

class PactEvent {
  final String name;
  final List<dynamic> params;
  final String module;

  PactEvent({
    required this.name,
    required this.params,
    required this.module,
  });

  factory PactEvent.fromJson(Map<String, dynamic> json) {
    String mod;
    final moduleData = json['module'];
    if (moduleData is String) {
      mod = moduleData;
    } else if (moduleData is Map) {
      final ns = moduleData['namespace'] as String?;
      final name = moduleData['name'] as String;
      mod = ns != null && ns.isNotEmpty ? '$ns.$name' : name;
    } else {
      throw KadenaJsonException('Invalid module format');
    }

    return PactEvent(
      name: json['name'] as String,
      params: json['params'] as List<dynamic>,
      module: mod,
    );
  }

  @override
  String toString() {
    final paramStr = params.map((p) => p.toString()).join(', ');
    return '$module.$name($paramStr)';
  }
}

class ResultMeta {
  final String? blockHash;
  final int blockHeight;
  final DateTime blockTime;
  final String? prevBlockHash;
  final PactPublicMeta? publicMeta;

  ResultMeta({
    this.blockHash,
    required this.blockHeight,
    required this.blockTime,
    this.prevBlockHash,
    this.publicMeta,
  });

  factory ResultMeta.fromJson(Map<String, dynamic> json) {
    final blockTime = json.containsKey('blockTime')
        ? DateTime.fromMicrosecondsSinceEpoch(json['blockTime'] as int)
        : DateTime.now();

    PactPublicMeta? pubMeta;
    if (json.containsKey('publicMeta')) {
      pubMeta =
          PactPublicMeta.fromDict(json['publicMeta'] as Map<String, dynamic>);
    }

    return ResultMeta(
      blockHash: json['blockHash'] as String?,
      blockHeight: json['blockHeight'] as int? ?? 0,
      blockTime: blockTime,
      prevBlockHash: json['prevBlockHash'] as String?,
      publicMeta: pubMeta,
    );
  }
}

class PactResultContinuation {
  final Map<String, dynamic> continuation;
  final dynamic executed;
  final String pactId;
  final int step;
  final int stepCount;
  final bool stepHasRollback;
  final Map<String, dynamic>? yieldData;
  final Map<String, dynamic>? yieldProvenance;
  final String? yieldSource;

  PactResultContinuation({
    required this.continuation,
    required this.executed,
    required this.pactId,
    required this.step,
    required this.stepCount,
    required this.stepHasRollback,
    this.yieldData,
    this.yieldProvenance,
    this.yieldSource,
  });

  factory PactResultContinuation.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? yieldData;
    Map<String, dynamic>? yieldProvenance;
    String? yieldSource;

    if (json['yield'] != null) {
      final yieldJson = json['yield'] as Map<String, dynamic>;
      yieldData = yieldJson['data'] as Map<String, dynamic>?;
      yieldProvenance = yieldJson['provenance'] as Map<String, dynamic>?;
      yieldSource = yieldJson['source'] as String?;
    }

    return PactResultContinuation(
      continuation: json['continuation'] as Map<String, dynamic>,
      executed: json['executed'],
      pactId: json['pactId'] as String,
      step: json['step'] as int,
      stepCount: json['stepCount'] as int,
      stepHasRollback: json['stepHasRollback'] as bool,
      yieldData: yieldData,
      yieldProvenance: yieldProvenance,
      yieldSource: yieldSource,
    );
  }
}

class PactResult {
  final int gas;
  final String reqKey;
  final List<PactEvent> events;
  final int? txId;
  final PactResultContinuation? continuation;
  final ResultMeta? meta;
  final bool successful;
  final dynamic _result;
  final PactError? error;

  PactResult({
    required this.gas,
    required this.reqKey,
    required this.events,
    this.txId,
    this.continuation,
    this.meta,
    required this.successful,
    dynamic result,
    this.error,
  }) : _result = result;

  factory PactResult.fromJson(dynamic data) {
    Map<String, dynamic> json;

    if (data is String) {
      try {
        json = jsonDecode(data) as Map<String, dynamic>;
      } catch (e) {
        throw KadenaJsonException('Error in JSON syntax: $e');
      }
    } else if (data is Map<String, dynamic>) {
      json = data;
    } else {
      throw KadenaJsonException('Invalid data type');
    }

    if (json.containsKey('status') && json['status'] == 'timeout') {
      throw KadenaTimeoutError();
    }

    final events = (json['events'] as List<dynamic>? ?? [])
        .map((e) => PactEvent.fromJson(e as Map<String, dynamic>))
        .toList();

    PactResultContinuation? cont;
    if (json.containsKey('continuation') && json['continuation'] != null) {
      cont = PactResultContinuation.fromJson(
        json['continuation'] as Map<String, dynamic>,
      );
    }

    ResultMeta? meta;
    if (json.containsKey('metaData') && json['metaData'] != null) {
      meta = ResultMeta.fromJson(json['metaData'] as Map<String, dynamic>);
    }

    final resultData = json['result'] as Map<String, dynamic>;
    final successful = resultData['status'] == 'success';

    dynamic result;
    PactError? error;

    if (successful) {
      result = resultData['data'];
    } else {
      error = PactError.fromJson(resultData['error'] as Map<String, dynamic>);
    }

    return PactResult(
      gas: json['gas'] as int,
      reqKey: json['reqKey'] as String,
      events: events,
      txId: json['txId'] as int?,
      continuation: cont,
      meta: meta,
      successful: successful,
      result: result,
      error: error,
    );
  }

  dynamic get result {
    if (!successful) {
      throw PactResultException('Response not successful');
    }
    return _result;
  }

  bool get canBeContinued => continuation != null;

  @override
  String toString() {
    if (successful) {
      return result.toString();
    } else {
      return error.toString();
    }
  }
}

class PactResultList {
  final Map<String, PactResult> _inner;

  PactResultList(this._inner);

  factory PactResultList.fromJson(dynamic data) {
    Map<String, dynamic> json;

    if (data is String) {
      json = jsonDecode(data) as Map<String, dynamic>;
    } else if (data is Map<String, dynamic>) {
      json = data;
    } else {
      throw KadenaJsonException('Invalid data type');
    }

    final results = <String, PactResult>{};

    for (final entry in json.entries) {
      final key = entry.key;
      final pr = PactResult.fromJson(entry.value);

      if (pr.reqKey != key) {
        throw PactResultException(
          'Invalid result list: Keyed Key=$key != Inside key:${pr.reqKey}',
        );
      }

      results[key] = pr;
    }

    return PactResultList(results);
  }

  bool contains(String key) => _inner.containsKey(key);

  PactResult? operator [](String key) => _inner[key];

  Iterable<String> get keys => _inner.keys;

  Iterable<MapEntry<String, PactResult>> get entries => _inner.entries;

  Iterable<PactResult> get values => _inner.values;
}
