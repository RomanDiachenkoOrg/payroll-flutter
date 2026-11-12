class DeductionType {
  const DeductionType({
    this.id,
    required this.name,
    required this.defaultAmount,
  });

  final int? id;
  final String name;
  final double defaultAmount;

  factory DeductionType.fromMap(Map<String, Object?> map) => DeductionType(
        id: map['id'] as int?,
        name: map['name'] as String,
        defaultAmount: (map['default_amount'] as num).toDouble(),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'default_amount': defaultAmount,
      };
}
