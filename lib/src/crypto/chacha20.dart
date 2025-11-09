/// ChaCha20 encryption implementation for Dart.
library;

import 'dart:typed_data';

/// Rotate a 32-bit integer left by c bits
int _rotate(int v, int c) {
  return ((v << c) & 0xffffffff) | (v >> (32 - c));
}

/// Perform a quarter round operation
void _quarterRound(List<int> x, int a, int b, int c, int d) {
  x[a] = (x[a] + x[b]) & 0xffffffff;
  x[d] = _rotate(x[d] ^ x[a], 16);
  x[c] = (x[c] + x[d]) & 0xffffffff;
  x[b] = _rotate(x[b] ^ x[c], 12);
  x[a] = (x[a] + x[b]) & 0xffffffff;
  x[d] = _rotate(x[d] ^ x[a], 8);
  x[c] = (x[c] + x[d]) & 0xffffffff;
  x[b] = _rotate(x[b] ^ x[c], 7);
}

/// Generate the ChaCha20 XOR stream
Iterable<int> yieldChacha20XorStream(
  Uint8List key,
  Uint8List iv, {
  int position = 0,
}) sync* {
  if (position < 0 || position > 0xffffffff) {
    throw ArgumentError('Position is not uint32.');
  }
  if (key.length != 32) {
    throw ArgumentError('Key must be 32 bytes.');
  }
  if (iv.length != 8) {
    throw ArgumentError('IV must be 8 bytes.');
  }

  final ctx = List<int>.filled(16, 0);

  // ChaCha20 constants
  ctx[0] = 0x61707865;
  ctx[1] = 0x3320646e;
  ctx[2] = 0x79622d32;
  ctx[3] = 0x6b206574;

  // Key
  final keyView = ByteData.sublistView(key);
  for (var i = 0; i < 8; i++) {
    ctx[4 + i] = keyView.getUint32(i * 4, Endian.little);
  }

  // Counter and nonce
  ctx[12] = position;
  ctx[13] = position;

  final ivView = ByteData.sublistView(iv);
  ctx[14] = ivView.getUint32(0, Endian.little);
  ctx[15] = ivView.getUint32(4, Endian.little);

  while (true) {
    final x = List<int>.from(ctx);

    // 20 rounds (10 double rounds)
    for (var i = 0; i < 10; i++) {
      _quarterRound(x, 0, 4, 8, 12);
      _quarterRound(x, 1, 5, 9, 13);
      _quarterRound(x, 2, 6, 10, 14);
      _quarterRound(x, 3, 7, 11, 15);
      _quarterRound(x, 0, 5, 10, 15);
      _quarterRound(x, 1, 6, 11, 12);
      _quarterRound(x, 2, 7, 8, 13);
      _quarterRound(x, 3, 4, 9, 14);
    }

    // Add back the original state
    final result = ByteData(64);
    for (var i = 0; i < 16; i++) {
      result.setUint32(i * 4, (x[i] + ctx[i]) & 0xffffffff, Endian.little);
    }

    for (var i = 0; i < 64; i++) {
      yield result.getUint8(i);
    }

    // Increment counter
    ctx[12] = (ctx[12] + 1) & 0xffffffff;
    if (ctx[12] == 0) {
      ctx[13] = (ctx[13] + 1) & 0xffffffff;
    }
  }
}

/// Encrypt or decrypt data with ChaCha20
Uint8List chacha20Encrypt(
  Uint8List data,
  Uint8List key, {
  Uint8List? iv,
  int position = 0,
}) {
  iv ??= Uint8List(8);

  var keyToUse = key;
  if (key.isEmpty) {
    throw ArgumentError('Key is empty.');
  }
  if (key.length < 32) {
    // Extend key to 32 bytes
    final extended = Uint8List(32);
    for (var i = 0; i < 32; i++) {
      extended[i] = key[i % key.length];
    }
    keyToUse = extended;
  } else if (key.length > 32) {
    throw ArgumentError('Key too long.');
  }

  final stream = yieldChacha20XorStream(keyToUse, iv, position: position);
  final result = Uint8List(data.length);

  var streamIter = stream.iterator;
  for (var i = 0; i < data.length; i++) {
    streamIter.moveNext();
    result[i] = data[i] ^ streamIter.current;
  }

  return result;
}
