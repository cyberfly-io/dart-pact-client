/// Ed25519 signature operations
library;

import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'ed25519_basic.dart';

Uint8List _sha512(Uint8List message) {
  final digest = sha512.convert(message);
  return Uint8List.fromList(digest.bytes);
}

class _KeyPair {
  final BigInt a;
  final Uint8List rh;

  _KeyPair(this.a, this.rh);
}

_KeyPair _skToARH(Uint8List sk) {
  if (sk.length == 32) {
    // This is a seed
    final h = _sha512(sk);
    final a = bytesToClampedScalar(h.sublist(0, 32));
    final rh = h.sublist(32);
    return _KeyPair(a, rh);
  } else if (sk.length == 64) {
    // This is an extended key
    final a = bytesToScalar(sk.sublist(0, 32));
    final rh = sk.sublist(32);
    return _KeyPair(a, rh);
  } else {
    throw ArgumentError('Bad signing key length ${sk.length}');
  }
}

/// Generate extended key from seed
Uint8List extendedKey(Uint8List sk) {
  final keyPair = _skToARH(sk);
  final result = Uint8List(64);
  final aBytes = scalarToBytes(keyPair.a);
  result.setRange(0, 32, aBytes);
  result.setRange(32, 64, keyPair.rh);
  return result;
}

/// Generate public key from secret key
Uint8List publickey(Uint8List sk) {
  final keyPair = _skToARH(sk);
  final a = Base.scalarmult(keyPair.a);
  return a.toBytes();
}

BigInt _hint(Uint8List m) {
  final h = _sha512(m);
  return _bytesToBigInt(h.reversed.toList());
}

BigInt _bytesToBigInt(List<int> bytes) {
  var result = BigInt.zero;
  for (var byte in bytes) {
    result = (result << 8) | BigInt.from(byte);
  }
  return result;
}

/// Sign a message
Uint8List signature(Uint8List m, Uint8List sk, Uint8List pk) {
  final keyPair = _skToARH(sk);
  final a = keyPair.a;
  final rh = keyPair.rh;

  final rInput = Uint8List.fromList([...rh, ...m]);
  final r = _hint(rInput);

  final rElement = Base.scalarmult(r);
  final rBytes = rElement.toBytes();

  final sInput = Uint8List.fromList([...rBytes, ...pk, ...m]);
  final s = (r + _hint(sInput) * a) % L;

  final result = Uint8List(64);
  result.setRange(0, 32, rBytes);
  result.setRange(32, 64, scalarToBytes(s));

  return result;
}

/// Verify a signature
bool checkvalid(Uint8List s, Uint8List m, Uint8List pk) {
  if (s.length != 64) {
    return false;
  }
  if (pk.length != 32) {
    return false;
  }

  try {
    final r = bytesToElement(s.sublist(0, 32));
    final a = bytesToElement(pk);
    final sScalar = bytesToScalar(s.sublist(32));

    final hInput = Uint8List.fromList([...s.sublist(0, 32), ...pk, ...m]);
    final h = _hint(hInput);

    final v1 = Base.scalarmult(sScalar);
    final v2 = r.add(a.scalarmult(h));

    return v1 == v2;
  } catch (e) {
    return false;
  }
}
