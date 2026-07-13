import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:expiry_tracker/db/database_helper.dart';
import 'package:expiry_tracker/models/product.dart';

void main() {
  // Используем sqflite_common_ffi для тестов без эмулятора
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('DatabaseHelper', () {
    late DatabaseHelper db;

    setUp(() async {
      db = DatabaseHelper();
      // Принудительно инициализируем БД перед каждым тестом
      await db.database;
    });

    tearDown(() async {
      await db.deleteAll();
    });

    // ─── insertProduct ────────────────────────────────────────────

    test('insertProduct возвращает возрастающий id', () async {
      final p1 = Product(
        name: 'Молоко',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now().add(const Duration(days: 5)),
      );

      final id1 = await db.insertProduct(p1);
      expect(id1, greaterThan(0));

      final p2 = Product(
        name: 'Хлеб',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now().add(const Duration(days: 3)),
      );

      final id2 = await db.insertProduct(p2);
      expect(id2, greaterThan(id1)); // ID возрастают
    });

    // ─── getAllProducts ───────────────────────────────────────────

    test('getAllProducts возвращает пустой список для новой БД', () async {
      final products = await db.getAllProducts();
      expect(products, isEmpty);
    });

    test('getAllProducts сортирует по сроку годности (ASC)', () async {
      await db.insertProduct(Product(
        name: 'Дальний',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now().add(const Duration(days: 10)),
      ));
      await db.insertProduct(Product(
        name: 'Ближний',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now().add(const Duration(days: 2)),
      ));
      await db.insertProduct(Product(
        name: 'Средний',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now().add(const Duration(days: 5)),
      ));

      final products = await db.getAllProducts();

      expect(products.length, 3);
      expect(products[0].name, 'Ближний'); // 2 дня
      expect(products[1].name, 'Средний'); // 5 дней
      expect(products[2].name, 'Дальний'); // 10 дней
    });

    // ─── getProductByBarcode ──────────────────────────────────────

    test('getProductByBarcode находит продукт по штрих-коду', () async {
      await db.insertProduct(Product(
        name: 'Молоко',
        barcode: '4810001000011',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now().add(const Duration(days: 5)),
      ));

      final found = await db.getProductByBarcode('4810001000011');

      expect(found, isNotNull);
      expect(found!.name, 'Молоко');
    });

    test('getProductByBarcode возвращает null для неизвестного кода', () async {
      final found = await db.getProductByBarcode('0000000000000');
      expect(found, isNull);
    });

    // ─── updateProduct ────────────────────────────────────────────

    test('updateProduct обновляет поля продукта', () async {
      final id = await db.insertProduct(Product(
        name: 'Молоко',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now().add(const Duration(days: 5)),
      ));

      final updated = Product(
        id: id,
        name: 'Молоко 3.5%',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now().add(const Duration(days: 7)),
        notificationId: 42,
      );

      await db.updateProduct(updated);

      final products = await db.getAllProducts();
      expect(products.first.name, 'Молоко 3.5%');
      expect(products.first.notificationId, 42);
    });

    // ─── deleteProduct ────────────────────────────────────────────

    test('deleteProduct удаляет продукт', () async {
      final id = await db.insertProduct(Product(
        name: 'Молоко',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now().add(const Duration(days: 5)),
      ));

      await db.deleteProduct(id);

      final products = await db.getAllProducts();
      expect(products, isEmpty);
    });

    // ─── barcode опциональный ─────────────────────────────────────

    test('Продукт без штрих-кода сохраняется и читается корректно', () async {
      await db.insertProduct(Product(
        name: 'Яблоки',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now().add(const Duration(days: 7)),
      ));

      final products = await db.getAllProducts();
      expect(products.first.name, 'Яблоки');
      expect(products.first.barcode, isNull);
    });
  });
}