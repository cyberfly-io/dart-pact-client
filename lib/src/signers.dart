/// Signers for Kadena transactions
library;

import 'dart:typed_data';
import 'dart:io';
import 'package:yaml/yaml.dart';
import 'package:convert/convert.dart';
import 'kadena_keys.dart';
import 'chainweaver_wallet.dart';

/// Base signer interface
abstract class Signer {
  String get scheme;
  String get pubKey;
  String get addr;

  Uint8List sign(Uint8List data);

  Map<String, dynamic> asDict() {
    return {
      'scheme': scheme,
      'pubKey': pubKey,
      'addr': addr,
    };
  }
}

/// Kadena Ed25519 signer
class KdaSigner implements Signer {
  @override
  final String scheme = 'ED25519';

  final SigningKey _key;

  KdaSigner(this._key);

  @override
  Uint8List sign(Uint8List data) {
    return _key.sign(data);
  }

  @override
  Map<String, dynamic> asDict() {
    return {
      'scheme': scheme,
      'pubKey': pubKey,
      'addr': addr,
    };
  }

  bool verify(Uint8List message, Uint8List signature) {
    return _key.verifyKey.verify(message, signature);
  }

  factory KdaSigner.fromEncryptedKey(Uint8List encKey, String password) {
    return KdaSigner(SigningKey.fromEncrypted(encKey, password));
  }

  factory KdaSigner.fromFile(String yamlFile) {
    final file = File(yamlFile);
    final content = file.readAsStringSync();
    final data = loadYaml(content) as Map;

    final secret = hex.decode(data['secret'] as String);
    final public = hex.decode(data['public'] as String);

    return KdaSigner(SigningKey.fromSecret(
      Uint8List.fromList(secret),
      Uint8List.fromList(public),
    ));
  }

  void saveToFile(String yamlFile) {
    final pub = _key.verifyKey.toHex();
    final sec = _key.secretKey;

    final file = File(yamlFile);
    final buffer = StringBuffer();
    buffer.writeln('public: $pub');
    buffer.writeln('secret: ${hex.encode(sec)}');

    file.writeAsStringSync(buffer.toString());
  }

  factory KdaSigner.create() {
    return KdaSigner(SigningKey.create());
  }

  factory KdaSigner.fromWallet(
    String walletFile,
    int keyIndex,
    String password,
  ) {
    final wallet = ChainWeaverWallet(walletFile);
    wallet.decryptWallet(password);
    return KdaSigner(wallet.getKey(keyIndex));
  }

  @override
  String get pubKey => _key.verifyKey.toHex();

  String get kAccount => 'k:$pubKey';

  @override
  String get addr => pubKey;

  @override
  int get hashCode => _key.hashCode;

  @override
  String toString() => _key.toString();

  @override
  bool operator ==(Object other) {
    if (other is! KdaSigner) return false;
    return _key == other._key;
  }
}
