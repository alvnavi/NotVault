import 'dart:typed_data';
import 'package:blake3_dart/blake3_dart.dart';

Uint8List blake3Hash(Uint8List data, {int length = 32}) {
  return blake3(data, length);
}

Uint8List blake3HashWithKey(Uint8List key, Uint8List data, {int length = 32}) {
  return blake3Keyed(key, data, length);
}

Uint8List deriveKey(Uint8List ikm, String context, int length) {
  final ikmKey = blake3Hash(ikm, length: 32);

  if (length <= 32) {
    return blake3DeriveKey(
      context: context,
      keyMaterial: ikmKey,
      outputLength: length,
    );
  }

  final blocks = <int>[];
  for (var i = 0; i < ((length + 31) / 32).floor(); i++) {
    final blockContext = '$context${String.fromCharCode(i)}';
    final hash = blake3DeriveKey(
      context: blockContext,
      keyMaterial: ikmKey,
      outputLength: 32,
    );
    blocks.addAll(hash);
  }

  return Uint8List.fromList(blocks).sublist(0, length);
}

Uint8List loadInnocentFile(Uint8List fileData) {
  return blake3Hash(fileData, length: 32);
}
