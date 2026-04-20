import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../data/models/location_model.dart';
import '../../data/repositories/location_repository.dart';

final locationRepositoryProvider =
    Provider<LocationRepository>((ref) => LocationRepository());

final locationListProvider =
    AsyncNotifierProvider<LocationListNotifier, List<LocationModel>>(
  LocationListNotifier.new,
);

class LocationListNotifier extends AsyncNotifier<List<LocationModel>> {
  @override
  Future<List<LocationModel>> build() async {
    return ref.read(locationRepositoryProvider).getAll();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
        () => ref.read(locationRepositoryProvider).getAll());
  }

  Future<void> add(String name, String? description) async {
    final loc = LocationModel(
      id: const Uuid().v4(),
      name: name,
      description: description,
      createdAt: DateTime.now(),
    );
    await ref.read(locationRepositoryProvider).insert(loc);
    await refresh();
  }

  Future<void> edit(LocationModel loc) async {
    await ref.read(locationRepositoryProvider).update(loc);
    await refresh();
  }

  Future<void> remove(String id) async {
    await ref.read(locationRepositoryProvider).delete(id);
    await refresh();
  }
}
