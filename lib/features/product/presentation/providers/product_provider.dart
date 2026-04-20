import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/product_model.dart';
import '../../data/repositories/product_repository.dart';

final productRepositoryProvider =
    Provider<ProductRepository>((ref) => ProductRepository());

// Filter state
final productCategoryFilterProvider = StateProvider<String?>((ref) => null);
final productSearchQueryProvider = StateProvider<String>((ref) => '');

final productListProvider =
    AsyncNotifierProvider<ProductListNotifier, List<ProductModel>>(
  ProductListNotifier.new,
);

class ProductListNotifier extends AsyncNotifier<List<ProductModel>> {
  @override
  Future<List<ProductModel>> build() async {
    final catId = ref.watch(productCategoryFilterProvider);
    return ref.read(productRepositoryProvider).getAll(categoryId: catId);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    final catId = ref.read(productCategoryFilterProvider);
    state = await AsyncValue.guard(
        () => ref.read(productRepositoryProvider).getAll(categoryId: catId));
  }

  Future<void> add(ProductModel product) async {
    await ref.read(productRepositoryProvider).insert(product);
    await refresh();
  }

  Future<void> edit(ProductModel product) async {
    await ref.read(productRepositoryProvider).update(product);
    await refresh();
  }

  Future<void> remove(String id) async {
    await ref.read(productRepositoryProvider).delete(id);
    await refresh();
  }

  Future<void> updateStock(String id, double newStock) async {
    await ref.read(productRepositoryProvider).updateStock(id, newStock);
    await refresh();
  }
}

// Filtered product list (by search query)
final filteredProductListProvider = Provider<AsyncValue<List<ProductModel>>>((ref) {
  final productsAsync = ref.watch(productListProvider);
  final query = ref.watch(productSearchQueryProvider).toLowerCase();
  return productsAsync.whenData((products) {
    if (query.isEmpty) return products;
    return products
        .where((p) => p.name.toLowerCase().contains(query))
        .toList();
  });
});

final lowStockProductsProvider = FutureProvider<List<ProductModel>>((ref) async {
  return ref.read(productRepositoryProvider).getLowStock();
});
