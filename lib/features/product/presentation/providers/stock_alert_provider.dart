import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'product_provider.dart';
import '../../data/models/product_model.dart';

/// Provider that calculates current stock alerts (Low Stock and Out of Stock)
/// based on the raw product list. Reactive to any stock changes.
final stockAlertListProvider = Provider<List<ProductModel>>((ref) {
  final productsAsync = ref.watch(productListProvider);
  
  return productsAsync.when(
    data: (products) {
      return products.where((p) => p.isLowStock || p.stock <= 0).toList()
        ..sort((a, b) {
          // Put out of stock first
          if (a.stock <= 0 && b.stock > 0) return -1;
          if (a.stock > 0 && b.stock <= 0) return 1;
          // Then sort by stock level ascending
          return a.stock.compareTo(b.stock);
        });
    },
    loading: () => [],
    error: (_, __) => [],
  );
});

/// Provider for the count of active alerts
final stockAlertCountProvider = Provider<int>((ref) {
  return ref.watch(stockAlertListProvider).length;
});
