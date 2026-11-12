import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/audit_repository.dart';
import 'auth_controller.dart';
import 'repository_providers.dart';

/// Writes audit entries on behalf of the signed in user.
class AuditLogger {
  AuditLogger(this._repo, this._currentEmail);

  final AuditRepository _repo;
  final String Function() _currentEmail;

  Future<void> record(String action, String entity,
      {int? id, String details = ''}) {
    return _repo.log(
      userEmail: _currentEmail(),
      action: action,
      entity: entity,
      entityId: id,
      details: details,
    );
  }
}

final auditLoggerProvider = Provider<AuditLogger>((ref) => AuditLogger(
      ref.watch(auditRepositoryProvider),
      () => ref.read(authControllerProvider)?.email ?? 'system',
    ));
