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
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE products (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            barcode TEXT,
            date_added INTEGER NOT NULL,
            expiry_date INTEGER NOT NULL,
            notification_id INTEGER
          )
        ''');

        // Индекс для быстрой сортировки по сроку годности
        await db.execute('''
          CREATE INDEX idx_products_expiry ON products (expiry_date)
        ''');
      },
    );
  }

  // ─── CRUD ────────────────────────────────────────────────────────

  /// Добавить продукт. Возвращает его id.
  Future<int> insertProduct(Product product) async {
    final db = await database;
    return await db.insert('products', product.toMap());
  }

  /// Получить все продукты, отсортированные по сроку годности
  /// (от ближайшего к дальнему).
  Future<List<Product>> getAllProducts() async {
    final db = await database;
    final maps = await db.query(
      'products',
      orderBy: 'expiry_date ASC',
    );
    return maps.map((map) => Product.fromMap(map)).toList();
  }

  /// Найти продукт по штрих-коду.
  Future<Product?> getProductByBarcode(String barcode) async {
    final db = await database;
    final maps = await db.query(
      'products',
      where: 'barcode = ?',
      whereArgs: [barcode],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Product.fromMap(maps.first);
  }

  /// Обновить продукт (например, после планирования уведомления).
  Future<int> updateProduct(Product product) async {
    final db = await database;
    return await db.update(
      'products',
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  /// Удалить продукт по id.
  Future<int> deleteProduct(int id) async {
    final db = await database;
    return await db.delete(
      'products',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Удалить все продукты (для тестов).
  Future<void> deleteAll() async {
    final db = await database;
    await db.delete('products');
  }

  /// Закрыть БД (вызывать при завершении приложения).
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}