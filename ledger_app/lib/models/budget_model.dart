class BudgetConfigModel {
  final String? id;
  final String? userId;
  final double totalBudget;
  final Map<String, double> categoryBudgets;
  final int cycleStartDay; // 1..28 (e.g., 1st or 25th payday)
  final DateTime? updatedAt;

  const BudgetConfigModel({
    this.id,
    this.userId,
    this.totalBudget = 0,
    this.categoryBudgets = const {},
    this.cycleStartDay = 1,
    this.updatedAt,
  });

  factory BudgetConfigModel.fromJson(Map<String, dynamic> json) {
    final rawMap = json['category_budgets'];
    final Map<String, double> parsedMap = {};
    if (rawMap is Map) {
      rawMap.forEach((key, value) {
        final v = (value is num)
            ? value.toDouble()
            : double.tryParse(value?.toString() ?? '0') ?? 0.0;
        if (v > 0) {
          parsedMap[key.toString()] = v;
        }
      });
    }

    return BudgetConfigModel(
      id: json['id']?.toString(),
      userId: json['user_id']?.toString(),
      totalBudget: (json['total_budget'] is num)
          ? (json['total_budget'] as num).toDouble()
          : double.tryParse(json['total_budget']?.toString() ?? '0') ?? 0.0,
      categoryBudgets: parsedMap,
      cycleStartDay: ((json['cycle_start_day'] as num?)?.toInt() ?? 1).clamp(1, 28),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson({String? overrideUserId}) {
    return {
      if (id != null) 'id': id,
      if (overrideUserId != null || userId != null)
        'user_id': overrideUserId ?? userId,
      'total_budget': totalBudget,
      'category_budgets': categoryBudgets,
      'cycle_start_day': cycleStartDay.clamp(1, 28),
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  BudgetConfigModel copyWith({
    String? id,
    String? userId,
    double? totalBudget,
    Map<String, double>? categoryBudgets,
    int? cycleStartDay,
  }) {
    return BudgetConfigModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      totalBudget: totalBudget ?? this.totalBudget,
      categoryBudgets: categoryBudgets ?? this.categoryBudgets,
      cycleStartDay: cycleStartDay ?? this.cycleStartDay,
      updatedAt: DateTime.now(),
    );
  }
}
