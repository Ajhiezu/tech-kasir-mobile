import 'package:equatable/equatable.dart';

class PurchaseModel extends Equatable {
  final String id;
  final String? supplierId;
  final double total;
  final String? note;
  final DateTime createdAt;
  final List<PurchaseItemModel> items;
  final String? supplierName;

  const PurchaseModel({
    required this.id,
    this.supplierId,
    required this.total,
    this.note,
    required this.createdAt,
    this.items = const [],
    this.supplierName,
  });

  factory PurchaseModel.fromMap(Map<String, dynamic> map, {List<PurchaseItemModel> items = const []}) {
    return PurchaseModel(
      id: map['id'] as String,
      supplierId: map['supplier_id'] as String?,
      total: (map['total'] as num).toDouble(),
      note: map['note'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      items: items,
      supplierName: map['supplier_name'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'supplier_id': supplierId,
      'total': total,
      'note': note,
      'created_at': createdAt.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [id, supplierId, total, note, createdAt, items, supplierName];
}

class PurchaseItemModel extends Equatable {
  final String id;
  final String purchaseId;
  final String productId;
  final String productName;
  final double quantity;
  final double buyPrice;
  final double subtotal;

  const PurchaseItemModel({
    required this.id,
    required this.purchaseId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.buyPrice,
    required this.subtotal,
  });

  factory PurchaseItemModel.fromMap(Map<String, dynamic> map) {
    return PurchaseItemModel(
      id: map['id'] as String,
      purchaseId: map['purchase_id'] as String,
      productId: map['product_id'] as String,
      productName: map['product_name'] as String,
      quantity: (map['quantity'] as num).toDouble(),
      buyPrice: (map['buy_price'] as num).toDouble(),
      subtotal: (map['subtotal'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'purchase_id': purchaseId,
      'product_id': productId,
      'product_name': productName,
      'quantity': quantity,
      'buy_price': buyPrice,
      'subtotal': subtotal,
    };
  }

  @override
  List<Object?> get props => [id, purchaseId, productId, productName, quantity, buyPrice, subtotal];
}
