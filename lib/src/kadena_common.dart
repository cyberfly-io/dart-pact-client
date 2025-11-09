/// Common utilities for Kadena operations
library;

import 'dart:typed_data';
import 'dart:convert';
import 'package:pointycastle/digests/blake2b.dart';

/// Ensure data is bytes
Uint8List _ensureBytes(dynamic x) {
  if (x is String) {
    return Uint8List.fromList(ascii.encode(x));
  } else if (x is Uint8List) {
    return x;
  } else if (x is List<int>) {
    return Uint8List.fromList(x);
  }
  throw ArgumentError('Cannot convert to bytes');
}

/// Base64 URL-safe encode without padding
String b64Encode(dynamic data) {
  final bytes = _ensureBytes(data);
  return base64Url.encode(bytes).replaceAll('=', '');
}

/// Base64 URL-safe decode with automatic padding
Uint8List b64Decode(dynamic data) {
  var str = data is String ? data : ascii.decode(_ensureBytes(data));

  // Add padding
  final padding = [
    '',
    '===',
    '==',
    '=',
  ];
  str += padding[str.length % 4];

  return Uint8List.fromList(base64Url.decode(str));
}

/// Compute Kadena hash (BLAKE2b-256)
Uint8List kHash(Uint8List data) {
  final digest = Blake2bDigest(digestSize: 32);
  return digest.process(data);
}

/// Compute Kadena hash and return base64-encoded string
String kHashB64(Uint8List data) {
  return b64Encode(kHash(data));
}
