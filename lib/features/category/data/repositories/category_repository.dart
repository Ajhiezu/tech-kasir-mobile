import '../../data/models/category_model.dart';
import '../../../../core/database/database_helper.dart';

class CategoryRepository {
  final DatabaseHelper _db = DatabaseHelper();

  Future<List<CategoryModel>> getAll() async {
    final rows = await _db.query('categories', orderBy: 'name ASC');
    return rows.map(CategoryModel.fromMap).toList();
  }

  Future<CategoryModel?> getById(String id) async {
    final rows =
        await _db.query('categories', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return CategoryModel.fromMap(rows.first);
  }

  Future<void> insert(CategoryModel cat) async {
    await _db.insert('categories', cat.toMap());
  }

  Future<void> update(CategoryModel cat) async {
    await _db.update('categories', cat.toMap(), 'id = ?', [cat.id]);
  }

  Future<void> delete(String id) async {
    await _db.delete('categories', 'id = ?', [id]);
  }
}
