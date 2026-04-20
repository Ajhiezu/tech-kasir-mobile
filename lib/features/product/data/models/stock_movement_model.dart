import 'package:equatable/equatable.dart';

class StockMovementModel extends Equatable {
  final String id;
  final String productId;
  final String type; // 'purchase', 'sale', 'adjustment', 'return'
  final String? referenceId; // transaction_id or purchase_id
  final double quantity; // positive or negative
  final double previousStock;
  final double newStock;
  final String? note;
  final DateTime createdAt;

  const StockMovementModel({
    required this.id,
    required this.productId,
    required this.type,
    this.referenceId,
    required this.quantity,
    required this.previousStock,
    required this.newStock,
    this.note,
    required this.createdAt,
  });

  factory StockMovementModel.fromMap(Map<String, dynamic> map) {
    return StockMovementModel(
      id: map['id'] as String,
      productId: map['product_id'] as String,
      type: map['type'] as String,
      referenceId: map['reference_id'] as String?,
      quantity: (map['quantity'] as num).toDouble(),
      previousStock: (map['previous_stock'] as num).toDouble(),
      newStock: (map['new_stock'] as num).toDouble(),
      note: map['note'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'product_id': productId,
      'type': type,
      'reference_id': referenceId,
      'quantity': quantity,
      'previous_stock': previousStock,
      'new_stock': newStock,
      'note': note,
      'created_at': createdAt.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [
        id,
        productId,
        type,
        referenceId,
        quantity,
        previousStock,
        newStock,
        note,
        createdAt,
      ];
}
