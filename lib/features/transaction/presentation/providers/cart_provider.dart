import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../product/data/models/product_model.dart';

// Cart item model
class CartItem {
  final ProductModel product;
  final double quantity;
  final String unitType; // 'pcs', '1kg', '0.5kg', '0.25kg'
  final double? customPrice; // Optional override price

  const CartItem({
    required this.product,
    required this.quantity,
    required this.unitType,
    this.customPrice,
  });

  double get unitQty {
    if (product.isWeight) {
      final matchedUnit = product.units.where((u) => u.unitName == unitType).firstOrNull;
      if (matchedUnit != null) return matchedUnit.unitQty;
      return 1.0;
    }
    return 1.0;
  }

  double get pricePerUnit => customPrice ?? (product.isWeight
      ? product.price * unitQty
      : product.price);

  double get subtotal => pricePerUnit * quantity;

  String get displayUnit =>
      product.isWeight ? unitType : '${quantity.toStringAsFixed(0)} pcs';

  CartItem copyWith({
    double? quantity,
    String? unitType,
    double? customPrice,
  }) {
    // We explicitly allow passing null to clear customPrice or keep current.
    // If a new customPrice is passed, it takes it. Otherwise it keeps it.
    // Wait, copyWith usually takes nullable but 'null' meaning 'unchanged'.
    return CartItem(
      product: product,
      quantity: quantity ?? this.quantity,
      unitType: unitType ?? this.unitType,
      customPrice: customPrice ?? this.customPrice,
    );
  }
}

class CartNotifier extends StateNotifier<List<CartItem>> {
  CartNotifier() : super([]);

  double _calculateStockUse(String productId, {int? excludeIndex}) {
    double total = 0;
    for (int i = 0; i < state.length; i++) {
      if (i == excludeIndex) continue;
      if (state[i].product.id == productId) {
        total += state[i].unitQty * state[i].quantity;
      }
    }
    return total;
  }

  String? addProduct(ProductModel product,
      {String unitType = 'pcs', double? customPrice}) {
    // Calculate new item's stock impact
    double newUnitQty = 1.0;
    if (product.isWeight) {
      final matchedUnit =
          product.units.where((u) => u.unitName == unitType).firstOrNull;
      newUnitQty = matchedUnit?.unitQty ?? 1.0;
    }

    final currentUse = _calculateStockUse(product.id);
    if (currentUse + newUnitQty > product.stock) {
      return 'Stok tidak mencukupi (Tersisa: ${product.stock})';
    }

    final idx = state.indexWhere(
      (i) =>
          i.product.id == product.id &&
          i.unitType == unitType &&
          i.customPrice == customPrice,
    );

    if (idx >= 0) {
      final updated = List<CartItem>.from(state);
      updated[idx] = updated[idx].copyWith(quantity: updated[idx].quantity + 1);
      state = updated;
    } else {
      state = [
        ...state,
        CartItem(
            product: product,
            quantity: 1,
            unitType: unitType,
            customPrice: customPrice)
      ];
    }
    return null;
  }

  String? updateQuantity(int index, double newQty) {
    if (newQty <= 0) {
      removeItem(index);
      return null;
    }

    final item = state[index];
    final otherUse = _calculateStockUse(item.product.id, excludeIndex: index);
    final totalUse = otherUse + (item.unitQty * newQty);

    if (totalUse > item.product.stock) {
      return 'Stok tidak mencukupi (Maksimum: ${item.product.stock})';
    }

    final updated = List<CartItem>.from(state);
    updated[index] = updated[index].copyWith(quantity: newQty);
    state = updated;
    return null;
  }

  String? updateUnitType(int index, String unitType) {
    final item = state[index];
    
    // Find unit qty for the new unit type
    double newUnitQty = 1.0;
    final matchedUnit = item.product.units.where((u) => u.unitName == unitType).firstOrNull;
    newUnitQty = matchedUnit?.unitQty ?? 1.0;

    final otherUse = _calculateStockUse(item.product.id, excludeIndex: index);
    final totalUse = otherUse + (newUnitQty * item.quantity);

    if (totalUse > item.product.stock) {
      return 'Gagal ganti satuan: stok tidak mencukupi';
    }

    final updated = List<CartItem>.from(state);
    updated[index] = updated[index].copyWith(unitType: unitType);
    state = updated;
    return null;
  }

  void removeItem(int index) {
    final updated = List<CartItem>.from(state)..removeAt(index);
    state = updated;
  }

  void clear() => state = [];

  double get total => state.fold(0, (sum, item) => sum + item.subtotal);
  int get itemCount => state.length;
  bool get isEmpty => state.isEmpty;
}

final cartProvider =
    StateNotifierProvider<CartNotifier, List<CartItem>>(
  (ref) => CartNotifier(),
);

final cartTotalProvider = Provider<double>((ref) {
  final items = ref.watch(cartProvider);
  return items.fold(0, (sum, item) => sum + item.subtotal);
});

final cartCountProvider = Provider<int>((ref) {
  return ref.watch(cartProvider).length;
});
