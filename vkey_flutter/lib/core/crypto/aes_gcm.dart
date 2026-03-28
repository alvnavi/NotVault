import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';

final _aesGcm = AesGcm.with256bits();

Future<Uint8List> encryptAesGcm(Uint8List key, Uint8List plaintext) async {
  final secretKey = SecretKey(key);
  final nonce = _aesGcm.newNonce();

  final secretBox = await _aesGcm.encrypt(
    plaintext,
    secretKey: secretKey,
    nonce: nonce,
  );

  final result = Uint8List.fromList([
    ...nonce,
    ...secretBox.cipherText,
    ...secretBox.mac.bytes,
  ]);
  return result;
}

Future<Uint8List> decryptAesGcm(Uint8List key, Uint8List ciphertext) async {
  final secretKey = SecretKey(key);

  if (ciphertext.length < 12 + 16) {
    throw Exception('Invalid ciphertext');
  }

  final nonce = ciphertext.sublist(0, 12);
  final cipherText = ciphertext.sublist(12, ciphertext.length - 16);
  final mac = ciphertext.sublist(ciphertext.length - 16);

  final secretBox = SecretBox(cipherText, nonce: nonce, mac: Mac(mac));

  final plaintext = await _aesGcm.decrypt(secretBox, secretKey: secretKey);

  return Uint8List.fromList(plaintext);
}

Uint8List encryptAesGcmSync(Uint8List key, Uint8List plaintext) {
  throw UnimplementedError('Synchronous encryption not available');
}

Uint8List decryptAesGcmSync(Uint8List key, Uint8List ciphertext) {
  throw UnimplementedError('Synchronous decryption not available');
}
