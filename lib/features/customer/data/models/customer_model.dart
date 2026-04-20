class CustomerModel {
  final String id;
  final String name;
  final String? phone;
  final double totalDebt;
  final DateTime createdAt;

  const CustomerModel({
    required this.id,
    required this.name,
    this.phone,
    this.totalDebt = 0,
    required this.createdAt,
  });

  bool get hasDebt => totalDebt > 0;

  factory CustomerModel.fromMap(Map<String, dynamic> map) => CustomerModel(
        id: map['id'],
        name: map['name'],
        phone: map['phone'],
        totalDebt: (map['total_debt'] as num).toDouble(),
        createdAt: DateTime.parse(map['created_at']),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'phone': phone,
        'total_debt': totalDebt,
        'created_at': createdAt.toIso8601String(),
      };

  CustomerModel copyWith({String? name, String? phone, double? totalDebt}) =>
      CustomerModel(
        id: id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        totalDebt: totalDebt ?? this.totalDebt,
        createdAt: createdAt,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CustomerModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
