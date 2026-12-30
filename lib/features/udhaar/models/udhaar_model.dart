enum UdhaarType {
  lent, // To Receive
  borrowed; // To Pay

  String get displayName {
    switch (this) {
      case UdhaarType.lent:
        return 'To Receive';
      case UdhaarType.borrowed:
        return 'To Pay';
    }
  }

  String get shortLabel {
    switch (this) {
      case UdhaarType.lent:
        return 'Lent';
      case UdhaarType.borrowed:
        return 'Borrowed';
    }
  }

  static UdhaarType fromString(String? value) {
    return value == 'borrowed' ? UdhaarType.borrowed : UdhaarType.lent;
  }
}

enum UdhaarStatus {
  pending,
  settled;

  static UdhaarStatus fromString(String? value) {
    return value == 'settled' ? UdhaarStatus.settled : UdhaarStatus.pending;
  }
}

class UdhaarModel {
  final String id;
  final UdhaarType type;
  final String personName;
  final double amount;
  final DateTime date;
  final DateTime? dueDate;
  final String? note;
  final UdhaarStatus status;
  final DateTime? settledAt;
  final String? linkedTransactionId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UdhaarModel({
    required this.id,
    required this.type,
    required this.personName,
    required this.amount,
    required this.date,
    this.dueDate,
    this.note,
    this.status = UdhaarStatus.pending,
    this.settledAt,
    this.linkedTransactionId,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isPending => status == UdhaarStatus.pending;
  bool get isSettled => status == UdhaarStatus.settled;

  bool get isOverdue {
    if (!isPending || dueDate == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueDate!.year, dueDate!.month, dueDate!.day);
    return due.isBefore(today);
  }

  UdhaarModel copyWith({
    String? id,
    UdhaarType? type,
    String? personName,
    double? amount,
    DateTime? date,
    DateTime? dueDate,
    bool clearDueDate = false,
    String? note,
    UdhaarStatus? status,
    DateTime? settledAt,
    String? linkedTransactionId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UdhaarModel(
      id: id ?? this.id,
      type: type ?? this.type,
      personName: personName ?? this.personName,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      note: note ?? this.note,
      status: status ?? this.status,
      settledAt: settledAt ?? this.settledAt,
      linkedTransactionId: linkedTransactionId ?? this.linkedTransactionId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.name,
      'person_name': personName,
      'amount': amount,
      'date': date.toIso8601String(),
      'due_date': dueDate?.toIso8601String(),
      'note': note,
      'status': status.name,
      'settled_at': settledAt?.toIso8601String(),
      'linked_transaction_id': linkedTransactionId,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory UdhaarModel.fromMap(Map<String, dynamic> map) {
    final dueDateStr = map['due_date'] as String?;
    final settledAtStr = map['settled_at'] as String?;
    return UdhaarModel(
      id: map['id'] as String,
      type: UdhaarType.fromString(map['type'] as String?),
      personName: map['person_name'] as String,
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(map['date'] as String),
      dueDate: dueDateStr != null && dueDateStr.isNotEmpty
          ? DateTime.parse(dueDateStr)
          : null,
      note: map['note'] as String?,
      status: UdhaarStatus.fromString(map['status'] as String?),
      settledAt: settledAtStr != null && settledAtStr.isNotEmpty
          ? DateTime.parse(settledAtStr)
          : null,
      linkedTransactionId: map['linked_transaction_id'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}

class UdhaarSummary {
  final double toReceivePending;
  final double toPayPending;
  final double totalSettled;

  const UdhaarSummary({
    required this.toReceivePending,
    required this.toPayPending,
    required this.totalSettled,
  });

  double get netBalance => toReceivePending - toPayPending;

  static UdhaarSummary fromEntries(List<UdhaarModel> entries) {
    double toReceive = 0;
    double toPay = 0;
    double settled = 0;
    for (final e in entries) {
      if (e.isSettled) {
        settled += e.amount;
      } else if (e.type == UdhaarType.lent) {
        toReceive += e.amount;
      } else {
        toPay += e.amount;
      }
    }
    return UdhaarSummary(
      toReceivePending: toReceive,
      toPayPending: toPay,
      totalSettled: settled,
    );
  }
}
