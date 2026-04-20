import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/expense_model.dart';
import '../../data/repositories/expense_repository.dart';

final expenseRepositoryProvider =
    Provider<ExpenseRepository>((ref) => ExpenseRepository());

final expenseListProvider =
    AsyncNotifierProvider<ExpenseListNotifier, List<ExpenseModel>>(
  ExpenseListNotifier.new,
);

class ExpenseListNotifier extends AsyncNotifier<List<ExpenseModel>> {
  @override
  Future<List<ExpenseModel>> build() async {
    return ref.read(expenseRepositoryProvider).getAll(date: DateTime.now());
  }

  Future<void> refresh({DateTime? date}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() =>
        ref.read(expenseRepositoryProvider).getAll(date: date ?? DateTime.now()));
  }

  Future<void> add({
    required String category,
    required double amount,
    String? supplierId,
    String? note,
  }) async {
    final expense = ExpenseModel(
      id: const Uuid().v4(),
      category: category,
      supplierId: supplierId,
      amount: amount,
      note: note,
      createdAt: DateTime.now(),
    );
    await ref.read(expenseRepositoryProvider).insert(expense);
    await refresh();
  }

  Future<void> remove(String id) async {
    await ref.read(expenseRepositoryProvider).delete(id);
    await refresh();
  }
}

final dailyExpenseTotalProvider =
    FutureProvider.family<double, DateTime>((ref, date) async {
  return ref.read(expenseRepositoryProvider).getTotalByDate(date);
});
