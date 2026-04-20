import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/transaction_model.dart';
import 'transaction_provider.dart';
import '../../../customer/presentation/providers/customer_provider.dart';

final debtHistoryProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repo = ref.read(transactionRepositoryProvider);
  return repo.getAllDebts();
});

class DebtNotifier extends StateNotifier<AsyncValue<List<Map<String, dynamic>>>> {
  final Ref ref;
  DebtNotifier(this.ref) : super(const AsyncValue.loading()) {
    refresh();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => ref.read(transactionRepositoryProvider).getAllDebts());
  }

  Future<void> pay(String debtId, double amount, {required String customerId}) async {
    await ref.read(transactionRepositoryProvider).payDebt(debtId, amount);
    
    // Refresh both customer and global debt list
    await ref.read(customerListProvider.notifier).refresh();
    
    // Invalidate reports to reflect new revenue
    ref.invalidate(weeklyRevenueProvider);
    ref.invalidate(dailyReportProvider(DateTime.now()));
    
    await refresh();
  }
}

final debtListProvider = StateNotifierProvider<DebtNotifier, AsyncValue<List<Map<String, dynamic>>>>((ref) {
  return DebtNotifier(ref);
});
