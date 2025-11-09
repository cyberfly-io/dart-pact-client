/// ChainWeaver wallet support
library;

import 'dart:typed_data';
import 'dart:io';
import 'dart:convert';
import 'package:convert/convert.dart';
import 'kadena_keys.dart';
import 'kadena_exceptions.dart';

const String frontendStorageVersion = 'StoreFrontend_Version';
const String bipStorageVersion = 'BIPStorage_Version';
const String bipStorageData = 'BIPStorage_Data';
const String frontendStorageData = 'StoreFrontend_Data';
const String bipStorageRootKey = 'BIPStorage_RootKey';
const String frontendStorageWalletKeys = 'StoreFrontend_Wallet_Keys';

const Set<int> supportedFrontendStorageVersion = {1};
const Set<int> supportedBipStorageVersion = {0};

/// ChainWeaver wallet file handler
class ChainWeaverWallet {
  final Map<dynamic, SigningKey> _keys = {};
  late Map<String, dynamic> _raw;

  ChainWeaverWallet(String filename) {
    _loadFile(filename);
  }

  void _loadFile(String filename) {
    try {
      final file = File(filename);
      final content = file.readAsStringSync();
      _raw = json.decode(content) as Map<String, dynamic>;
    } catch (e) {
      throw ChainWeaverWalletError('Failed to load wallet file: $e');
    }

    // Check versions
    for (final entry in [
      (bipStorageVersion, supportedBipStorageVersion),
      (frontendStorageVersion, supportedFrontendStorageVersion),
    ]) {
      final topic = entry.$1;
      final supported = entry.$2;

      if (!_raw.containsKey(topic)) {
        throw ChainWeaverWalletError('Missing topic: $topic in wallet');
      }

      final version = _raw[topic] as int;
      if (!supported.contains(version)) {
        throw ChainWeaverWalletError('$topic: $version not supported');
      }
    }

    // Sanity check
    loadMasterKey();
  }

  dynamic _loadElement(String topic, String name) {
    if (!_raw.containsKey(topic)) {
      throw ChainWeaverWalletError('Missing topic: $topic in wallet');
    }

    final topicData = _raw[topic] as List;
    for (final item in topicData) {
      final entry = item as List;
      final entryName = (entry[0] as List)[0];
      if (entryName == name) {
        return entry[1];
      }
    }

    throw ChainWeaverWalletError('Missing element: $name in $topic in wallet');
  }

  String loadMasterKey() {
    return _loadElement(bipStorageData, bipStorageRootKey) as String;
  }

  List loadWalletKeys() {
    return _loadElement(frontendStorageData, frontendStorageWalletKeys) as List;
  }

  void importMasterKey(String password) {
    final keyHex = loadMasterKey();
    final key = Uint8List.fromList(hex.decode(keyHex));

    try {
      // We don't actually need to store the master key for basic operations
      final _ = SigningKey.fromEncrypted(key, password);
    } catch (e) {
      throw ChainWeaverWalletPasswordError('Failed to decrypt master key: $e');
    }
  }

  void importWalletKeys(String password) {
    final walletKeys = loadWalletKeys();

    for (final item in walletKeys) {
      final entry = item as List;
      final idx = entry[0] as int;
      final data = entry[1] as Map;
      final pair = data['pair'] as Map;
      final privateKey = pair['private'] as String;

      final sk = Uint8List.fromList(hex.decode(privateKey));

      try {
        final key = SigningKey.fromEncrypted(sk, password);
        _keys[idx] = key;
        _keys[key.verifyKey] = key;
      } catch (e) {
        throw ChainWeaverWalletPasswordError(
            'Failed to decrypt wallet key: $e');
      }
    }
  }

  void decryptWallet(String password) {
    importMasterKey(password);

    try {
      importWalletKeys(password);
    } catch (e) {
      if (e is ChainWeaverWalletPasswordError) {
        throw ChainWeaverWalletError('Error in wallet keys decrypt');
      }
      rethrow;
    }
  }

  SigningKey getKey(int idx) {
    if (!_keys.containsKey(idx)) {
      throw ChainWeaverWalletError('Key does not exist');
    }
    return _keys[idx]!;
  }

  int get length => _keys.length ~/ 2;

  Iterable<SigningKey> get keys sync* {
    for (var i = 0; i < length; i++) {
      yield _keys[i]!;
    }
  }
}
