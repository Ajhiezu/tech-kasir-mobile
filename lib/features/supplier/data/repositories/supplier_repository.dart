import '../../data/models/supplier_model.dart';
import '../../../../core/database/database_helper.dart';

class SupplierRepository {
  final DatabaseHelper _db = DatabaseHelper();

  Future<List<SupplierModel>> getAll() async {
    final rows = await _db.query('suppliers', orderBy: 'name ASC');
    return rows.map(SupplierModel.fromMap).toList();
  }

  Future<void> insert(SupplierModel supplier) async {
    await _db.insert('suppliers', supplier.toMap());
  }

  Future<void> update(SupplierModel supplier) async {
    await _db.update('suppliers', supplier.toMap(), 'id = ?', [supplier.id]);
  }

  Future<void> delete(String id) async {
    await _db.delete('suppliers', 'id = ?', [id]);
  }
}
