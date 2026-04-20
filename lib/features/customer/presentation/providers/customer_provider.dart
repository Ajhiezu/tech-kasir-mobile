import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/customer_model.dart';
import '../../data/repositories/customer_repository.dart';

final customerRepositoryProvider =
    Provider<CustomerRepository>((ref) => CustomerRepository());

final customerListProvider =
    AsyncNotifierProvider<CustomerListNotifier, List<CustomerModel>>(
  CustomerListNotifier.new,
);

class CustomerListNotifier extends AsyncNotifier<List<CustomerModel>> {
  @override
  Future<List<CustomerModel>> build() async {
    return ref.read(customerRepositoryProvider).getAll();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
        () => ref.read(customerRepositoryProvider).getAll());
  }

  Future<CustomerModel> addOrGet(String name, String? phone) async {
    final existing = state.valueOrNull?.where(
      (c) => c.name.toLowerCase() == name.toLowerCase(),
    );
    if (existing != null && existing.isNotEmpty) return existing.first;

    final customer = CustomerModel(
      id: const Uuid().v4(),
      name: name,
      phone: phone,
      createdAt: DateTime.now(),
    );
    await ref.read(customerRepositoryProvider).insert(customer);
    await refresh();
    return customer;
  }

  Future<void> add(CustomerModel customer) async {
    await ref.read(customerRepositoryProvider).insert(customer);
    await refresh();
  }

  Future<void> edit(CustomerModel customer) async {
    await ref.read(customerRepositoryProvider).update(customer);
    await refresh();
  }

  Future<void> remove(String id) async {
    await ref.read(customerRepositoryProvider).delete(id);
    await refresh();
  }
}
