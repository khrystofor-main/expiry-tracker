import 'package:flutter/foundation.dart';
import '../models/product.dart';
import '../db/database_helper.dart';
import '../services/notification_service.dart';

/// Provider для управления списком продуктов.
///
/// Отвечает за:
/// - загрузку продуктов из БД
/// - добавление / удаление
/// - планирование / отмену уведомлений
/// - сортировку (от ближайшего срока к дальнему)
class ProductProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();
  final NotificationService _notifications = NotificationService();

  List<Product> _products = [];
  bool _isLoading = false;

  List<Product> get products => _products;
  bool get isLoading => _isLoading;

  /// Загрузить все продукты из БД.
  Future<void> loadProducts() async {
    _isLoading = true;
    notifyListeners();

    _products = await _db.getAllProducts();

    _isLoading = false;
    notifyListeners();
  }

  /// Добавить продукт и запланировать для него уведомление.
  ///
  /// Возвращает созданный Product с присвоенным id.
  Future<Product> addProduct(Product product) async {
    // 1. Сохраняем в БД
    final id = await _db.insertProduct(product);
    final saved = product.copyWith(id: id);

    // 2. Планируем уведомление
    final notificationId = await _notifications.scheduleNotification(saved);

    // 3. Обновляем запись с notificationId
    final updated = saved.copyWith(notificationId: notificationId);
    await _db.updateProduct(updated);

    // 4. Обновляем список
    _products.add(updated);
    _products.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
    notifyListeners();

    return updated;
  }

  /// Удалить продукт и отменить его уведомление.
  Future<void> deleteProduct(int id) async {
    // Найти продукт перед удалением (нужен notificationId)
    final product = _products.firstWhere((p) => p.id == id);

    // Отменить уведомление
    if (product.notificationId != null) {
      await _notifications.cancelNotification(product.notificationId!);
    }

    // Удалить из БД
    await _db.deleteProduct(id);

    // Удалить из списка
    _products.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  /// Перепланировать все уведомления (вызывается при старте приложения
  /// и после изменения интервала напоминаний в настройках).
  Future<void> rescheduleAllNotifications() async {
    await _notifications.cancelAll();

    for (final product in _products) {
      final notificationId =
          await _notifications.scheduleNotification(product);
      final updated = product.copyWith(notificationId: notificationId);
      await _db.updateProduct(updated);
    }

    // Перезагружаем список с обновлёнными notificationId
    await loadProducts();
  }

  /// Изменить интервал напоминания (дни до срока).
  Future<void> setReminderDays(int days) async {
    _notifications.reminderDaysBefore = days;
    await rescheduleAllNotifications();
  }

  /// Сколько продуктов с истекающим сроком.
  int get expiringSoonCount =>
      _products.where((p) => p.expiryStatus == ExpiryStatus.expiringSoon).length;

  /// Сколько просроченных продуктов.
  int get expiredCount =>
      _products.where((p) => p.expiryStatus == ExpiryStatus.expired).length;

  /// Текущий интервал напоминания (дни).
  int get reminderDays => _notifications.reminderDaysBefore;
}