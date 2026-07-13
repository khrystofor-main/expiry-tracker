import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/product.dart';

/// Вспомогательный класс для работы с SQLite.
/// Обеспечивает CRUD-операции над продуктами и инициализацию БД.
class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  /// Ленивая инициализация — БД создаётся при первом обращении.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Инициализация БД: создание файла и таблицы products.
  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'expiry_tracker.db');

    return await openDatabase(
      path,
      version: 2, // bump: добавлены is_deleted, deleted_at
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE products (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            barcode TEXT,
            date_added INTEGER NOT NULL,
            expiry_date INTEGER NOT NULL,
            notification_id INTEGER,
            is_deleted INTEGER NOT NULL DEFAULT 0,
            deleted_at INTEGER
          )
        ''');

        await db.execute('''
          CREATE INDEX idx_products_expiry ON products (expiry_date)
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
              'ALTER TABLE products ADD COLUMN is_deleted INTEGER NOT NULL DEFAULT 0');
          await db.execute(
              'ALTER TABLE products ADD COLUMN deleted_at INTEGER');
        }
      },
    );
  }

  // ─── CRUD ────────────────────────────────────────────────────────

  /// Добавить продукт. Возвращает его id.
  Future<int> insertProduct(Product product) async {
    final db = await database;
    return await db.insert('products', product.toMap());
  }

  /// Получить активные продукты (не в корзине), отсортированные по сроку.
  Future<List<Product>> getActiveProducts() async {
    final db = await database;
    final maps = await db.query(
      'products',
      where: 'is_deleted = 0',
      orderBy: 'expiry_date ASC',
    );
    return maps.map((map) => Product.fromMap(map)).toList();
  }

  /// Получить удалённые продукты (корзина), отсортированные по дате удаления.
  Future<List<Product>> getDeletedProducts() async {
    final db = await database;
    final maps = await db.query(
      'products',
      where: 'is_deleted = 1',
      orderBy: 'deleted_at DESC',
    );
    return maps.map((map) => Product.fromMap(map)).toList();
  }

  /// Найти продукт по штрих-коду (только активные).
  Future<Product?> getProductByBarcode(String barcode) async {
    final db = await database;
    final maps = await db.query(
      'products',
      where: 'barcode = ? AND is_deleted = 0',
      whereArgs: [barcode],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Product.fromMap(maps.first);
  }

  /// Обновить продукт.
  Future<int> updateProduct(Product product) async {
    final db = await database;
    return await db.update(
      'products',
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  /// Мягкое удаление — помечает is_deleted = 1.
  Future<int> softDeleteProduct(int id) async {
    final db = await database;
    return await db.update(
      'products',
      {
        'is_deleted': 1,
        'deleted_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Восстановить из корзины — is_deleted = 0.
  Future<int> restoreProduct(int id) async {
    final db = await database;
    return await db.update(
      'products',
      {
        'is_deleted': 0,
        'deleted_at': null,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Полное удаление продукта из БД.
  Future<int> deleteProduct(int id) async {
    final db = await database;
    return await db.delete(
      'products',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Очистить корзину — удалить все записи с is_deleted = 1.
  Future<int> clearTrash() async {
    final db = await database;
    return await db.delete(
      'products',
      where: 'is_deleted = 1',
    );
  }

  /// Удалить все продукты (для тестов).
  Future<void> deleteAll() async {
    final db = await database;
    await db.delete('products');
  }

  /// Закрыть БД.
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}