import 'package:equatable/equatable.dart';

class ProductUnitModel extends Equatable {
  final String id;
  final String productId;
  final String unitName; // "1/2 kg", "1 Ons"
  final double unitQty; // 0.5, 0.1
  final double price;

  const ProductUnitModel({
    required this.id,
    required this.productId,
    required this.unitName,
    required this.unitQty,
    required this.price,
  });

  factory ProductUnitModel.fromMap(Map<String, dynamic> map) {
    return ProductUnitModel(
      id: map['id'] as String,
      productId: map['product_id'] as String,
      unitName: map['unit_name'] as String,
      unitQty: (map['unit_qty'] as num).toDouble(),
      price: (map['price'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'product_id': productId,
      'unit_name': unitName,
      'unit_qty': unitQty,
      'price': price,
    };
  }

  ProductUnitModel copyWith({
    String? id,
    String? productId,
    String? unitName,
    double? unitQty,
    double? price,
  }) {
    return ProductUnitModel(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      unitName: unitName ?? this.unitName,
      unitQty: unitQty ?? this.unitQty,
      price: price ?? this.price,
    );
  }

  @override
  List<Object?> get props => [id, productId, unitName, unitQty, price];
}
