import '../../data/models/customer_model.dart';
import '../../../../core/database/database_helper.dart';

class CustomerRepository {
  final DatabaseHelper _db = DatabaseHelper();

  Future<List<CustomerModel>> getAll() async {
    final rows =
        await _db.query('customers', orderBy: 'name ASC');
    return rows.map(CustomerModel.fromMap).toList();
  }

  Future<CustomerModel?> getById(String id) async {
    final rows =
        await _db.query('customers', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return CustomerModel.fromMap(rows.first);
  }

  Future<void> insert(CustomerModel customer) async {
    await _db.insert('customers', customer.toMap());
  }

  Future<void> update(CustomerModel customer) async {
    await _db.update('customers', customer.toMap(), 'id = ?', [customer.id]);
  }

  Future<void> updateDebt(String id, double totalDebt) async {
    await _db.update('customers', {'total_debt': totalDebt}, 'id = ?', [id]);
  }

  Future<void> delete(String id) async {
    await _db.delete('customers', 'id = ?', [id]);
  }
}
