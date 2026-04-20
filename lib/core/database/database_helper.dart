import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'tech_kasir.db');
    return await openDatabase(
      path,
      version: 5,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: (db) async => await db.execute('PRAGMA foreign_keys = ON'),
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createPurchaseTables(db);
    }
    if (oldVersion < 3) {
      await _createStockMovementTables(db);
    }
    if (oldVersion < 4) {
      await _createProductUnitsTables(db);
    }
    if (oldVersion < 5) {
      await _createDebtPaymentsTable(db);
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    // Users
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        email TEXT UNIQUE NOT NULL,
        password_hash TEXT NOT NULL,
        name TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    // Categories
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        color_value INTEGER NOT NULL DEFAULT 0xFF6366F1,
        created_at TEXT NOT NULL
      )
    ''');

    // Locations
    await db.execute('''
      CREATE TABLE locations (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // Products
    await db.execute('''
      CREATE TABLE products (
        id TEXT PRIMARY KEY,
        category_id TEXT,
        location_id TEXT,
        name TEXT NOT NULL,
        barcode TEXT,
        price REAL NOT NULL,
        stock REAL NOT NULL DEFAULT 0,
        type TEXT NOT NULL DEFAULT 'pcs',
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL,
        FOREIGN KEY (location_id) REFERENCES locations(id) ON DELETE SET NULL
      )
    ''');

    // Product Units (Custom Pricing)
    await _createProductUnitsTables(db);

    // Customers
    await db.execute('''
      CREATE TABLE customers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT,
        total_debt REAL NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    // Suppliers
    await db.execute('''
      CREATE TABLE suppliers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        contact TEXT,
        address TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // Transactions
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        customer_id TEXT,
        total REAL NOT NULL DEFAULT 0,
        payment_method TEXT NOT NULL DEFAULT 'cash',
        paid_amount REAL NOT NULL DEFAULT 0,
        change_amount REAL NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'completed',
        note TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE SET NULL
      )
    ''');

    // Transaction Items
    await db.execute('''
      CREATE TABLE transaction_items (
        id TEXT PRIMARY KEY,
        transaction_id TEXT NOT NULL,
        product_id TEXT NOT NULL,
        product_name TEXT NOT NULL,
        quantity REAL NOT NULL DEFAULT 1,
        unit_type TEXT NOT NULL DEFAULT 'pcs',
        price REAL NOT NULL DEFAULT 0,
        subtotal REAL NOT NULL DEFAULT 0,
        FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE CASCADE
      )
    ''');

    // Debts
    await db.execute('''
      CREATE TABLE debts (
        id TEXT PRIMARY KEY,
        customer_id TEXT NOT NULL,
        transaction_id TEXT NOT NULL,
        amount REAL NOT NULL,
        paid_amount REAL NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'unpaid',
        created_at TEXT NOT NULL,
        paid_at TEXT,
        FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE CASCADE,
        FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE CASCADE
      )
    ''');

    // Debt Payments History
    await _createDebtPaymentsTable(db);

    // Expenses
    await db.execute('''
      CREATE TABLE expenses (
        id TEXT PRIMARY KEY,
        category TEXT NOT NULL DEFAULT 'Umum',
        supplier_id TEXT,
        purchase_id TEXT,
        amount REAL NOT NULL DEFAULT 0,
        note TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (supplier_id) REFERENCES suppliers(id) ON DELETE SET NULL
      )
    ''');

    // Purchases
    await _createPurchaseTables(db);

    // Stock Movements
    await _createStockMovementTables(db);

    // Seed default user
    await _seedDefaultData(db);
  }

  Future<void> _createPurchaseTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS purchases (
        id TEXT PRIMARY KEY,
        supplier_id TEXT,
        total REAL NOT NULL DEFAULT 0,
        note TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (supplier_id) REFERENCES suppliers(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS purchase_items (
        id TEXT PRIMARY KEY,
        purchase_id TEXT NOT NULL,
        product_id TEXT NOT NULL,
        product_name TEXT NOT NULL,
        quantity REAL NOT NULL DEFAULT 0,
        buy_price REAL NOT NULL DEFAULT 0,
        subtotal REAL NOT NULL DEFAULT 0,
        FOREIGN KEY (purchase_id) REFERENCES purchases(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _createProductUnitsTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS product_units (
        id TEXT PRIMARY KEY,
        product_id TEXT NOT NULL,
        unit_name TEXT NOT NULL,
        unit_qty REAL NOT NULL,
        price REAL NOT NULL,
        FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _createStockMovementTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS stock_movements (
        id TEXT PRIMARY KEY,
        product_id TEXT NOT NULL,
        type TEXT NOT NULL, -- 'purchase', 'sale', 'adjustment', 'return'
        reference_id TEXT, -- transaction_id or purchase_id
        quantity REAL NOT NULL, -- movement amount (positive or negative)
        previous_stock REAL NOT NULL,
        new_stock REAL NOT NULL,
        note TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _seedDefaultData(Database db) async {
    final now = DateTime.now().toIso8601String();
    final hash = sha256.convert(utf8.encode('admin123')).toString();

    await db.insert('users', {
      'id': 'user-001',
      'email': 'admin@gmail.com',
      'password_hash': hash,
      'name': 'Admin Kasir',
      'created_at': now,
    });

    // Default categories
    final categories = [
      {'id': 'cat-001', 'name': 'Makanan', 'color_value': 0xFFF59E0B},
      {'id': 'cat-002', 'name': 'Minuman', 'color_value': 0xFF06B6D4},
      {'id': 'cat-003', 'name': 'Sembako', 'color_value': 0xFF10B981},
      {'id': 'cat-004', 'name': 'Snack', 'color_value': 0xFFEC4899},
      {'id': 'cat-005', 'name': 'Lainnya', 'color_value': 0xFF8B5CF6},
    ];
    for (final cat in categories) {
      await db.insert('categories', {...cat, 'created_at': now});
    }

    // Default locations
    final locations = [
      {
        'id': 'loc-001',
        'name': 'Rak A',
        'description': 'Rak produk makanan'
      },
      {
        'id': 'loc-002',
        'name': 'Rak B',
        'description': 'Rak produk minuman'
      },
      {'id': 'loc-003', 'name': 'Gudang', 'description': 'Penyimpanan bulk'},
    ];
    for (final loc in locations) {
      await db.insert('locations', {...loc, 'created_at': now});
    }

    // Sample products
    // final products = [
    //   {
    //     'id': 'prod-001',
    //     'name': 'Indomie Goreng',
    //     'category_id': 'cat-001',
    //     'location_id': 'loc-001',
    //     'type': 'unit',
    //     'price': 3500.0,
    //     'stock': 100.0,
    //     'barcode': '8999999011023',
    //   },
    //   {
    //     'id': 'prod-002',
    //     'name': 'Indomie Rebus',
    //     'category_id': 'cat-001',
    //     'location_id': 'loc-001',
    //     'type': 'unit',
    //     'price': 3000.0,
    //     'stock': 80.0,
    //     'barcode': null,
    //   },
    //   {
    //     'id': 'prod-003',
    //     'name': 'Beras Premium',
    //     'category_id': 'cat-003',
    //     'location_id': 'loc-003',
    //     'type': 'weight',
    //     'price': 13000.0,
    //     'stock': 50.0,
    //     'barcode': null,
    //   },
    //   {
    //     'id': 'prod-004',
    //     'name': 'Gula Pasir',
    //     'category_id': 'cat-003',
    //     'location_id': 'loc-003',
    //     'type': 'weight',
    //     'price': 16000.0,
    //     'stock': 30.0,
    //     'barcode': null,
    //   },
    //   {
    //     'id': 'prod-005',
    //     'name': 'Aqua 600ml',
    //     'category_id': 'cat-002',
    //     'location_id': 'loc-002',
    //     'type': 'unit',
    //     'price': 4000.0,
    //     'stock': 48.0,
    //     'barcode': null,
    //   },
    //   {
    //     'id': 'prod-006',
    //     'name': 'Minyak Goreng',
    //     'category_id': 'cat-003',
    //     'location_id': 'loc-003',
    //     'type': 'weight',
    //     'price': 18000.0,
    //     'stock': 20.0,
    //     'barcode': null,
    //   },
    //   {
    //     'id': 'prod-007',
    //     'name': 'Chitato Sapi',
    //     'category_id': 'cat-004',
    //     'location_id': 'loc-001',
    //     'type': 'unit',
    //     'price': 8000.0,
    //     'stock': 5.0,
    //     'barcode': null,
    //   },
    // ];
    // for (final prod in products) {
    //   await db.insert('products', {...prod, 'is_active': 1, 'created_at': now});
    // }
  }

  Future<void> _createDebtPaymentsTable(Database db) async {
    await db.execute('''
      CREATE TABLE debt_payments (
        id TEXT PRIMARY KEY,
        debt_id TEXT NOT NULL,
        amount REAL NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (debt_id) REFERENCES debts(id) ON DELETE CASCADE
      )
    ''');
  }

  // Generic helpers
  Future<int> insert(String table, Map<String, dynamic> data) async {
    final db = await database;
    return db.insert(table, data, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<int> update(
      String table, Map<String, dynamic> data, String where, List args) async {
    final db = await database;
    return db.update(table, data, where: where, whereArgs: args);
  }

  Future<int> delete(String table, String where, List args) async {
    final db = await database;
    return db.delete(table, where: where, whereArgs: args);
  }

  Future<List<Map<String, dynamic>>> query(
    String table, {
    String? where,
    List? whereArgs,
    String? orderBy,
    int? limit,
  }) async {
    final db = await database;
    return db.query(table,
        where: where, whereArgs: whereArgs, orderBy: orderBy, limit: limit);
  }

  Future<List<Map<String, dynamic>>> rawQuery(String sql,
      [List<dynamic>? args]) async {
    final db = await database;
    return db.rawQuery(sql, args);
  }

  Future<int> rawUpdate(String sql, [List<dynamic>? args]) async {
    final db = await database;
    return db.rawUpdate(sql, args);
  }
}
