class TransactionSplit {
  final String categoryId;
  final String? subcategoryId;
  final double amount;
  final String? note;

  const TransactionSplit({
    required this.categoryId,
    this.subcategoryId,
    required this.amount,
    this.note,
  });

  factory TransactionSplit.fromJson(Map<String, dynamic> json) {
    return TransactionSplit(
      categoryId: json['category_id']?.toString() ?? 'gifts',
      subcategoryId: json['subcategory_id']?.toString(),
      amount: (json['amount'] is num)
          ? (json['amount'] as num).toDouble()
          : double.tryParse(json['amount']?.toString() ?? '0') ?? 0.0,
      note: json['note']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'category_id': categoryId,
      if (subcategoryId != null) 'subcategory_id': subcategoryId,
      'amount': amount,
      if (note != null && note!.isNotEmpty) 'note': note,
    };
  }
}

class TransactionModel {
  final String id;
  final String? userId;
  final String title;
  final double amount;
  final String type; // 'expense' | 'income'
  final String categoryId;
  final String? subcategoryId;
  final DateTime date;
  final String paymentMethod;
  final String? note;
  final String? merchant;
  final bool isRecurring;
  final String? recurringFrequency; // 'daily' | 'weekly' | 'monthly' | 'yearly'
  final List<TransactionSplit> splits;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const TransactionModel({
    required this.id,
    this.userId,
    required this.title,
    required this.amount,
    required this.type,
    required this.categoryId,
    this.subcategoryId,
    required this.date,
    this.paymentMethod = 'UPI',
    this.note,
    this.merchant,
    this.isRecurring = false,
    this.recurringFrequency,
    this.splits = const [],
    this.createdAt,
    this.updatedAt,
  });

  bool get isExpense => type == 'expense';
  bool get isIncome => type == 'income';
  bool get isSplit => splits.length > 1;

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    final rawDate = json['date']?.toString();
    final parsedDate = rawDate != null
        ? DateTime.tryParse(rawDate) ?? DateTime.now()
        : DateTime.now();

    final rawSplits = json['splits'];
    final List<TransactionSplit> parsedSplits = [];
    if (rawSplits is List) {
      for (final item in rawSplits.whereType<Map>()) {
        parsedSplits.add(
          TransactionSplit.fromJson(Map<String, dynamic>.from(item)),
        );
      }
    }

    return TransactionModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString(),
      title: json['title']?.toString() ?? '',
      amount: (json['amount'] is num)
          ? (json['amount'] as num).toDouble()
          : double.tryParse(json['amount']?.toString() ?? '0') ?? 0.0,
      type: json['type']?.toString() ?? 'expense',
      categoryId: json['category_id']?.toString() ?? 'gifts',
      subcategoryId: json['subcategory_id']?.toString(),
      date: parsedDate,
      paymentMethod: json['payment_method']?.toString() ?? 'UPI',
      note: json['note']?.toString(),
      merchant: json['merchant']?.toString(),
      isRecurring: json['is_recurring'] as bool? ?? false,
      recurringFrequency: json['recurring_frequency']?.toString(),
      splits: parsedSplits,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson({String? overrideUserId}) {
    final isoDate =
        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return {
      'id': id,
      if (overrideUserId != null || userId != null)
        'user_id': overrideUserId ?? userId,
      'title': title,
      'amount': amount,
      'type': type,
      'category_id': categoryId,
      'subcategory_id': subcategoryId,
      'date': isoDate,
      'payment_method': paymentMethod,
      'note': note,
      'merchant': merchant,
      'is_recurring': isRecurring,
      'recurring_frequency': isRecurring ? (recurringFrequency ?? 'monthly') : null,
      'splits': splits.isEmpty ? null : splits.map((s) => s.toJson()).toList(),
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  TransactionModel copyWith({
    String? id,
    String? userId,
    String? title,
    double? amount,
    String? type,
    String? categoryId,
    String? subcategoryId,
    bool clearSubcategory = false,
    DateTime? date,
    String? paymentMethod,
    String? note,
    String? merchant,
    bool? isRecurring,
    String? recurringFrequency,
    List<TransactionSplit>? splits,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      subcategoryId:
          clearSubcategory ? null : (subcategoryId ?? this.subcategoryId),
      date: date ?? this.date,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      note: note ?? this.note,
      merchant: merchant ?? this.merchant,
      isRecurring: isRecurring ?? this.isRecurring,
      recurringFrequency: recurringFrequency ?? this.recurringFrequency,
      splits: splits ?? this.splits,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
