import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Salted SHA-256 password hashing for the local user table.
///
/// Stored format: `<salt>$<hex digest>`.
class PasswordHasher {
  const PasswordHasher();

  static const _iterations = 1000;

  String hash(String password, {String? salt}) {
    final s = salt ?? _randomSalt();
    return '$s\$${_digest(password, s)}';
  }

  bool verify(String password, String stored) {
    final idx = stored.indexOf(r'$');
    if (idx <= 0) return false;
    final salt = stored.substring(0, idx);
    final expected = stored.substring(idx + 1);
    return _digest(password, salt) == expected;
  }

  String _digest(String password, String salt) {
    List<int> bytes = utf8.encode('$salt:$password');
    for (var i = 0; i < _iterations; i++) {
      bytes = sha256.convert(bytes).bytes;
    }
    return sha256.convert(bytes).toString();
  }

  String _randomSalt() {
    final rnd = Random.secure();
    final values = List<int>.generate(12, (_) => rnd.nextInt(256));
    return base64Url.encode(values).replaceAll('=', '');
  }
}
