import 'dart:typed_data';

/// Convierte un hash (keyHex) a una contraseña estándar que sitios acepten.
/// 
/// Características:
/// - Determinista: mismo hash → misma contraseña
/// - Usa la entropía del hash para selección aleatoria
/// - Garantiza al menos un carácter de cada tipo (mayúscula, minúscula, número, símbolo)
/// - Aleatorio sin patrón predecible
String standardizePassword(String keyHex, int length) {
  // Convertir hex a bytes
  final cleanHex = keyHex.replaceAll(' ', '');
  final keyBytes = _hexToBytes(cleanHex);
  
  if (keyBytes.isEmpty) {
    return _fallbackPassword(cleanHex, length);
  }
  
  // Definir grupos de caracteres
  const upperChars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  const lowerChars = 'abcdefghijklmnopqrstuvwxyz';
  const numberChars = '0123456789';
  const specialChars = '!@#\$%^&*()_+-=[]{}|;:,.<>?';
  
  // Pool completo para selección aleatoria
  final allChars = upperChars + lowerChars + numberChars + specialChars;
  
  // Usar los primeros bytes del hash para garantizar tipos
  // Los primeros 4 bytes aseguran al menos un carácter de cada tipo
  final password = Uint8List(length);
  
  // Índice en los bytes del hash (avanza por la entropía)
  int byteIndex = 0;
  
  // 1. Garantizar al menos un carácter de cada tipo usando los primeros 4 bytes
  if (length >= 4) {
    // Mayúscula del primer byte
    password[0] = upperChars.codeUnitAt(keyBytes[byteIndex % keyBytes.length] % upperChars.length);
    byteIndex++;
    
    // Minúscula del segundo byte
    password[1] = lowerChars.codeUnitAt(keyBytes[byteIndex % keyBytes.length] % lowerChars.length);
    byteIndex++;
    
    // Número del tercer byte
    password[2] = numberChars.codeUnitAt(keyBytes[byteIndex % keyBytes.length] % numberChars.length);
    byteIndex++;
    
    // Símbolo del cuarto byte
    password[3] = specialChars.codeUnitAt(keyBytes[byteIndex % keyBytes.length] % specialChars.length);
    byteIndex++;
  }
  
  // 2. Llenar el resto de la contraseña con selección aleatoria basada en entropía
  for (var i = 4; i < length; i++) {
    // Usar dos bytes consecutivos para mayor entropía
    final b1 = keyBytes[byteIndex % keyBytes.length];
    final b2 = keyBytes[(byteIndex + 1) % keyBytes.length];
    final combinedIndex = (b1 << 8) | b2; // Combinar bytes para mayor randomness
    
    password[i] = allChars.codeUnitAt(combinedIndex % allChars.length);
    byteIndex += 2;
  }
  
  // 3. Permutar la contraseña usando los bytes restantes del hash como swap indices
  // Esto elimina cualquier correlación posicional
  for (var i = 0; i < keyBytes.length && i < length; i++) {
    final swapIdx = keyBytes[i] % length;
    if (swapIdx != i) {
      final temp = password[i];
      password[i] = password[swapIdx];
      password[swapIdx] = temp;
    }
  }
  
  // Convertir a string
  return String.fromCharCodes(password);
}

/// Convierte string hexadecimal a bytes
Uint8List _hexToBytes(String hex) {
  final len = hex.length;
  if (len == 0 || len % 2 != 0) {
    return Uint8List(0);
  }
  
  final bytes = Uint8List(len ~/ 2);
  for (var i = 0; i < len; i += 2) {
    final hexPair = hex.substring(i, i + 2);
    bytes[i ~/ 2] = int.tryParse(hexPair, radix: 16) ?? 0;
  }
  return bytes;
}

/// Fallback si el hash está vacío o es inválido
String _fallbackPassword(String keyHex, int length) {
  const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!@#\$%^&*';
  final bytes = keyHex.codeUnits;
  
  final password = Uint8List(length);
  for (var i = 0; i < length; i++) {
    final b = bytes.isNotEmpty ? bytes[i % bytes.length] : i;
    password[i] = chars.codeUnitAt(b % chars.length);
  }
  
  return String.fromCharCodes(password);
}

/// Calcula la entropía de la contraseña generada (para debugging)
int calculatePasswordEntropy(String password) {
  int charsetSize = 0;
  
  if (password.contains(RegExp(r'[A-Z]'))) charsetSize += 26;
  if (password.contains(RegExp(r'[a-z]'))) charsetSize += 26;
  if (password.contains(RegExp(r'[0-9]'))) charsetSize += 10;
  if (password.contains(RegExp(r'[!@#$%^&*()_+\-=\[\]{}|;:,.<>?]'))) charsetSize += 26;
  
  if (charsetSize == 0) return 0;
  
  return (password.length * (charsetSize > 0 ? (charsetSize.bitLength - 1) : 0)).round();
}
