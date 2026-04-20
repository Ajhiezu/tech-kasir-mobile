import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/category_model.dart';
import '../../data/repositories/category_repository.dart';

final categoryRepositoryProvider =
    Provider<CategoryRepository>((ref) => CategoryRepository());

final categoryListProvider =
    AsyncNotifierProvider<CategoryListNotifier, List<CategoryModel>>(
  CategoryListNotifier.new,
);

class CategoryListNotifier extends AsyncNotifier<List<CategoryModel>> {
  @override
  Future<List<CategoryModel>> build() async {
    return ref.read(categoryRepositoryProvider).getAll();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
        () => ref.read(categoryRepositoryProvider).getAll());
  }

  Future<void> add(String name, int colorValue) async {
    final cat = CategoryModel(
      id: const Uuid().v4(),
      name: name,
      colorValue: colorValue,
      createdAt: DateTime.now(),
    );
    await ref.read(categoryRepositoryProvider).insert(cat);
    await refresh();
  }

  Future<void> edit(CategoryModel cat) async {
    await ref.read(categoryRepositoryProvider).update(cat);
    await refresh();
  }

  Future<void> remove(String id) async {
    await ref.read(categoryRepositoryProvider).delete(id);
    await refresh();
  }
}
