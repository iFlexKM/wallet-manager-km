import '../../transactions/models/transaction_model.dart';

enum RecurringFrequency {
  weekly,
  monthly,
  yearly;

  String get displayName {
    switch (this) {
      case RecurringFrequency.weekly:
        return 'Weekly';
      case RecurringFrequency.monthly:
        return 'Monthly';
      case RecurringFrequency.yearly:
        return 'Yearly';
    }
  }

  static RecurringFrequency fromString(String? value) {
    return RecurringFrequency.values.firstWhere(
      (f) => f.name == value,
      orElse: () => RecurringFrequency.monthly,
    );
  }
}

class RecurringModel {
  final String id;
  final String title;
  final TransactionType type; // expense or income
  final double amount;
  final String accountId;
  final String? categoryId;
  final RecurringFrequency frequency;
  final DateTime startDate;
  final DateTime nextDueDate;
  final bool isActive;
  final bool autoLog; // true = auto-log when due, false = reminder-only
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Joined display fields
  final String? accountName;
  final String? categoryName;
  final int? categoryIconCodePoint;
  final int? categoryColorValue;

  const RecurringModel({
    required this.id,
    required this.title,
    required this.type,
    required this.amount,
    required this.accountId,
    this.categoryId,
    required this.frequency,
    required this.startDate,
    required this.nextDueDate,
    this.isActive = true,
    this.autoLog = false,
    this.note,
    required this.createdAt,
    required this.updatedAt,
    this.accountName,
    this.categoryName,
    this.categoryIconCodePoint,
    this.categoryColorValue,
  });

  bool get isDueTodayOrOverdue {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day);
    return !due.isAfter(today);
  }

  int get daysUntilDue {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day);
    return due.difference(today).inDays;
  }

  /// Pure helper computing the next occurrence while preserving the original
  /// anchor day (from [startDate] when provided) and clamping month-end days
  /// (e.g., anchor Jan 31: Jan 31 -> Feb 28 -> Mar 31 -> Apr 30).
  static DateTime computeNextDueDate(
    DateTime current,
    RecurringFrequency frequency, {
    DateTime? startDate,
  }) {
    final anchor = startDate ?? current;
    switch (frequency) {
      case RecurringFrequency.weekly:
        return DateTime(
          current.year,
          current.month,
          current.day + 7,
          current.hour,
          current.minute,
        );
      case RecurringFrequency.monthly:
        final targetMonth = current.month + 1;
        final targetYear = current.year + ((targetMonth - 1) ~/ 12);
        final normalizedMonth = ((targetMonth - 1) % 12) + 1;
        final lastDay = DateTime(targetYear, normalizedMonth + 1, 0).day;
        final day = anchor.day > lastDay ? lastDay : anchor.day;
        return DateTime(
          targetYear,
          normalizedMonth,
          day,
          current.hour,
          current.minute,
        );
      case RecurringFrequency.yearly:
        final targetYear = current.year + 1;
        final targetMonth = anchor.month;
        final lastDay = DateTime(targetYear, targetMonth + 1, 0).day;
        final day = anchor.day > lastDay ? lastDay : anchor.day;
        return DateTime(
          targetYear,
          targetMonth,
          day,
          current.hour,
          current.minute,
        );
    }
  }

  RecurringModel copyWith({
    String? id,
    String? title,
    TransactionType? type,
    double? amount,
    String? accountId,
    String? categoryId,
    RecurringFrequency? frequency,
    DateTime? startDate,
    DateTime? nextDueDate,
    bool? isActive,
    bool? autoLog,
    String? note,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? accountName,
    String? categoryName,
    int? categoryIconCodePoint,
    int? categoryColorValue,
  }) {
    return RecurringModel(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      accountId: accountId ?? this.accountId,
      categoryId: categoryId ?? this.categoryId,
      frequency: frequency ?? this.frequency,
      startDate: startDate ?? this.startDate,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      isActive: isActive ?? this.isActive,
      autoLog: autoLog ?? this.autoLog,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      accountName: accountName ?? this.accountName,
      categoryName: categoryName ?? this.categoryName,
      categoryIconCodePoint: categoryIconCodePoint ?? this.categoryIconCodePoint,
      categoryColorValue: categoryColorValue ?? this.categoryColorValue,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'type': type.name,
      'amount': amount,
      'account_id': accountId,
      'category_id': categoryId,
      'frequency': frequency.name,
      'start_date': startDate.toIso8601String(),
      'next_due_date': nextDueDate.toIso8601String(),
      'is_active': isActive ? 1 : 0,
      'auto_log': autoLog ? 1 : 0,
      'note': note,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory RecurringModel.fromMap(Map<String, dynamic> map) {
    return RecurringModel(
      id: map['id'] as String,
      title: (map['title'] as String?) ?? 'Recurring Payment',
      type: TransactionType.values.firstWhere(
        (t) => t.name == map['type'],
        orElse: () => TransactionType.expense,
      ),
      amount: (map['amount'] as num).toDouble(),
      accountId: map['account_id'] as String,
      categoryId: map['category_id'] as String?,
      frequency: RecurringFrequency.fromString(map['frequency'] as String?),
      startDate: DateTime.parse(map['start_date'] as String),
      nextDueDate: DateTime.parse(map['next_due_date'] as String),
      isActive: (map['is_active'] as int? ?? 1) == 1,
      autoLog: (map['auto_log'] as int? ?? 0) == 1,
      note: map['note'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      accountName: map['account_name'] as String?,
      categoryName: map['category_name'] as String?,
      categoryIconCodePoint: map['category_icon_code_point'] as int?,
      categoryColorValue: map['category_color_value'] as int?,
    );
  }
}
