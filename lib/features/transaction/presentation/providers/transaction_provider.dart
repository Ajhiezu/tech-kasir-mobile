import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/transaction_model.dart';
import '../../data/repositories/transaction_repository.dart';
import 'cart_provider.dart';
import '../../../product/presentation/providers/product_provider.dart';
import '../../../customer/presentation/providers/customer_provider.dart';
import '../../../expense/presentation/providers/expense_provider.dart';

final transactionRepositoryProvider =
    Provider<TransactionRepository>((ref) => TransactionRepository());

final transactionListProvider =
    AsyncNotifierProvider<TransactionListNotifier, List<TransactionModel>>(
  TransactionListNotifier.new,
);

class TransactionListNotifier
    extends AsyncNotifier<List<TransactionModel>> {
  @override
  Future<List<TransactionModel>> build() async {
    return ref.read(transactionRepositoryProvider).getAll(date: DateTime.now());
  }

  Future<void> refresh({DateTime? date}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() =>
        ref.read(transactionRepositoryProvider).getAll(date: date ?? DateTime.now()));
  }

  Future<TransactionModel?> checkout({
    required String paymentMethod, // 'cash', 'qris', 'debt'
    required double paidAmount,
    String? customerId,
    String? customerName,
    String? note,
  }) async {
    final cartItems = ref.read(cartProvider);
    if (cartItems.isEmpty) return null;

    final cart = ref.read(cartProvider.notifier);
    final total = ref.read(cartTotalProvider);
    final change = paymentMethod == 'cash' ? (paidAmount - total).clamp(0.0, double.infinity).toDouble() : 0.0;

    final txId = const Uuid().v4();
    final now = DateTime.now();

    final items = cartItems.map((item) {
      return TransactionItemModel(
        id: const Uuid().v4(),
        transactionId: txId,
        productId: item.product.id,
        productName: item.product.name,
        quantity: item.quantity,
        unitType: item.unitType,
        price: item.pricePerUnit,
        subtotal: item.subtotal,
      );
    }).toList();

    final isUnderpaid = paidAmount < total && (paymentMethod == 'cash' || paymentMethod == 'qris');
    final isFullDebt = paymentMethod == 'debt';
    final hasRemainingBalance = isUnderpaid || isFullDebt;

    final tx = TransactionModel(
      id: txId,
      customerId: customerId,
      customerName: customerName,
      total: total,
      paymentMethod: paymentMethod,
      paidAmount: isFullDebt ? 0 : paidAmount,
      changeAmount: change,
      status: hasRemainingBalance ? 'debt' : 'completed',
      note: note,
      createdAt: now,
      items: items,
    );

    DebtModel? debt;
    if (hasRemainingBalance && customerId != null) {
      debt = DebtModel(
        id: const Uuid().v4(),
        customerId: customerId,
        transactionId: txId,
        amount: total,
        paidAmount: isFullDebt ? 0 : paidAmount,
        status: isFullDebt ? 'unpaid' : 'partial',
        createdAt: now,
      );
    }

    final Map<String, double> deductedStocks = {};
    for (final item in cartItems) {
      final deducted = item.product.isWeight ? item.quantity * item.unitQty : item.quantity;
      deductedStocks[item.product.id] = deducted;
    }

    await ref.read(transactionRepositoryProvider).insertTransaction(
          tx,
          deductedStocks,
          debt: debt,
        );

    if (debt != null) {
      final customers = ref.read(customerListProvider).valueOrNull ?? [];
      final customer = customers.firstWhere((c) => c.id == customerId,
          orElse: () => customers.first);
      final addedDebt = total - (isFullDebt ? 0 : paidAmount);
      await ref.read(customerRepositoryProvider).updateDebt(
            customerId!,
            (customer.totalDebt + addedDebt).toDouble(),
          );
    }

    // Clear cart & refresh
    cart.clear();
    ref.read(productListProvider.notifier).refresh();
    ref.read(customerListProvider.notifier).refresh();
    ref.read(expenseListProvider.notifier).refresh();
    ref.invalidate(dailyExpenseTotalProvider(DateTime.now()));
    await refresh();

    return tx;
  }
}

// Daily report provider
final dailyReportProvider = FutureProvider.family<Map<String, dynamic>, DateTime>(
  (ref, date) async {
    return ref.read(transactionRepositoryProvider).getDailySummary(date);
  },
);

final topProductsProvider = FutureProvider.family<List<Map<String, dynamic>>, DateTime>(
  (ref, date) async {
    return ref.read(transactionRepositoryProvider).getTopProducts(date);
  },
);

final weeklyRevenueProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) async {
    return ref.read(transactionRepositoryProvider).getWeeklyRevenue();
  },
);
