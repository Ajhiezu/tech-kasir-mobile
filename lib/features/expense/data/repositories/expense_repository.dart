import '../../data/models/expense_model.dart';
import '../../../../core/database/database_helper.dart';

class ExpenseRepository {
  final DatabaseHelper _db = DatabaseHelper();

  Future<List<ExpenseModel>> getAll({DateTime? date}) async {
    String dateFilter = '';
    if (date != null) {
      final d = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      dateFilter = "WHERE date(e.created_at) = '$d'";
    }
    final rows = await _db.rawQuery('''
      SELECT e.*, s.name AS supplier_name
      FROM expenses e
      LEFT JOIN suppliers s ON e.supplier_id = s.id
      $dateFilter
      ORDER BY e.created_at DESC
    ''');
    return rows.map(ExpenseModel.fromMap).toList();
  }

  Future<double> getTotalByDate(DateTime date) async {
    final d = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final rows = await _db.rawQuery('''
      SELECT COALESCE(SUM(amount), 0) as total FROM expenses WHERE date(created_at) = '$d'
    ''');
    return (rows.first['total'] as num).toDouble();
  }

  Future<void> insert(ExpenseModel expense) async {
    await _db.insert('expenses', expense.toMap());
  }

  Future<void> delete(String id) async {
    await _db.delete('expenses', 'id = ?', [id]);
  }
}
