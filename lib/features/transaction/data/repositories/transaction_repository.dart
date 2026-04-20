import '../../data/models/transaction_model.dart';
import '../../../../core/database/database_helper.dart';
import '../../../expense/data/models/expense_model.dart';
import 'package:uuid/uuid.dart';

class TransactionRepository {
  final DatabaseHelper _db = DatabaseHelper();

  Future<List<TransactionModel>> getAll({DateTime? date}) async {
    String dateFilter = '';
    List<dynamic> args = [];
    if (date != null) {
      final d = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      dateFilter = "AND date(t.created_at) = '$d'";
    }
    final rows = await _db.rawQuery('''
      SELECT t.*, c.name AS customer_name
      FROM transactions t
      LEFT JOIN customers c ON t.customer_id = c.id
      $dateFilter
      ORDER BY t.created_at DESC
    ''', args.isEmpty ? null : args);

    final List<TransactionModel> result = [];
    for (final row in rows) {
      final items = await getItemsByTransactionId(row['id'] as String);
      result.add(TransactionModel.fromMap(row, items: items));
    }
    return result;
  }

  Future<List<TransactionItemModel>> getItemsByTransactionId(
      String txId) async {
    final rows = await _db.query('transaction_items',
        where: 'transaction_id = ?', whereArgs: [txId]);
    return rows.map(TransactionItemModel.fromMap).toList();
  }

  Future<void> insertTransaction(
      TransactionModel tx, Map<String, double> deductedStocks,
      {DebtModel? debt}) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      await txn.insert('transactions', tx.toMap());

      for (final item in tx.items) {
        await txn.insert('transaction_items', item.toMap());

        if (deductedStocks.containsKey(item.productId)) {
          final deducted = deductedStocks[item.productId]!;
          
          final pRows = await txn.query('products',
              where: 'id = ?', whereArgs: [item.productId]);
          if (pRows.isNotEmpty) {
            final currentStock = (pRows.first['stock'] as num).toDouble();
            final newStock = (currentStock - deducted).clamp(0.0, double.infinity).toDouble();
            
            await txn.update('products', {'stock': newStock},
                where: 'id = ?', whereArgs: [item.productId]);

            await txn.insert('stock_movements', {
              'id': const Uuid().v4(),
              'product_id': item.productId,
              'type': 'sale',
              'reference_id': tx.id,
              'quantity': -deducted,
              'previous_stock': currentStock,
              'new_stock': newStock,
              'note': 'Penjualan ke pelanggan',
              'created_at': tx.createdAt.toIso8601String(),
            });
          }
        }
      }

      if (debt != null) {
        await txn.insert('debts', debt.toMap());
      }
      
      if (tx.paymentMethod == 'prive') {
        final expense = ExpenseModel(
          id: const Uuid().v4(),
          amount: tx.total,
          category: 'Konsumsi Pribadi',
          note: 'Pemakaian barang sendiri via Kasir (Ref: ${tx.id})',
          createdAt: tx.createdAt,
        );
        await txn.insert('expenses', expense.toMap());
      }
    });
  }

  Future<List<DebtModel>> getDebtsByCustomer(String customerId) async {
    final rows = await _db.query('debts',
        where: "customer_id = ? AND status != 'paid'",
        whereArgs: [customerId],
        orderBy: 'created_at DESC');
    return rows.map(DebtModel.fromMap).toList();
  }

  Future<List<Map<String, dynamic>>> getAllDebts() async {
    final rows = await _db.rawQuery('''
      SELECT d.*, c.name as customer_name, t.total as transaction_total
      FROM debts d
      LEFT JOIN customers c ON d.customer_id = c.id
      LEFT JOIN transactions t ON d.transaction_id = t.id
      ORDER BY d.created_at DESC
    ''');
    return rows;
  }

  Future<void> insertDebt(DebtModel debt) async {
    await _db.insert('debts', debt.toMap());
  }

  Future<void> payDebt(String debtId, double amount) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      final rows =
          await txn.query('debts', where: 'id = ?', whereArgs: [debtId]);
      if (rows.isEmpty) return;
      final debt = DebtModel.fromMap(rows.first);
      final newPaid = debt.paidAmount + amount;
      final newStatus = newPaid >= debt.amount
          ? 'paid'
          : newPaid > 0
              ? 'partial'
              : 'unpaid';
      
      await txn.update('debts', {
        'paid_amount': newPaid,
        'status': newStatus,
        'paid_at': newStatus == 'paid' ? DateTime.now().toIso8601String() : null,
      }, where: 'id = ?', whereArgs: [debtId]);

      // Record detailed payment history
      await txn.insert('debt_payments', {
        'id': const Uuid().v4(),
        'debt_id': debtId,
        'amount': amount,
        'created_at': DateTime.now().toIso8601String(),
      });
    });
  }

  // Report queries
  Future<Map<String, dynamic>> getDailySummary(DateTime date) async {
    final d = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    
    final txRows = await _db.rawQuery('''
      SELECT 
        COUNT(CASE WHEN payment_method != 'prive' THEN 1 END) as total_transactions,
        COALESCE(SUM(CASE WHEN payment_method != 'prive' THEN paid_amount ELSE 0 END), 0) as sales_revenue
      FROM transactions
      WHERE date(created_at) = '$d'
    ''');

    final debtRows = await _db.rawQuery('''
      SELECT COALESCE(SUM(amount), 0) as debt_revenue
      FROM debt_payments
      WHERE date(created_at) = '$d'
    ''');

    final txData = txRows.first;
    final debtData = debtRows.first;
    
    final salesRevenue = (txData['sales_revenue'] as num).toDouble();
    final debtRevenue = (debtData['debt_revenue'] as num).toDouble();

    return {
      'total_transactions': txData['total_transactions'],
      'sales_revenue': salesRevenue,
      'debt_revenue': debtRevenue,
      'total_revenue': salesRevenue + debtRevenue,
    };
  }

  Future<List<Map<String, dynamic>>> getTopProducts(DateTime date,
      {int limit = 5}) async {
    final d = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return _db.rawQuery('''
      SELECT ti.product_name, SUM(ti.quantity) as total_qty, SUM(ti.subtotal) as total_revenue
      FROM transaction_items ti
      JOIN transactions t ON ti.transaction_id = t.id
      WHERE date(t.created_at) = '$d' AND t.payment_method != 'prive'
      GROUP BY ti.product_id, ti.product_name
      ORDER BY total_revenue DESC
      LIMIT $limit
    ''');
  }

  Future<List<Map<String, dynamic>>> getWeeklyRevenue() async {
    return _db.rawQuery('''
      SELECT day, COALESCE(SUM(amount), 0) as revenue FROM (
        SELECT date(created_at) as day, SUM(CASE WHEN payment_method != 'prive' THEN paid_amount ELSE 0 END) as amount
        FROM transactions
        WHERE created_at >= date('now', '-6 days')
        GROUP BY day
        
        UNION ALL
        
        SELECT date(created_at) as day, SUM(amount) as amount
        FROM debt_payments
        WHERE created_at >= date('now', '-6 days')
        GROUP BY day
      )
      GROUP BY day
      ORDER BY day ASC
    ''');
  }
}
