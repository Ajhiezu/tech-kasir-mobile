import '../../data/models/product_model.dart';
import '../../data/models/product_unit_model.dart';
import '../../../../core/database/database_helper.dart';

class ProductRepository {
  final DatabaseHelper _db = DatabaseHelper();

  Future<List<ProductModel>> getAll({String? categoryId}) async {
    final rows = await _db.rawQuery('''
      SELECT p.*, c.name AS category_name, l.name AS location_name
      FROM products p
      LEFT JOIN categories c ON p.category_id = c.id
      LEFT JOIN locations l ON p.location_id = l.id
      WHERE p.is_active = 1
      ${categoryId != null ? "AND p.category_id = '$categoryId'" : ''}
      ORDER BY p.name ASC
    ''');
    final List<ProductModel> products = [];
    for (final row in rows) {
      final unitRows = await _db.query('product_units', where: 'product_id = ?', whereArgs: [row['id']]);
      final units = unitRows.map(ProductUnitModel.fromMap).toList();
      products.add(ProductModel.fromMap(row, units: units));
    }
    return products;
  }

  Future<ProductModel?> getByBarcode(String barcode) async {
    final rows = await _db.rawQuery('''
      SELECT p.*, c.name AS category_name, l.name AS location_name
      FROM products p
      LEFT JOIN categories c ON p.category_id = c.id
      LEFT JOIN locations l ON p.location_id = l.id
      WHERE p.barcode = ? AND p.is_active = 1
    ''', [barcode]);
    if (rows.isEmpty) return null;
    final unitRows = await _db.query('product_units', where: 'product_id = ?', whereArgs: [rows.first['id']]);
    final units = unitRows.map(ProductUnitModel.fromMap).toList();
    return ProductModel.fromMap(rows.first, units: units);
  }

  Future<ProductModel?> getById(String id) async {
    final rows = await _db.rawQuery('''
      SELECT p.*, c.name AS category_name, l.name AS location_name
      FROM products p
      LEFT JOIN categories c ON p.category_id = c.id
      LEFT JOIN locations l ON p.location_id = l.id
      WHERE p.id = ?
    ''', [id]);
    if (rows.isEmpty) return null;
    final unitRows = await _db.query('product_units', where: 'product_id = ?', whereArgs: [id]);
    final units = unitRows.map(ProductUnitModel.fromMap).toList();
    return ProductModel.fromMap(rows.first, units: units);
  }

  Future<List<ProductModel>> getLowStock() async {
    final all = await getAll();
    return all.where((p) => p.isLowStock).toList();
  }

  Future<void> insert(ProductModel product) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      await txn.insert('products', product.toMap());
      for (final unit in product.units) {
        await txn.insert('product_units', unit.toMap());
      }
    });
  }

  Future<void> update(ProductModel product) async {
    final db = await _db.database;
    await db.transaction((txn) async {
      await txn.update('products', product.toMap(), where: 'id = ?', whereArgs: [product.id]);
      await txn.delete('product_units', where: 'product_id = ?', whereArgs: [product.id]);
      for (final unit in product.units) {
        await txn.insert('product_units', unit.toMap());
      }
    });
  }

  Future<void> updateStock(String id, double newStock) async {
    await _db.update('products', {'stock': newStock}, 'id = ?', [id]);
  }

  Future<void> delete(String id) async {
    // Soft delete
    await _db.update('products', {'is_active': 0}, 'id = ?', [id]);
  }
}
