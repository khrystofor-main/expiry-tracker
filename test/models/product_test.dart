import 'package:flutter_test/flutter_test.dart';
import 'package:expiry_tracker/models/product.dart';

void main() {
  group('Product model', () {
    // ─── fromMap / toMap ──────────────────────────────────────────

    test('fromMap создаёт корректный Product', () {
      final map = {
        'id': 1,
        'name': 'Молоко',
        'barcode': '123456789',
        'date_added': DateTime(2026, 7, 1).millisecondsSinceEpoch,
        'expiry_date': DateTime(2026, 7, 10).millisecondsSinceEpoch,
        'notification_id': 100001,
        'is_deleted': 1,
        'deleted_at': DateTime(2026, 7, 5).millisecondsSinceEpoch,
      };

      final product = Product.fromMap(map);

      expect(product.id, 1);
      expect(product.name, 'Молоко');
      expect(product.barcode, '123456789');
      expect(product.expiryDate, DateTime(2026, 7, 10));
      expect(product.notificationId, 100001);
      expect(product.isDeleted, true);
      expect(product.deletedAt, DateTime(2026, 7, 5));
    });

    test('fromMap с is_deleted = 0', () {
      final map = {
        'id': 1,
        'name': 'Хлеб',
        'date_added': DateTime.now().millisecondsSinceEpoch,
        'expiry_date': DateTime.now().millisecondsSinceEpoch,
        'is_deleted': 0,
        'deleted_at': null,
      };

      final product = Product.fromMap(map);
      expect(product.isDeleted, false);
      expect(product.deletedAt, null);
    });

    test('toMap создаёт корректный Map', () {
      final product = Product(
        id: 1,
        name: 'Молоко',
        barcode: '123',
        dateAdded: DateTime(2026, 7, 1),
        expiryDate: DateTime(2026, 7, 10),
        notificationId: 100001,
        isDeleted: false,
      );

      final map = product.toMap();

      expect(map['id'], 1);
      expect(map['name'], 'Молоко');
      expect(map['is_deleted'], 0);
    });

    test('toMap без id не включает id', () {
      final product = Product(
        name: 'Хлеб',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now(),
      );

      final map = product.toMap();

      expect(map.containsKey('id'), false);
    });

    // ─── daysUntilExpiry ──────────────────────────────────────────

    test('daysUntilExpiry: положительное для будущей даты', () {
      final futureDate = DateTime.now().add(const Duration(days: 5));
      final product = Product(
        name: 'Test',
        dateAdded: DateTime.now(),
        expiryDate: futureDate,
      );

      expect(product.daysUntilExpiry, 5);
    });

    test('daysUntilExpiry: 0 для сегодняшней даты', () {
      final product = Product(
        name: 'Test',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now(),
      );

      expect(product.daysUntilExpiry, 0);
    });

    test('daysUntilExpiry: отрицательное для прошедшей даты', () {
      final pastDate = DateTime.now().subtract(const Duration(days: 2));
      final product = Product(
        name: 'Test',
        dateAdded: DateTime.now(),
        expiryDate: pastDate,
      );

      expect(product.daysUntilExpiry, -2);
    });

    // ─── expiryStatus ─────────────────────────────────────────────

    test('expiryStatus: fresh — больше 3 дней', () {
      final futureDate = DateTime.now().add(const Duration(days: 5));
      final product = Product(
        name: 'Test',
        dateAdded: DateTime.now(),
        expiryDate: futureDate,
      );

      expect(product.expiryStatus, ExpiryStatus.fresh);
    });

    test('expiryStatus: expiringSoon — 1-3 дня', () {
      final futureDate = DateTime.now().add(const Duration(days: 2));
      final product = Product(
        name: 'Test',
        dateAdded: DateTime.now(),
        expiryDate: futureDate,
      );

      expect(product.expiryStatus, ExpiryStatus.expiringSoon);
    });

    test('expiryStatus: expiringSoon — ровно 3 дня', () {
      final futureDate = DateTime.now().add(const Duration(days: 3));
      final product = Product(
        name: 'Test',
        dateAdded: DateTime.now(),
        expiryDate: futureDate,
      );

      expect(product.expiryStatus, ExpiryStatus.expiringSoon);
    });

    test('expiryStatus: expired — меньше 0 дней', () {
      final pastDate = DateTime.now().subtract(const Duration(days: 1));
      final product = Product(
        name: 'Test',
        dateAdded: DateTime.now(),
        expiryDate: pastDate,
      );

      expect(product.expiryStatus, ExpiryStatus.expired);
    });

    test('expiryStatus: expired — ровно сегодня', () {
      final product = Product(
        name: 'Test',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now(),
      );

      expect(product.expiryStatus, ExpiryStatus.expired);
    });

    // ─── copyWith ─────────────────────────────────────────────────

    test('copyWith создаёт копию с изменённым полем', () {
      final product = Product(
        id: 1,
        name: 'Молоко',
        barcode: '123',
        dateAdded: DateTime(2026, 7, 1),
        expiryDate: DateTime(2026, 7, 10),
      );

      final updated = product.copyWith(name: 'Кефир');

      expect(updated.id, 1);
      expect(updated.name, 'Кефир');
      expect(updated.barcode, '123');
      expect(updated.expiryDate, product.expiryDate);
    });

    test('copyWith с clearNotificationId', () {
      final product = Product(
        id: 1,
        name: 'Test',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now(),
        notificationId: 42,
      );

      final cleared = product.copyWith(clearNotificationId: true);

      expect(cleared.notificationId, null);
    });

    test('copyWith с isDeleted', () {
      final product = Product(
        id: 1,
        name: 'Test',
        dateAdded: DateTime.now(),
        expiryDate: DateTime.now(),
      );

      final deleted = product.copyWith(isDeleted: true);
      expect(deleted.isDeleted, true);
    });
  });
}