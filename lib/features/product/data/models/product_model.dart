import 'product_unit_model.dart';

enum ProductType { unit, weight }

class ProductModel {
  final String id;
  final String name;
  final String? categoryId;
  final String? categoryName;
  final String? locationId;
  final String? locationName;
  final ProductType type;
  final double price; // per pcs (unit) or per kg (weight)
  final double stock; // pcs or kg
  final String? barcode;
  final bool isActive;
  final DateTime createdAt;
  final List<ProductUnitModel> units; // Fractional/Custom unit pricing

  const ProductModel({
    required this.id,
    required this.name,
    this.categoryId,
    this.categoryName,
    this.locationId,
    this.locationName,
    required this.type,
    required this.price,
    required this.stock,
    this.barcode,
    this.isActive = true,
    required this.createdAt,
    this.units = const [],
  });

  bool get isWeight => type == ProductType.weight;
  bool get isLowStock {
    if (isWeight) return stock < 2; // < 2 kg
    return stock < 5; // < 5 pcs
  }

  double priceForQuantity(double qty) => price * qty;

  factory ProductModel.fromMap(Map<String, dynamic> map, {List<ProductUnitModel> units = const []}) => ProductModel(
        id: map['id'],
        name: map['name'],
        categoryId: map['category_id'],
        categoryName: map['category_name'],
        locationId: map['location_id'],
        locationName: map['location_name'],
        type: map['type'] == 'weight' ? ProductType.weight : ProductType.unit,
        price: (map['price'] as num).toDouble(),
        stock: (map['stock'] as num).toDouble(),
        barcode: map['barcode'],
        isActive: (map['is_active'] as int?) == 1,
        createdAt: DateTime.parse(map['created_at']),
        units: units,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'category_id': categoryId,
        'location_id': locationId,
        'type': type == ProductType.weight ? 'weight' : 'unit',
        'price': price,
        'stock': stock,
        'barcode': barcode,
        'is_active': isActive ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  ProductModel copyWith({
    String? name,
    String? categoryId,
    String? locationId,
    ProductType? type,
    double? price,
    double? stock,
    String? barcode,
    bool? isActive,
    List<ProductUnitModel>? units,
  }) =>
      ProductModel(
        id: id,
        name: name ?? this.name,
        categoryId: categoryId ?? this.categoryId,
        locationId: locationId ?? this.locationId,
        type: type ?? this.type,
        price: price ?? this.price,
        stock: stock ?? this.stock,
        barcode: barcode ?? this.barcode,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt,
        units: units ?? this.units,
      );
}
