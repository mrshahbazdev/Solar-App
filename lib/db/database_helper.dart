import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:solar_billing/models/item_model.dart';
import 'package:solar_billing/models/bill_model.dart';
import 'package:solar_billing/models/bill_item_model.dart';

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

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const realType = 'REAL NOT NULL';
    const integerType = 'INTEGER NOT NULL';

    await db.execute('''
CREATE TABLE items (
  id $idType,
  name $textType,
  unit $textType,
  default_price $realType
  )
''');

    await db.execute('''
CREATE TABLE bills (
  id $idType,
  customer_name $textType,
  customer_phone $textType,
  date $textType,
  total $realType,
  last_updated $textType
  )
''');

    await db.execute('''
CREATE TABLE bill_items (
  id $idType,
  bill_id $integerType,
  item_id $integerType,
  qty $realType,
  unit_price $realType,
  line_total $realType,
  FOREIGN KEY (bill_id) REFERENCES bills (id) ON DELETE CASCADE,
  FOREIGN KEY (item_id) REFERENCES items (id)
  )
''');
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
      columns: ['id', 'name', 'unit', 'default_price'],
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

  // Bills CRUD
  Future<int> createBill(BillModel bill) async {
    final db = await instance.database;
    int billId = 0;

    await db.transaction((txn) async {
      billId = await txn.insert('bills', bill.toMap());

      for (var item in bill.items) {
        final billItemMap = item.toMap();
        billItemMap['bill_id'] = billId;
        // remove id if it is null so it autoincrements, though toMap handles it if null.
        if (billItemMap['id'] == null) {
          billItemMap.remove('id');
        }
        await txn.insert('bill_items', billItemMap);
      }
    });

    return billId;
  }

  Future<BillModel> readBill(int id) async {
    final db = await instance.database;

    final maps = await db.query(
      'bills',
      columns: null,
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      final billMap = maps.first;
      final billItems = await _readBillItems(id, db);
      return BillModel.fromMap(billMap, items: billItems);
    } else {
      throw Exception('Bill ID $id not found');
    }
  }

  Future<List<BillItemModel>> _readBillItems(int billId, Database db) async {
    // We join with items table to get item name and unit
    final result = await db.rawQuery('''
      SELECT bi.*, i.name as item_name, i.unit as item_unit
      FROM bill_items bi
      LEFT JOIN items i ON bi.item_id = i.id
      WHERE bi.bill_id = ?
    ''', [billId]);

    return result.map((json) => BillItemModel.fromMap(json)).toList();
  }

  Future<List<BillModel>> readAllBills() async {
    final db = await instance.database;
    final result = await db.query('bills', orderBy: 'date DESC');

    // For list view we might not need items, but it's cleaner to have them or use a lightweight model.
    // For now I won't load items for the list to save performance,
    // unless required. But BillModel has items field.
    // I'll return bills with empty items list for the summary list,
    // or I can fetch them. Let's fetch them for correctness,
    // or assume items is empty.
    // Let's stick to empty items for "readAllBills" unless we need them.
    // Ideally we would have a BillSummaryModel.
    // I'll return BillModel with empty items for now.

    return result.map((json) => BillModel.fromMap(json)).toList();
  }

  Future<int> updateBill(BillModel bill) async {
    final db = await instance.database;

    await db.transaction((txn) async {
      await txn.update(
        'bills',
        bill.toMap(),
        where: 'id = ?',
        whereArgs: [bill.id],
      );

      // Delete old items and re-insert
      await txn.delete(
        'bill_items',
        where: 'bill_id = ?',
        whereArgs: [bill.id],
      );

      for (var item in bill.items) {
        final billItemMap = item.toMap();
        billItemMap['bill_id'] = bill.id;
        billItemMap.remove('id'); // Ensure new IDs are generated
        await txn.insert('bill_items', billItemMap);
      }
    });

    return bill.id!;
  }

  Future<int> deleteBill(int id) async {
    final db = await instance.database;
    return await db.delete(
      'bills',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
