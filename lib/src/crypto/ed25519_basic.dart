/// Ed25519 elliptic curve basic operations
library;

import 'dart:typed_data';

const int b = 256;
final BigInt q = (BigInt.one << 255) - BigInt.from(19);
final BigInt l = (BigInt.one << 252) +
    BigInt.parse('27742317777372353535851937790883648493');
final BigInt L = BigInt.parse(
    '7237005577332262213973186563042994240857116359379907606001950938285454250989');

BigInt _modPow(BigInt base, BigInt exponent, BigInt modulus) {
  return base.modPow(exponent, modulus);
}

BigInt inv(BigInt x) {
  return _modPow(x, q - BigInt.from(2), q);
}

final BigInt d = (BigInt.from(-121665) * inv(BigInt.from(121666))) % q;
final BigInt I = _modPow(BigInt.from(2), (q - BigInt.one) ~/ BigInt.from(4), q);

BigInt xrecover(BigInt y) {
  final yy = (y * y - BigInt.one) % q;
  final denom = (d * y * y + BigInt.one) % q;
  final xx = (yy * inv(denom)) % q;
  var x = _modPow(xx, (q + BigInt.from(3)) ~/ BigInt.from(8), q);

  if ((x * x - xx) % q != BigInt.zero) {
    x = (x * I) % q;
  }
  if (x % BigInt.two != BigInt.zero) {
    x = q - x;
  }
  return x;
}

final BigInt By = (BigInt.from(4) * inv(BigInt.from(5))) % q;
final BigInt Bx = xrecover(By);
final List<BigInt> B = [Bx % q, By % q];

/// Extended coordinates: (X, Y, Z, T) where x=X/Z, y=Y/Z, x*y=T/Z
class ExtendedPoint {
  final BigInt x;
  final BigInt y;
  final BigInt z;
  final BigInt t;

  const ExtendedPoint(this.x, this.y, this.z, this.t);

  factory ExtendedPoint.fromAffine(List<BigInt> pt) {
    final x = pt[0] % q;
    final y = pt[1] % q;
    return ExtendedPoint(x, y, BigInt.one, (x * y) % q);
  }

  List<BigInt> toAffine() {
    final invZ = inv(z);
    return [
      (x * invZ) % q,
      (y * invZ) % q,
    ];
  }

  ExtendedPoint double_() {
    final a = (x * x) % q;
    final b = (y * y) % q;
    final c = (BigInt.two * z * z) % q;
    final d_ = (-a) % q;
    final j = (x + y) % q;
    final e = (j * j - a - b) % q;
    final g = (d_ + b) % q;
    final f = (g - c) % q;
    final h = (d_ - b) % q;

    return ExtendedPoint(
      (e * f) % q,
      (g * h) % q,
      (f * g) % q,
      (e * h) % q,
    );
  }

  ExtendedPoint add(ExtendedPoint other) {
    final a = ((y - x) * (other.y - other.x)) % q;
    final b = ((y + x) * (other.y + other.x)) % q;
    final c = (t * (BigInt.two * d) * other.t) % q;
    final d_ = (z * BigInt.two * other.z) % q;
    final e = (b - a) % q;
    final f = (d_ - c) % q;
    final g = (d_ + c) % q;
    final h = (b + a) % q;

    return ExtendedPoint(
      (e * f) % q,
      (g * h) % q,
      (f * g) % q,
      (e * h) % q,
    );
  }

  ExtendedPoint scalarmult(BigInt n) {
    if (n < BigInt.zero) {
      throw ArgumentError('Negative scalar not supported');
    }
    if (n == BigInt.zero) {
      return ExtendedPoint.fromAffine([BigInt.zero, BigInt.one]);
    }

    var result = scalarmult(n >> 1).double_();
    if (n & BigInt.one != BigInt.zero) {
      result = result.add(this);
    }
    return result;
  }
}

Uint8List encodepoint(List<BigInt> p) {
  var x = p[0];
  var y = p[1];

  if (x & BigInt.one != BigInt.zero) {
    y += BigInt.one << 255;
  }

  final bytes = Uint8List(32);
  final yBytes = _bigIntToBytes(y);
  for (var i = 0; i < yBytes.length && i < 32; i++) {
    bytes[31 - i] = yBytes[i];
  }
  return bytes;
}

Uint8List _bigIntToBytes(BigInt value) {
  final hex = value.toRadixString(16).padLeft(64, '0');
  final bytes = Uint8List(hex.length ~/ 2);
  for (var i = 0; i < bytes.length; i++) {
    bytes[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
  }
  return bytes;
}

bool isoncurve(List<BigInt> p) {
  final x = p[0];
  final y = p[1];
  final left = (-x * x + y * y - BigInt.one - d * x * x * y * y) % q;
  return left == BigInt.zero;
}

class NotOnCurve implements Exception {
  final String message;
  NotOnCurve(this.message);

  @override
  String toString() => 'NotOnCurve: $message';
}

List<BigInt> decodepoint(Uint8List s) {
  final bytes = s.sublist(0, 32);
  final unclamped = _bytesToBigInt(bytes.reversed.toList());
  final clamp = (BigInt.one << 255) - BigInt.one;
  final y = unclamped & clamp;
  var x = xrecover(y);

  if ((x & BigInt.one != BigInt.zero) !=
      (unclamped & (BigInt.one << 255) != BigInt.zero)) {
    x = q - x;
  }

  final p = [x, y];
  if (!isoncurve(p)) {
    throw NotOnCurve('Decoding point that is not on curve');
  }
  return p;
}

BigInt _bytesToBigInt(List<int> bytes) {
  var result = BigInt.zero;
  for (var byte in bytes) {
    result = (result << 8) | BigInt.from(byte);
  }
  return result;
}

BigInt bytesToScalar(Uint8List s) {
  if (s.length != 32) {
    throw ArgumentError('Scalar must be 32 bytes');
  }
  return _bytesToBigInt(s.reversed.toList());
}

BigInt bytesToClampedScalar(Uint8List s) {
  final aUnclamped = bytesToScalar(s);
  final andClamp = (BigInt.one << 254) - BigInt.one - BigInt.from(7);
  final orClamp = BigInt.one << 254;
  return (aUnclamped & andClamp) | orClamp;
}

Uint8List scalarToBytes(BigInt y) {
  final yMod = y % L;
  if (yMod < BigInt.zero || yMod >= (BigInt.one << 256)) {
    throw ArgumentError('Scalar out of range');
  }
  return _bigIntToBytes(yMod);
}

/// Element of the Ed25519 group
class Element {
  final ExtendedPoint _point;

  Element(this._point);

  factory Element.base() {
    return Element(ExtendedPoint.fromAffine(B));
  }

  factory Element.zero() {
    return Element(ExtendedPoint.fromAffine([BigInt.zero, BigInt.one]));
  }

  Element add(Element other) {
    return Element(_point.add(other._point));
  }

  Element scalarmult(BigInt s) {
    final sMod = s % L;
    if (sMod == BigInt.zero) {
      return Element.zero();
    }
    return Element(_point.scalarmult(sMod));
  }

  Uint8List toBytes() {
    return encodepoint(_point.toAffine());
  }

  @override
  bool operator ==(Object other) {
    if (other is! Element) return false;
    final thisBytes = toBytes();
    final otherBytes = other.toBytes();
    if (thisBytes.length != otherBytes.length) return false;
    for (var i = 0; i < thisBytes.length; i++) {
      if (thisBytes[i] != otherBytes[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => toBytes().fold(0, (a, b) => a ^ b);
}

final Element Base = Element.base();
final Element Zero = Element.zero();

Element bytesToElement(Uint8List bytes) {
  final point = decodepoint(bytes);
  final element = Element(ExtendedPoint.fromAffine(point));

  // Verify it's in the correct subgroup
  final check = element.scalarmult(L);
  if (check != Zero) {
    throw ArgumentError('Element is not in the right group');
  }

  return element;
}
