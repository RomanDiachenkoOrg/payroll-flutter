import 'package:sqflite/sqflite.dart';

import '../../domain/password_hasher.dart';
import '../models/app_user.dart';

class UserRepository {
  UserRepository(this._db, {PasswordHasher hasher = const PasswordHasher()})
      : _hasher = hasher;

  final Database _db;
  final PasswordHasher _hasher;

  /// Returns the user when the credentials match, otherwise `null`.
  Future<AppUser?> authenticate(String email, String password) async {
    final rows = await _db.query('users',
        where: 'LOWER(email) = ?', whereArgs: [email.trim().toLowerCase()]);
    if (rows.isEmpty) return null;
    final row = rows.first;
    if (!_hasher.verify(password, row['password_hash'] as String)) {
      return null;
    }
    final now = DateTime.now().toIso8601String();
    await _db.update('users', {'last_login_at': now},
        where: 'id = ?', whereArgs: [row['id']]);
    return AppUser.fromMap({...row, 'last_login_at': now});
  }

  Future<List<AppUser>> all() async {
    final rows = await _db.query('users', orderBy: 'role, email');
    return rows.map(AppUser.fromMap).toList();
  }
}
