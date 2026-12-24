import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DbHelper {
  static final DbHelper instance = DbHelper._init();
  static Database? _database;

  DbHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('tractor_diary.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        rate_per_hour REAL NOT NULL,
        icon TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE customers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE work_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_id INTEGER NOT NULL,
        customer_name TEXT NOT NULL,
        category_id INTEGER NOT NULL,
        category_name TEXT NOT NULL,
        date TEXT NOT NULL,
        total_seconds INTEGER NOT NULL,
        rate_used REAL NOT NULL,
        total_amount REAL NOT NULL,
        diesel_cost REAL NOT NULL DEFAULT 0,
        note TEXT DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        amount REAL NOT NULL,
        mode TEXT NOT NULL,
        note TEXT DEFAULT ''
      )
    ''');

    // Default Categories
    final defaultCategories = [
      {'name': 'Harvesting', 'rate_per_hour': 1200.0, 'icon': '🌾'},
      {'name': 'Rooter', 'rate_per_hour': 800.0, 'icon': '🚜'},
      {'name': '9 Nangal', 'rate_per_hour': 600.0, 'icon': '⚙️'},
      {'name': '5 Nangal', 'rate_per_hour': 500.0, 'icon': '🔧'},
      {'name': 'Kapa Nangal', 'rate_per_hour': 400.0, 'icon': '🛠️'},
    ];

    for (final cat in defaultCategories) {
      await db.insert('categories', cat);
    }
  }

  // ---------------- CATEGORY METHODS ----------------

  Future<List<Map<String, dynamic>>> getCategories() async {
    final db = await database;
    return await db.query('categories', orderBy: 'id ASC');
  }

  Future<int> addCategory(String name, double rate, String icon) async {
    final db = await database;
    return await db.insert('categories', {
      'name': name,
      'rate_per_hour': rate,
      'icon': icon,
    });
  }

  Future<int> updateCategory(int id, String name, double rate, String icon) async {
    final db = await database;
    return await db.update(
      'categories',
      {'name': name, 'rate_per_hour': rate, 'icon': icon},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteCategory(int id) async {
    final db = await database;
    return await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- CUSTOMER METHODS ----------------

  Future<List<Map<String, dynamic>>> getCustomers() async {
    final db = await database;
    return await db.query('customers', orderBy: 'name ASC');
  }

  Future<int> addCustomer(String name) async {
    final db = await database;
    return await db.insert('customers', {
      'name': name.trim(),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // ---------------- WORK ENTRY METHODS ----------------

  Future<int> addWorkEntry({
    required int customerId,
    required String customerName,
    required int categoryId,
    required String categoryName,
    required String date,
    required int totalSeconds,
    required double rateUsed,
    required double totalAmount,
    double dieselCost = 0,
    String note = '',
  }) async {
    final db = await database;
    return await db.insert('work_entries', {
      'customer_id': customerId,
      'customer_name': customerName,
      'category_id': categoryId,
      'category_name': categoryName,
      'date': date,
      'total_seconds': totalSeconds,
      'rate_used': rateUsed,
      'total_amount': totalAmount,
      'diesel_cost': dieselCost,
      'note': note,
    });
  }

  Future<List<Map<String, dynamic>>> getAllWorkEntries() async {
    final db = await database;
    return await db.query('work_entries', orderBy: 'id DESC');
  }

  Future<List<Map<String, dynamic>>> getWorkEntriesByCustomer(int customerId) async {
    final db = await database;
    return await db.query(
      'work_entries',
      where: 'customer_id = ?',
      whereArgs: [customerId],
      orderBy: 'id DESC',
    );
  }

  Future<int> deleteWorkEntry(int id) async {
    final db = await database;
    return await db.delete('work_entries', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- PAYMENT METHODS ----------------

  Future<int> addPayment({
    required int customerId,
    required String date,
    required double amount,
    required String mode,
    String note = '',
  }) async {
    final db = await database;
    return await db.insert('payments', {
      'customer_id': customerId,
      'date': date,
      'amount': amount,
      'mode': mode,
      'note': note,
    });
  }

  Future<List<Map<String, dynamic>>> getPaymentsByCustomer(int customerId) async {
    final db = await database;
    return await db.query(
      'payments',
      where: 'customer_id = ?',
      whereArgs: [customerId],
      orderBy: 'id DESC',
    );
  }

  Future<double> getTotalPaidByCustomer(int customerId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT SUM(amount) as total FROM payments WHERE customer_id = ?',
      [customerId],
    );
    final val = result.first['total'];
    return val == null ? 0.0 : (val as num).toDouble();
  }
}
