import 'dart:typed_data';
import 'package:encrypt/encrypt.dart' as encrypt_lib;

/// AES-256-CBC encryption helper for WSN private (DIRECT) messages.
///
/// Uses a shared pre-shared key (PSK) so all nodes in the mesh can
/// encrypt/decrypt.  For a production system this should be replaced
/// with per-pair key exchange (e.g. Diffie-Hellman or RSA key wrapping).
class WsnCryptoService {
  WsnCryptoService._();

  static final WsnCryptoService instance = WsnCryptoService._();

  // 32-byte key for AES-256  (shared across all nodes for now)
  static const String _sharedKeyHex =
      '4B68756C6E61575346456D657267656E63795265734B657932303234303432'; // 32 bytes

  // 16-byte IV  (fixed for simplicity – ideally should be random per message)
  static const String _ivHex = '4B68756C6E61575346456D657249563F'; // 16 bytes

  late final encrypt_lib.Key _key;
  late final encrypt_lib.IV _iv;
  late final encrypt_lib.Encrypter _encrypter;

  bool _initialized = false;

  void init() {
    if (_initialized) return;

    // Ensure we have exactly 32 bytes for the key
    final keyBytes = _hexToBytes(_sharedKeyHex).sublist(0, 32);
    final ivBytes = _hexToBytes(_ivHex).sublist(0, 16);

    _key = encrypt_lib.Key(keyBytes);
    _iv = encrypt_lib.IV(ivBytes);
    _encrypter = encrypt_lib.Encrypter(encrypt_lib.AES(_key, mode: encrypt_lib.AESMode.cbc, padding: 'PKCS7'));

    _initialized = true;
  }

  /// Encrypt plain text → base64 cipher text.
  String encryptMessage(String plainText) {
    if (!_initialized) init();
    try {
      final encrypted = _encrypter.encrypt(plainText, iv: _iv);
      return encrypted.base64;
    } catch (e) {
      return plainText; // Fallback to plain text on error
    }
  }

  /// Decrypt base64 cipher text → plain text.
  String decryptMessage(String encryptedText) {
    if (!_initialized) init();
    try {
      return _encrypter.decrypt64(encryptedText, iv: _iv);
    } catch (e) {
      return '[Encrypted message - cannot decrypt]';
    }
  }

  /// Convert a hex string to a Uint8List.
  static Uint8List _hexToBytes(String hex) {
    // Pad to even length
    if (hex.length.isOdd) hex = '0$hex';
    final result = Uint8List(hex.length ~/ 2);
    for (var i = 0; i < hex.length; i += 2) {
      result[i ~/ 2] = int.parse(hex.substring(i, i + 2), radix: 16);
    }
    return result;
  }
}
