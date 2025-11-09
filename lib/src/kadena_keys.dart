/// Kadena key management
library;

import 'dart:typed_data';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:convert/convert.dart';
import 'package:ed25519_edwards/ed25519_edwards.dart' as ed25519;
import 'crypto/chacha20.dart';
import 'kadena_exceptions.dart';

/// Decrypt a key with password using PBKDF2 and ChaCha20
Uint8List decryptKey(String? password, Uint8List encKey) {
  if (password == null || password.isEmpty) {
    return encKey;
  }

  const salt = 'encrypted wallet salt\x00';
  const iterations = 15000;

  // PBKDF2 with SHA512
  final passwordBytes = Uint8List.fromList(password.codeUnits);
  final saltBytes = Uint8List.fromList(salt.codeUnits);

  // Simplified PBKDF2 implementation
  var stretched = _pbkdf2(passwordBytes, saltBytes, iterations, 40);

  final key = stretched.sublist(0, 32);
  final iv = stretched.sublist(32, 40);

  return chacha20Encrypt(encKey, key, iv: iv);
}

Uint8List _pbkdf2(
    Uint8List password, Uint8List salt, int iterations, int dkLen) {
  final hmacInstance = Hmac(sha512, password);
  final numBlocks = (dkLen / sha512.convert([]).bytes.length).ceil();
  final dk = <int>[];

  for (var block = 1; block <= numBlocks; block++) {
    final blockBytes = Uint8List(4);
    blockBytes[0] = (block >> 24) & 0xff;
    blockBytes[1] = (block >> 16) & 0xff;
    blockBytes[2] = (block >> 8) & 0xff;
    blockBytes[3] = block & 0xff;

    var u = hmacInstance.convert([...salt, ...blockBytes]).bytes;
    var result = List<int>.from(u);

    for (var i = 1; i < iterations; i++) {
      u = hmacInstance.convert(u).bytes;
      for (var j = 0; j < result.length; j++) {
        result[j] ^= u[j];
      }
    }

    dk.addAll(result);
  }

  return Uint8List.fromList(dk.sublist(0, dkLen));
}

/// Verify key for signature verification
class VerifyKey {
  final Uint8List key;

  VerifyKey(dynamic public) : key = _toBytes(public);

  static Uint8List _toBytes(dynamic data) {
    if (data is Uint8List) return data;
    if (data is List<int>) return Uint8List.fromList(data);
    if (data is String) return Uint8List.fromList(hex.decode(data));
    throw KadenaKeysError('Invalid public key type');
  }

  Uint8List toBytes() => key;

  /// Export hex-encoded public key
  String toHex() => hex.encode(key);

  @override
  String toString() => toHex();

  @override
  bool operator ==(Object other) {
    if (other is! VerifyKey) return false;
    if (key.length != other.key.length) return false;
    for (var i = 0; i < key.length; i++) {
      if (key[i] != other.key[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => key.fold(0, (a, b) => a ^ b);

  bool verify(Uint8List message, Uint8List signature) {
    if (signature.length != 64) return false;
    try {
      final publicKey = ed25519.PublicKey(key);
      return ed25519.verify(publicKey, message, signature);
    } catch (e) {
      return false;
    }
  }
}

/// Signing key for creating signatures
class SigningKey {
  Uint8List? seed;
  late Uint8List extended;
  late VerifyKey verifyKey;

  SigningKey._internal();

  factory SigningKey.fromSecret(Uint8List secret, [Uint8List? public]) {
    final key = SigningKey._internal();

    if (secret.length == 32) {
      // This is a seed
      key.seed = secret;
      final privateKey = ed25519.newKeyFromSeed(secret);
      key.extended = Uint8List.fromList(privateKey.bytes);
      final publicKeyBytes = ed25519.public(privateKey).bytes;
      key.verifyKey = VerifyKey(publicKeyBytes);
    } else if (secret.length == 64) {
      // This is an extended key (64 bytes total: includes public key)
      key.seed = null;
      key.extended = secret;
      // Extract public key from the private key (last 32 bytes)
      final publicKeyBytes = secret.sublist(32, 64);
      key.verifyKey = VerifyKey(publicKeyBytes);
    } else {
      throw KadenaKeysError('Key length error');
    }

    if (public != null && public.isNotEmpty) {
      if (!_compareBytes(key.verifyKey.key, public)) {
        throw KadenaKeysError('Public key does not match');
      }
    }

    return key;
  }

  static bool _compareBytes(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  factory SigningKey.create() {
    final random = Random.secure();
    final seed = Uint8List(32);
    for (var i = 0; i < 32; i++) {
      seed[i] = random.nextInt(256);
    }
    return SigningKey.fromSecret(seed);
  }

  factory SigningKey.fromSeed(Uint8List seed, [Uint8List? public]) {
    return SigningKey.fromSecret(seed, public);
  }

  factory SigningKey.fromEncrypted(Uint8List encKey, String password) {
    final decKey = decryptKey(password, encKey);
    return SigningKey.fromSecret(
      decKey.sublist(0, 64),
      encKey.sublist(64, 96),
    );
  }

  Uint8List get secretKey => seed ?? extended;

  Uint8List sign(Uint8List message) {
    final privateKey = ed25519.PrivateKey(extended);
    return ed25519.sign(privateKey, message);
  }

  Uint8List toBytes() => extended;

  String toHex() => hex.encode(extended);

  @override
  String toString() => toHex();

  @override
  bool operator ==(Object other) {
    if (other is! SigningKey) return false;
    return _compareBytes(toBytes(), other.toBytes());
  }

  @override
  int get hashCode => toBytes().fold(0, (a, b) => a ^ b);
}
