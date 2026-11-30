import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../models/app_settings.dart';
import '../models/expense.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, 'home_expenses.db');
    return openDatabase(
      dbPath,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE expenses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            item_name TEXT NOT NULL,
            price REAL NOT NULL,
            category TEXT NOT NULL,
            product_image_path TEXT,
            receipt_image_path TEXT,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE app_settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS app_settings (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
        }
      },
    );
  }

  Future<int> insertExpense(Expense expense) async {
    final db = await database;
    return db.insert('expenses', expense.toMap());
  }

  Future<int> updateExpense(Expense expense) async {
    final db = await database;
    return db.update(
      'expenses',
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  Future<List<Expense>> getAllExpenses() async {
    final db = await database;
    final rows = await db.query('expenses', orderBy: 'id DESC');
    return rows.map((r) => Expense.fromMap(r)).toList();
  }

  Future<void> deleteExpense(Expense expense) async {
    final db = await database;
    if (expense.id != null) {
      await db.delete('expenses', where: 'id = ?', whereArgs: [expense.id]);
    }
    await _deleteFileIfExists(expense.productImagePath);
    await _deleteFileIfExists(expense.receiptImagePath);
  }

  Future<void> clearAllExpenses() async {
    final all = await getAllExpenses();
    for (final e in all) {
      await _deleteFileIfExists(e.productImagePath);
      await _deleteFileIfExists(e.receiptImagePath);
    }
    final db = await database;
    await db.delete('expenses');
  }

  Future<void> importExpenses(List<Expense> items) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final item in items) {
        final map = item.toMap();
        map.remove('id');
        await txn.insert('expenses', map);
      }
    });
  }

  Future<AppSettings> loadSettings() async {
    final db = await database;
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: ['main_settings'],
    );
    if (rows.isEmpty) return const AppSettings();
    return AppSettings.fromJsonString(rows.first['value'] as String);
  }

  Future<void> saveSettings(AppSettings settings) async {
    final db = await database;
    await db.insert(
      'app_settings',
      {'key': 'main_settings', 'value': settings.toJsonString()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _deleteFileIfExists(String? filePath) async {
    if (filePath == null || filePath.isEmpty) return;
    final f = File(filePath);
    if (await f.exists()) {
      await f.delete();
    }
  }

  Future<String> saveImagePermanently(String sourcePath, String prefix) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(p.join(docsDir.path, 'expense_images'));
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }
    final ext = p.extension(sourcePath).isEmpty ? '.jpg' : p.extension(sourcePath);
    final fileName = '${prefix}_${DateTime.now().millisecondsSinceEpoch}$ext';
    final destPath = p.join(imagesDir.path, fileName);
    final savedFile = await File(sourcePath).copy(destPath);
    return savedFile.path;
  }
}
