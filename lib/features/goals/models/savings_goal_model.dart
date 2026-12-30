class SavingsGoalModel {
  final String id;
  final String title;
  final double targetAmount;
  final double currentAmount;
  final DateTime? targetDate;
  final int iconCodePoint;
  final int colorValue;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  const SavingsGoalModel({
    required this.id,
    required this.title,
    required this.targetAmount,
    this.currentAmount = 0.0,
    this.targetDate,
    required this.iconCodePoint,
    required this.colorValue,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  double get progress {
    if (targetAmount <= 0) return 0.0;
    return (currentAmount / targetAmount).clamp(0.0, 1.0);
  }

  double get progressPercent {
    if (targetAmount <= 0) return 0.0;
    return (currentAmount / targetAmount) * 100.0;
  }

  double get remainingAmount {
    final rem = targetAmount - currentAmount;
    return rem > 0 ? rem : 0.0;
  }

  bool get isCompleted => targetAmount > 0 && currentAmount >= targetAmount;

  SavingsGoalModel copyWith({
    String? id,
    String? title,
    double? targetAmount,
    double? currentAmount,
    DateTime? targetDate,
    bool clearTargetDate = false,
    int? iconCodePoint,
    int? colorValue,
    String? note,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SavingsGoalModel(
      id: id ?? this.id,
      title: title ?? this.title,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      targetDate: clearTargetDate ? null : (targetDate ?? this.targetDate),
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      colorValue: colorValue ?? this.colorValue,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'target_amount': targetAmount,
      'current_amount': currentAmount,
      'target_date': targetDate?.toIso8601String(),
      'icon_code_point': iconCodePoint,
      'color_value': colorValue,
      'note': note,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory SavingsGoalModel.fromMap(Map<String, dynamic> map) {
    final targetDateStr = map['target_date'] as String?;
    return SavingsGoalModel(
      id: map['id'] as String,
      title: map['title'] as String,
      targetAmount: (map['target_amount'] as num).toDouble(),
      currentAmount: (map['current_amount'] as num? ?? 0.0).toDouble(),
      targetDate: targetDateStr != null && targetDateStr.isNotEmpty
          ? DateTime.parse(targetDateStr)
          : null,
      iconCodePoint: map['icon_code_point'] as int,
      colorValue: map['color_value'] as int,
      note: map['note'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}
