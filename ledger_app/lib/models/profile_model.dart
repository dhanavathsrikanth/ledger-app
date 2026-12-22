class UserProfileModel {
  final String id;
  final String? email;
  final String displayName;
  final String currencySymbol;
  final bool isCompleted;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserProfileModel({
    required this.id,
    this.email,
    this.displayName = 'Ledger User',
    this.currencySymbol = '₹',
    this.isCompleted = false,
    this.createdAt,
    this.updatedAt,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      id: json['id']?.toString() ?? 'guest',
      email: json['email']?.toString(),
      displayName: json['display_name']?.toString() ?? 'Ledger User',
      currencySymbol: json['currency_symbol']?.toString() ?? '₹',
      isCompleted: json['is_completed'] as bool? ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'display_name': displayName,
      'currency_symbol': currencySymbol,
      'is_completed': isCompleted,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  UserProfileModel copyWith({
    String? id,
    String? email,
    String? displayName,
    String? currencySymbol,
    bool? isCompleted,
  }) {
    return UserProfileModel(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}
