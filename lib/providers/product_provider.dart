import 'package:flutter/foundation.dart';
import '../models/product.dart';
import '../db/database_helper.dart';
import '../services/notification_service.dart';

/// Provider для управления списком продуктов.
///
/// Отвечает за:
/// - загрузку продуктов из БД (активные и удалённые)
/// - добавление / мягкое удаление / восстановление / полное удаление
/// - планирование / отмену уведомлений
/// - сортировку (от ближайшего срока к дальнему)
class ProductProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();
  final NotificationService _notifications = NotificationService();

  List<Product> _activeProducts = [];
  List<Product> _deletedProducts = [];
  bool _isLoading = false;
  bool _showTrash = false; // раскрыта ли корзина

  List<Product> get activeProducts => _activeProducts;
  List<Product> get deletedProducts => _deletedProducts;
  bool get isLoading => _isLoading;
  bool get showTrash => _showTrash;

  /// Текущий интервал напоминания (минуты, тестовый режим).
  int get reminderMinutes => NotificationService.reminderMinutesBefore;

  // ─── Загрузка ─────────────────────────────────────────────────

  /// Загрузить все продукты из БД.
  Future<void> loadProducts() async {
    _isLoading = true;
    notifyListeners();

    _activeProducts = await _db.getActiveProducts();
    _deletedProducts = await _db.getDeletedProducts();

    _isLoading = false;
    notifyListeners();
  }

  // ─── Добавление ─────────────────────────────────────────────────

  /// Добавить продукт и запланировать для него уведомление.
  Future<Product> addProduct(Product product) async {
    final id = await _db.insertProduct(product);
    final saved = product.copyWith(id: id);

    final notificationId = await _notifications.scheduleNotification(saved);
    final updated = saved.copyWith(notificationId: notificationId);
    await _db.updateProduct(updated);

    _activeProducts.add(updated);
    _activeProducts.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
    notifyListeners();

    return updated;
      }

      /// Обновить существующий продукт (название, срок годности).
      /// Перепланирует уведомление, если изменился срок.
      Future<void> updateProduct(Product updated) async {
        final old = _activeProducts.firstWhere((p) => p.id == updated.id);

        // Отменить старое уведомление
        if (old.notificationId != null) {
          await _notifications.cancelNotification(old.notificationId!);
        }

        // Запланировать новое
        final newNotifId = await _notifications.scheduleNotification(updated);
        final withNotif = updated.copyWith(notificationId: newNotifId);

        await _db.updateProduct(withNotif);

        // Обновить в списке
        final idx = _activeProducts.indexWhere((p) => p.id == updated.id);
        _activeProducts[idx] = withNotif;
        _activeProducts.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
        notifyListeners();
      }

      // ─── Удаление (мягкое) ─────────────────────────────────────────

  /// Переместить продукт в корзину.
  Future<void> moveToTrash(int id) async {
    final product = _activeProducts.firstWhere((p) => p.id == id);

    // Отменить уведомление
    if (product.notificationId != null) {
      await _notifications.cancelNotification(product.notificationId!);
    }

    await _db.softDeleteProduct(id);

    // Перемещаем из активных в удалённые
    _activeProducts.removeWhere((p) => p.id == id);
    final deleted = product.copyWith(
      isDeleted: true,
      deletedAt: DateTime.now(),
      notificationId: null,
    );
    _deletedProducts.insert(0, deleted);
    notifyListeners();
  }

  // ─── Восстановление ────────────────────────────────────────────

  /// Восстановить продукт из корзины.
  Future<void> restoreProduct(int id) async {
    final product = _deletedProducts.firstWhere((p) => p.id == id);

    await _db.restoreProduct(id);

    // Планируем уведомление заново
    final restored = product.copyWith(
      isDeleted: false,
      deletedAt: null,
    );
    final notificationId =
        await _notifications.scheduleNotification(restored);
    final withNotification = restored.copyWith(
      notificationId: notificationId,
    );
    await _db.updateProduct(withNotification);

    _deletedProducts.removeWhere((p) => p.id == id);
    _activeProducts.add(withNotification);
    _activeProducts.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
    notifyListeners();
  }

  // ─── Полное удаление ───────────────────────────────────────────

  /// Навсегда удалить продукт из БД.
  Future<void> permanentlyDelete(int id) async {
    await _db.deleteProduct(id);
    _deletedProducts.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  // ─── Очистка корзины ───────────────────────────────────────────

  /// Удалить все продукты из корзины.
  Future<void> clearTrash() async {
    await _db.clearTrash();
    _deletedProducts.clear();
    notifyListeners();
  }

  // ─── Корзина ────────────────────────────────────────────────────

  /// Переключить видимость корзины.
  void toggleTrash() {
    _showTrash = !_showTrash;
    notifyListeners();
  }

  // ─── Уведомления ────────────────────────────────────────────────

  /// Изменить интервал напоминания (тестовый: зафиксирован на 5 мин).
  /// В тестовой ветке этот метод оставлен для совместимости.
  Future<void> setReminderMinutes(int minutes) async {
    // В тестовой ветке интервал жёстко зафиксирован — всегда 5 минут.
    await rescheduleAllNotifications();
  }

  /// Перепланировать все уведомления.
  Future<void> rescheduleAllNotifications() async {
    await _notifications.cancelAll();

    for (final product in _activeProducts) {
      final notificationId =
          await _notifications.scheduleNotification(product);
      final updated = product.copyWith(notificationId: notificationId);
      await _db.updateProduct(updated);
    }

    await loadProducts();
  }
}