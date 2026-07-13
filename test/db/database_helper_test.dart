import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:expiry_tracker/db/database_helper.dart';
import 'package:expiry_tracker/models/product.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('DatabaseHelper', () {
    late DatabaseHelper db;

    setUp(() async {
      db = DatabaseHelper();
      await db.database;
      await db.deleteAll();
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
      expect(id2, greaterThan(id1));
    });

    // ─── getActiveProducts ───────────────────────────────────────

    test('getActiveProducts возвращает пустой список для новой БД', () async {
      final products = await db.getActiveProducts();
      expect(products, isEmpty);
    });

    test('getActiveProducts сортирует по сроку годности (ASC)', () async {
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

      final products = await db.getActiveProducts();

      expect(products.length, 3);
      expect(products[0].name, 'Ближний');
      expect(products[1].name, 'Средний');
      expect(products[2].name, 'Дальний');
    });

    test('getActiveProducts исключает удалённые', () async {
      final id = await db.insertProduct(Product(
        name: 'Молоко',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now().add(const Duration(days: 5)),
      ));
      await db.insertProduct(Product(
        name: 'Хлеб',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now().add(const Duration(days: 3)),
      ));

      await db.softDeleteProduct(id);

      final products = await db.getActiveProducts();
      expect(products.length, 1);
      expect(products.first.name, 'Хлеб');
    });

    // ─── softDelete + restore ─────────────────────────────────────

    test('softDeleteProduct помечает продукт удалённым', () async {
      final id = await db.insertProduct(Product(
        name: 'Молоко',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now().add(const Duration(days: 5)),
      ));

      await db.softDeleteProduct(id);

      final deleted = await db.getDeletedProducts();
      expect(deleted.length, 1);
      expect(deleted.first.name, 'Молоко');
      expect(deleted.first.isDeleted, true);
      expect(deleted.first.deletedAt, isNotNull);

      final active = await db.getActiveProducts();
      expect(active, isEmpty);
    });

    test('restoreProduct восстанавливает продукт', () async {
      final id = await db.insertProduct(Product(
        name: 'Молоко',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now().add(const Duration(days: 5)),
      ));

      await db.softDeleteProduct(id);
      await db.restoreProduct(id);

      final active = await db.getActiveProducts();
      expect(active.length, 1);
      expect(active.first.name, 'Молоко');
      expect(active.first.isDeleted, false);

      final deleted = await db.getDeletedProducts();
      expect(deleted, isEmpty);
    });

    test('getDeletedProducts сортирует по дате удаления (DESC)', () async {
      final id1 = await db.insertProduct(Product(
        name: 'Первый',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now().add(const Duration(days: 5)),
      ));
      await Future.delayed(const Duration(milliseconds: 10));
      final id2 = await db.insertProduct(Product(
        name: 'Второй',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now().add(const Duration(days: 5)),
      ));

      await db.softDeleteProduct(id1);
      await db.softDeleteProduct(id2);

      final deleted = await db.getDeletedProducts();
      expect(deleted.length, 2);
      expect(deleted[0].name, 'Второй'); // удалён позже → первый в списке
    });

    test('clearTrash удаляет всё из корзины', () async {
      final id = await db.insertProduct(Product(
        name: 'Молоко',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now().add(const Duration(days: 5)),
      ));
      await db.softDeleteProduct(id);

      await db.clearTrash();

      final deleted = await db.getDeletedProducts();
      expect(deleted, isEmpty);
    });

    // ─── barcode ──────────────────────────────────────────────────

    test('getProductByBarcode исключает удалённые', () async {
      final id = await db.insertProduct(Product(
        name: 'Молоко',
        barcode: '4810001000011',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now().add(const Duration(days: 5)),
      ));

      await db.softDeleteProduct(id);

      final found = await db.getProductByBarcode('4810001000011');
      expect(found, isNull);
    });

    test('Продукт без штрих-кода сохраняется и читается корректно', () async {
      await db.insertProduct(Product(
        name: 'Яблоки',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now().add(const Duration(days: 7)),
      ));

      final products = await db.getActiveProducts();
      expect(products.first.name, 'Яблоки');
      expect(products.first.barcode, isNull);
    });
  });
}