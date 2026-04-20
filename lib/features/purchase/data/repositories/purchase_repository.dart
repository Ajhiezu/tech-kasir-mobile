import 'package:uuid/uuid.dart';
import '../../../../core/database/database_helper.dart';
import '../models/purchase_model.dart';

class PurchaseRepository {
  final DatabaseHelper _db = DatabaseHelper();

  Future<List<PurchaseModel>> getAllPurchases() async {
    final rawPurchases = await _db.rawQuery('''
      SELECT p.*, s.name as supplier_name 
      FROM purchases p
      LEFT JOIN suppliers s ON p.supplier_id = s.id
      ORDER BY p.created_at DESC
    ''');

    final List<PurchaseModel> purchases = [];

    for (final map in rawPurchases) {
      final itemsMap = await _db.query(
        'purchase_items',
        where: 'purchase_id = ?',
        whereArgs: [map['id']],
      );
      final items = itemsMap.map((e) => PurchaseItemModel.fromMap(e)).toList();
      purchases.add(PurchaseModel.fromMap(map, items: items));
    }

    return purchases;
  }

  Future<void> insertPurchase(PurchaseModel purchase) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      // 1. Insert purchase
      await txn.insert('purchases', purchase.toMap());

      // 2. Insert items and update stock
      for (final item in purchase.items) {
        await txn.insert('purchase_items', item.toMap());

        // Update stock
        final pRows = await txn.query('products', where: 'id = ?', whereArgs: [item.productId]);
        if (pRows.isNotEmpty) {
          final currentStock = (pRows.first['stock'] as num).toDouble();
          final newStock = currentStock + item.quantity;
          await txn.update('products', {'stock': newStock}, where: 'id = ?', whereArgs: [item.productId]);

          // Record stock movement
          await txn.insert('stock_movements', {
            'id': const Uuid().v4(),
            'product_id': item.productId,
            'type': 'purchase',
            'reference_id': purchase.id,
            'quantity': item.quantity,
            'previous_stock': currentStock,
            'new_stock': newStock,
            'note': 'Pembelian dari supplier',
            'created_at': purchase.createdAt.toIso8601String(),
          });
        }
      }

      // 3. Record as expense
      final expenseId = const Uuid().v4();
      await txn.insert('expenses', {
        'id': expenseId,
        'category': 'Belanja Stok',
        'supplier_id': purchase.supplierId,
        'purchase_id': purchase.id,
        'amount': purchase.total,
        'note': purchase.note ?? 'Pembelian Stok Barang',
        'created_at': purchase.createdAt.toIso8601String(),
      });
    });
  }
}
