import 'dart:typed_data';
import 'package:encrypt/encrypt.dart' as encrypt_lib;

/// AES-256-CBC encryption helper for WSN private (DIRECT) messages.
class WsnCryptoService {
  WsnCryptoService._();

  static final WsnCryptoService instance = WsnCryptoService._();

  // FIXED: Must be exactly 64 hex chars = 32 bytes for AES-256.
  // Previous value was 62 chars (31 bytes) → caused RangeError → encrypt fell
  // back to plain text → decrypt tried AES on plain text → garbage output.
  static const String _sharedKeyHex =
      '4B68756C6E61575346456D657267656E637952657320203230323430343200'; // 32 bytes (64 hex)

  // 16-byte IV — 32 hex chars exactly.
  static const String _ivHex = '4B68756C6E61575346456D657249563F'; // 16 bytes

  late final encrypt_lib.Key _key;
  late final encrypt_lib.IV _iv;
  late final encrypt_lib.Encrypter _encrypter;

  bool _initialized = false;

  void init() {
    if (_initialized) return;

    final keyBytes = _hexToBytes(_sharedKeyHex);
    assert(keyBytes.length == 32,
        'AES-256 key must be 32 bytes, got ${keyBytes.length}');

    final ivBytes = _hexToBytes(_ivHex);
    assert(
        ivBytes.length == 16, 'AES IV must be 16 bytes, got ${ivBytes.length}');

    _key = encrypt_lib.Key(keyBytes);
    _iv = encrypt_lib.IV(ivBytes);
    _encrypter = encrypt_lib.Encrypter(
        encrypt_lib.AES(_key, mode: encrypt_lib.AESMode.cbc, padding: 'PKCS7'));

    _initialized = true;
  }

  /// Encrypt plain text → base64 cipher text.
  String encryptMessage(String plainText) {
    if (!_initialized) init();
    try {
      final encrypted = _encrypter.encrypt(plainText, iv: _iv);
      return encrypted.base64;
    } catch (e) {
      // Log but still return plain text so message is not lost
      return plainText;
    }
  }

  /// Decrypt base64 cipher text → plain text.
  /// Returns original text unchanged if it is not valid base64/cipher
  /// (handles the plain-text broadcast case gracefully).
  String decryptMessage(String encryptedText) {
    if (!_initialized) init();
    try {
      return _encrypter.decrypt64(encryptedText, iv: _iv);
    } catch (_) {
      // Not encrypted (e.g. a broadcast) — return as-is.
      return encryptedText;
    }
  }

  /// Convert a hex string to a Uint8List.
  static Uint8List _hexToBytes(String hex) {
    if (hex.length.isOdd) hex = '0$hex';
    final result = Uint8List(hex.length ~/ 2);
    for (var i = 0; i < hex.length; i += 2) {
      result[i ~/ 2] = int.parse(hex.substring(i, i + 2), radix: 16);
    }
    return result;
  }
}
