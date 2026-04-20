import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/purchase_model.dart';
import '../../data/repositories/purchase_repository.dart';
import '../../../product/presentation/providers/product_provider.dart';
import '../../../expense/presentation/providers/expense_provider.dart';

final purchaseRepositoryProvider = Provider((ref) => PurchaseRepository());

final purchaseListProvider = AsyncNotifierProvider<PurchaseListNotifier, List<PurchaseModel>>(PurchaseListNotifier.new);

class PurchaseListNotifier extends AsyncNotifier<List<PurchaseModel>> {
  @override
  Future<List<PurchaseModel>> build() async {
    return ref.read(purchaseRepositoryProvider).getAllPurchases();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(purchaseRepositoryProvider).getAllPurchases());
  }

  Future<void> createPurchase({
    required String? supplierId,
    required double total,
    required String? note,
    required List<PurchaseItemModel> items,
  }) async {
    final purchaseId = const Uuid().v4();
    
    // Assign proper purchaseId to items to satisfy SQLite Foreign Key constraints
    final boundItems = items.map((item) => PurchaseItemModel(
      id: item.id,
      purchaseId: purchaseId,
      productId: item.productId,
      productName: item.productName,
      quantity: item.quantity,
      buyPrice: item.buyPrice,
      subtotal: item.subtotal,
    )).toList();

    final purchase = PurchaseModel(
      id: purchaseId,
      supplierId: supplierId,
      total: total,
      note: note,
      createdAt: DateTime.now(),
      items: boundItems,
    );

    await ref.read(purchaseRepositoryProvider).insertPurchase(purchase);
    
    // Refresh related providers
    ref.read(productListProvider.notifier).refresh();
    ref.read(expenseListProvider.notifier).refresh();
    ref.invalidate(dailyExpenseTotalProvider(DateTime.now()));
    await refresh();
  }
}

// Purchase Cart Models & Providers

class PurchaseCartItem {
  final String productId;
  final String productName;
  final double quantity;
  final double buyPrice;
  final bool isWeight;
  
  PurchaseCartItem({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.buyPrice,
    required this.isWeight,
  });
  
  double get subtotal => quantity * buyPrice;

  PurchaseCartItem copyWith({
    String? productId,
    String? productName,
    double? quantity,
    double? buyPrice,
    bool? isWeight,
  }) {
    return PurchaseCartItem(
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      quantity: quantity ?? this.quantity,
      buyPrice: buyPrice ?? this.buyPrice,
      isWeight: isWeight ?? this.isWeight,
    );
  }
}

final purchaseCartProvider = StateNotifierProvider<PurchaseCartNotifier, List<PurchaseCartItem>>((ref) => PurchaseCartNotifier());

final purchaseCartTotalProvider = Provider<double>((ref) {
  final items = ref.watch(purchaseCartProvider);
  return items.fold(0.0, (sum, item) => sum + item.subtotal);
});

class PurchaseCartNotifier extends StateNotifier<List<PurchaseCartItem>> {
  PurchaseCartNotifier() : super([]);

  void addItem(PurchaseCartItem item) {
    // If same product exists, update its quantity. Update price if changed?
    // Here we'll just match by product ID for simplicity and override price to newly entered, update qty.
    final existingIndex = state.indexWhere((element) => element.productId == item.productId);
    
    if (existingIndex >= 0) {
      final existing = state[existingIndex];
      final updated = List<PurchaseCartItem>.from(state);
      updated[existingIndex] = existing.copyWith(
        quantity: existing.quantity + item.quantity,
        buyPrice: item.buyPrice, // usually last price takes precedence
      );
      state = updated;
    } else {
      state = [...state, item];
    }
  }

  void updateQuantity(int index, double quantity) {
    if (quantity <= 0) {
      removeItem(index);
      return;
    }
    final updated = List<PurchaseCartItem>.from(state);
    updated[index] = updated[index].copyWith(quantity: quantity);
    state = updated;
  }
  
  void updatePrice(int index, double price) {
    if (price < 0) return;
    final updated = List<PurchaseCartItem>.from(state);
    updated[index] = updated[index].copyWith(buyPrice: price);
    state = updated;
  }

  void removeItem(int index) {
    final updated = List<PurchaseCartItem>.from(state);
    updated.removeAt(index);
    state = updated;
  }

  void clear() {
    state = [];
  }
}
