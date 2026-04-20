import '../../data/models/location_model.dart';
import '../../../../core/database/database_helper.dart';

class LocationRepository {
  final DatabaseHelper _db = DatabaseHelper();

  Future<List<LocationModel>> getAll() async {
    final rows = await _db.query('locations', orderBy: 'name ASC');
    return rows.map(LocationModel.fromMap).toList();
  }

  Future<void> insert(LocationModel loc) async {
    await _db.insert('locations', loc.toMap());
  }

  Future<void> update(LocationModel loc) async {
    await _db.update('locations', loc.toMap(), 'id = ?', [loc.id]);
  }

  Future<void> delete(String id) async {
    await _db.delete('locations', 'id = ?', [id]);
  }
}
