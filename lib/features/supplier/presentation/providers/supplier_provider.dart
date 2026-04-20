import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/supplier_model.dart';
import '../../data/repositories/supplier_repository.dart';

final supplierRepositoryProvider =
    Provider<SupplierRepository>((ref) => SupplierRepository());

final supplierListProvider =
    AsyncNotifierProvider<SupplierListNotifier, List<SupplierModel>>(
  SupplierListNotifier.new,
);

class SupplierListNotifier extends AsyncNotifier<List<SupplierModel>> {
  @override
  Future<List<SupplierModel>> build() async {
    return ref.read(supplierRepositoryProvider).getAll();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
        () => ref.read(supplierRepositoryProvider).getAll());
  }

  Future<void> add(SupplierModel supplier) async {
    await ref.read(supplierRepositoryProvider).insert(supplier);
    await refresh();
  }

  Future<void> edit(SupplierModel supplier) async {
    await ref.read(supplierRepositoryProvider).update(supplier);
    await refresh();
  }

  Future<void> remove(String id) async {
    await ref.read(supplierRepositoryProvider).delete(id);
    await refresh();
  }
}
