import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

class TokenHelper {
  TokenHelper._();

  // Tanpa karakter mirip (0/O, 1/I/L) agar mudah dibaca dari kertas/WA.
  static const String _alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  static final Random _secureRandom = Random.secure();

  static String normalize(String raw) {
    return raw.trim().toUpperCase().replaceAll(RegExp(r'[\s\-]+'), '');
  }

  static String hashToken({
    required String electionId,
    required String rawCode,
  }) {
    final normalized = normalize(rawCode);
    final payload = utf8.encode('$electionId:$normalized');
    return sha256.convert(payload).toString();
  }

  static String generateCode({int length = 8}) {
    return List.generate(
      length,
      (_) => _alphabet[_secureRandom.nextInt(_alphabet.length)],
    ).join();
  }

  static String formatForPrint(String rawCode) {
    final normalized = normalize(rawCode);
    if (normalized.length == 8) {
      return '${normalized.substring(0, 4)}-${normalized.substring(4)}';
    }
    return normalized;
  }
}
