class AuditEntry {
  const AuditEntry({
    this.id,
    required this.timestamp,
    required this.userEmail,
    required this.action,
    required this.entity,
    this.entityId,
    this.details = '',
  });

  final int? id;
  final DateTime timestamp;
  final String userEmail;
  final String action;
  final String entity;
  final int? entityId;
  final String details;

  factory AuditEntry.fromMap(Map<String, Object?> map) => AuditEntry(
        id: map['id'] as int?,
        timestamp: DateTime.parse(map['timestamp'] as String),
        userEmail: map['user_email'] as String,
        action: map['action'] as String,
        entity: map['entity'] as String,
        entityId: map['entity_id'] as int?,
        details: (map['details'] as String?) ?? '',
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'timestamp': timestamp.toIso8601String(),
        'user_email': userEmail,
        'action': action,
        'entity': entity,
        'entity_id': entityId,
        'details': details,
      };
}
