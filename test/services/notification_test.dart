import 'package:flutter_test/flutter_test.dart';
import 'package:expiry_tracker/models/product.dart';
import 'package:expiry_tracker/services/notification_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite/sqflite.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NotificationService — логика уведомлений', () {
    setUpAll(() async {
      // Инициализация FFI для sqflite в тестах
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      // Инициализация таймзон (нужно для tz.local)
      tz_data.initializeTimeZones();
    });

    test('scheduleNotification: будущее время → возвращает ID > 0', () async {
      final service = NotificationService();

      // Создаём продукт со сроком через 10 минут
      final product = Product(
        id: 1,
        name: 'Тестовый продукт',
        expiryDate: DateTime.now().add(const Duration(minutes: 10)),
        dateAdded: DateTime.now(),
      );

      // Вызываем scheduleNotification
      final notificationId = await service.scheduleNotification(product);

      // Уведомление должно быть запланировано (ID = 100000 + 1 = 100001)
      expect(notificationId, equals(100001),
          reason: 'Уведомление должно быть запланировано для будущего времени');
    });

    test('scheduleNotification: прошедшее время → возвращает -1', () async {
      final service = NotificationService();

      // Продукт со сроком 10 минут НАЗАД
      final product = Product(
        id: 2,
        name: 'Просроченный',
        expiryDate: DateTime.now().subtract(const Duration(minutes: 10)),
        dateAdded: DateTime.now(),
      );

      final notificationId = await service.scheduleNotification(product);

      expect(notificationId, equals(-1),
          reason: 'Для прошедшего времени уведомление НЕ должно планироваться');
    });

    test('scheduleNotification: ровно через 5 минут → возвращает ID > 0', () async {
      final service = NotificationService();

      // Граничный случай: срок ровно через 5 минут
      // (notificationDate = expiryDate - 5 min = сейчас)
      final product = Product(
        id: 3,
        name: 'Граничный',
        expiryDate: DateTime.now().add(const Duration(minutes: 5)),
        dateAdded: DateTime.now(),
      );

      final notificationId = await service.scheduleNotification(product);

      // notificationDate = сейчас (не в прошлом) → должно запланироваться
      expect(notificationId, equals(100003),
          reason: 'Ровно через 5 минут — не в прошлом, должно работать');
    });

    test('scheduleNotification: 4 минуты → возвращает -1 (notificationDate уже прошло)', () async {
      final service = NotificationService();

      // Срок через 4 минуты → notificationDate = минус 1 минута от сейчас
      final product = Product(
        id: 4,
        name: 'Почти истёк',
        expiryDate: DateTime.now().add(const Duration(minutes: 4)),
        dateAdded: DateTime.now(),
      );

      final notificationId = await service.scheduleNotification(product);

      expect(notificationId, equals(-1),
          reason: 'notificationDate в прошлом → не должно планироваться');
    });
  });
}