class CategoryModel {
  final String id;
  final String? userId;
  final String name;
  final String type; // 'expense' | 'income'
  final String iconName;
  final String colorHex;
  final String? parentId; // null for top-level category, parent ID for subcategory
  final int sortOrder;
  final bool isDefault;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const CategoryModel({
    required this.id,
    this.userId,
    required this.name,
    required this.type,
    this.iconName = 'category',
    this.colorHex = '#64748B',
    this.parentId,
    this.sortOrder = 0,
    this.isDefault = false,
    this.createdAt,
    this.updatedAt,
  });

  bool get isSubcategory => parentId != null && parentId!.isNotEmpty;
  bool get isExpense => type == 'expense';
  bool get isIncome => type == 'income';

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString(),
      name: json['name']?.toString() ?? 'Category',
      type: json['type']?.toString() ?? 'expense',
      iconName: json['icon_name']?.toString() ?? 'category',
      colorHex: json['color_hex']?.toString() ?? '#64748B',
      parentId: json['parent_id']?.toString(),
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      isDefault: json['is_default'] as bool? ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson({String? overrideUserId}) {
    return {
      'id': id,
      if (overrideUserId != null || userId != null)
        'user_id': overrideUserId ?? userId,
      'name': name,
      'type': type,
      'icon_name': iconName,
      'color_hex': colorHex,
      'parent_id': parentId,
      'sort_order': sortOrder,
      'is_default': isDefault,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  CategoryModel copyWith({
    String? id,
    String? userId,
    String? name,
    String? type,
    String? iconName,
    String? colorHex,
    String? parentId,
    bool clearParentId = false,
    int? sortOrder,
    bool? isDefault,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      type: type ?? this.type,
      iconName: iconName ?? this.iconName,
      colorHex: colorHex ?? this.colorHex,
      parentId: clearParentId ? null : (parentId ?? this.parentId),
      sortOrder: sortOrder ?? this.sortOrder,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
