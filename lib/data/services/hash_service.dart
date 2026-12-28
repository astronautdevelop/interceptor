import 'dart:io';
import 'package:crypto/crypto.dart';

class HashService {
  /// SHA-256. Se [limitBytes] è null → hash completo.
  /// Se fornito → hash dei primi N byte (veloce, per file grandi).
  static Future<String?> compute(String path, {int? limitBytes}) async {
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      final stream = file.openRead(0, limitBytes);
      final digest = await sha256.bind(stream).first;
      return digest.toString();
    } catch (_) {
      return null;
    }
  }
}