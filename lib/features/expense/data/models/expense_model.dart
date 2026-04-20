class ExpenseModel {
  final String id;
  final String category;
  final String? supplierId;
  final String? supplierName;
  final double amount;
  final String? note;
  final DateTime createdAt;

  const ExpenseModel({
    required this.id,
    required this.category,
    this.supplierId,
    this.supplierName,
    required this.amount,
    this.note,
    required this.createdAt,
  });

  factory ExpenseModel.fromMap(Map<String, dynamic> map) => ExpenseModel(
        id: map['id'],
        category: map['category'],
        supplierId: map['supplier_id'],
        supplierName: map['supplier_name'],
        amount: (map['amount'] as num).toDouble(),
        note: map['note'],
        createdAt: DateTime.parse(map['created_at']),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'category': category,
        'supplier_id': supplierId,
        'amount': amount,
        'note': note,
        'created_at': createdAt.toIso8601String(),
      };
}
