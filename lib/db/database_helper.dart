import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:solar_billing/models/bill_model.dart';
import 'package:solar_billing/models/bill_item_model.dart';
import 'dart:convert';
import 'package:solar_billing/models/category_model.dart';
import 'package:solar_billing/models/item_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('solar_billing.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 3, onCreate: _createDB, onUpgrade: _onUpgrade);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE bills (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_name TEXT NOT NULL,
        customer_phone TEXT NOT NULL,
        date TEXT NOT NULL,
        total REAL NOT NULL,
        discount REAL,
        last_updated TEXT,
        is_estimate INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE bill_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bill_id INTEGER NOT NULL,
        item_id INTEGER NOT NULL,
        item_name TEXT NOT NULL,
        item_unit TEXT NOT NULL,
        qty INTEGER NOT NULL,
        unit_price REAL NOT NULL,
        line_total REAL NOT NULL,
        FOREIGN KEY (bill_id) REFERENCES bills (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        unit TEXT NOT NULL,
        default_price REAL NOT NULL,
        category_id INTEGER,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
      )
    ''');

    await _seedCategories(db);
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE categories (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL
        )
      ''');

      await db.execute('''
        CREATE TABLE items (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          unit TEXT NOT NULL,
          default_price REAL NOT NULL,
          category_id INTEGER,
          FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
        )
      ''');
      
      await db.execute('ALTER TABLE items ADD COLUMN category_id INTEGER');
      await db.execute('ALTER TABLE bills ADD COLUMN discount REAL');
      
      await _seedCategories(db);
    }
    
    if (oldVersion < 3) {
      // Logic for V3
      try {
        await db.execute('ALTER TABLE bills ADD COLUMN is_estimate INTEGER DEFAULT 0');
      } catch (e) {
        // Ignore if column exists
      }
    }
  }

  Future _seedCategories(Database db) async {
    final categories = [
      'AC Repair',
      'Refrigerator Repair',
      'Washing Machine',
      'Microwave Oven',
      'Video/Audio System',
      'General Electronics',
      'Spare Parts',
      'Service Charges',
    ];

    for (var name in categories) {
      // Check if exists first to avoid duplicates if re-seeding
      final res = await db.query('categories', where: 'name = ?', whereArgs: [name]);
      if (res.isEmpty) {
         await db.insert('categories', {'name': name});
      }
    }
  }

  // Categories CRUD
  Future<int> createCategory(CategoryModel category) async {
    final db = await instance.database;
    return await db.insert('categories', category.toMap());
  }

  Future<List<CategoryModel>> readAllCategories() async {
    final db = await instance.database;
    final result = await db.query('categories', orderBy: 'name ASC');
    return result.map((json) => CategoryModel.fromMap(json)).toList();
  }

  Future<int> deleteCategory(int id) async {
    final db = await instance.database;
    return await db.delete(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Items CRUD
  Future<int> createItem(ItemModel item) async {
    final db = await instance.database;
    return await db.insert('items', item.toMap());
  }

  Future<ItemModel> getItem(int id) async {
    final db = await instance.database;
    final maps = await db.query(
      'items',
      columns: ['id', 'name', 'unit', 'default_price', 'category_id'],
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return ItemModel.fromMap(maps.first);
    } else {
      throw Exception('ID $id not found');
    }
  }

  Future<List<ItemModel>> readAllItems() async {
    final db = await instance.database;
    final result = await db.query('items', orderBy: 'name ASC');
    return result.map((json) => ItemModel.fromMap(json)).toList();
  }

  Future<int> updateItem(ItemModel item) async {
    final db = await instance.database;
    return db.update(
      'items',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<int> deleteItem(int id) async {
    final db = await instance.database;
    return await db.delete(
      'items',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Revenue Analytics
  Future<Map<String, dynamic>> getRevenueByDateRange(DateTime startDate, DateTime endDate) async {
    final db = await instance.database;
    
    // Format dates for SQL query
    final startDateStr = startDate.toIso8601String().split('T')[0];
    final endDateStr = endDate.add(const Duration(days: 1)).toIso8601String().split('T')[0];
    
    // Get confirmed bills only (not estimates) within date range
    final result = await db.rawQuery('''
      SELECT 
        COUNT(*) as billCount,
        COALESCE(SUM(total), 0) as totalRevenue
      FROM bills
      WHERE is_estimate = 0
        AND date >= ?
        AND date < ?
    ''', [startDateStr, endDateStr]);
    
    if (result.isEmpty) {
      return {'billCount': 0, 'totalRevenue': 0.0};
    }
    
    return {
      'billCount': result.first['billCount'] as int,
      'totalRevenue': (result.first['totalRevenue'] as num).toDouble(),
    };
  }

  // Bills CRUD
  Future<int> createBill(BillModel bill) async {
    final db = await instance.database;
    int billId = 0;
    
    await db.transaction((txn) async {
       billId = await txn.insert('bills', bill.toMap());
       for (var item in bill.items) {
         // Create a copy of the item with the new bill's ID
         final newItem = item.copyWith(billId: billId);
         await txn.insert('bill_items', newItem.toMap());
       }
    });
    return billId;
  }

  Future<BillModel> readBill(int id) async {
    final db = await instance.database;

    final maps = await db.query(
      'bills',
      columns: ['id', 'customer_name', 'customer_phone', 'date', 'total', 'discount', 'is_estimate', 'last_updated'],
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      final billMap = maps.first;
      final billItemsMaps = await db.query(
        'bill_items',
        where: 'bill_id = ?',
        whereArgs: [id],
      );
      final items = billItemsMaps.map((json) => BillItemModel.fromMap(json)).toList();
      return BillModel.fromMap(billMap, items: items);
    } else {
      throw Exception('ID $id not found');
    }
  }

  Future<List<BillModel>> readAllBills({int limit = 50, int offset = 0, bool isEstimate = false}) async {
    final db = await instance.database;
    final result = await db.query(
      'bills',
      where: 'is_estimate = ?',
      whereArgs: [isEstimate ? 1 : 0],
      orderBy: 'date DESC',
      limit: limit,
      offset: offset,
    );
    
    // Note: This is N+1 query problem potential if limit is high, but for local DB it's usually acceptable.
    // Optimizing by fetching all items for these bills might be better if performance issues arise.
    List<BillModel> bills = [];
    for (var row in result) {
       final billId = row['id'] as int;
       final billItemsMaps = await db.query(
        'bill_items',
        where: 'bill_id = ?',
        whereArgs: [billId],
      );
      final items = billItemsMaps.map((json) => BillItemModel.fromMap(json)).toList();
      bills.add(BillModel.fromMap(row, items: items));
    }

    return bills;
  }

  Future<int> updateBill(BillModel bill) async {
    final db = await instance.database;

    return await db.transaction((txn) async {
      int count = await txn.update(
        'bills',
        bill.toMap(),
        where: 'id = ?',
        whereArgs: [bill.id],
      );

      // Simple strategy: Delete all items and re-insert
      await txn.delete('bill_items', where: 'bill_id = ?', whereArgs: [bill.id]);

       for (var item in bill.items) {
          final newItem = item.copyWith(billId: bill.id);
          await txn.insert('bill_items', newItem.toMap());
       }
       return count;
    });
  }

  Future<int> deleteBill(int id) async {
    final db = await instance.database;
    return await db.delete(
      'bills',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}
