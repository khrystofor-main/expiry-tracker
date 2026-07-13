import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import '../models/product.dart';

/// Сервис локальных пуш-уведомлений.
///
/// Планирует уведомления за N дней до истечения срока годности.
/// При удалении продукта — отменяет соответствующее уведомление.
/// При перезапуске ОС — Android требует перепланирования (см. main.dart).
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// Дефолтное значение: за сколько дней предупреждать.
  /// Пользователь может изменить через настройки.
  int reminderDaysBefore = 3;

  // ─── Инициализация ────────────────────────────────────────────────

  /// Инициализировать плагин уведомлений.
  /// Вызывается один раз при старте приложения.
  Future<void> init() async {
    // Инициализация временных зон для timezone-пакета
    tz_data.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      settings,
      // Колбэк при нажатии на уведомление — открываем приложение
      onDidReceiveNotificationResponse: (response) {
        // Можно добавить навигацию на конкретный продукт в будущем
      },
    );
  }

  // ─── Разрешения ───────────────────────────────────────────────────

  /// Запросить разрешение на уведомления (Android 13+ / iOS).
  Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      final granted = await android.requestNotificationsPermission();
      return granted ?? false;
    }

    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      final granted = await ios.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }

    return true; // Платформа без системы разрешений
  }

  // ─── Планирование ─────────────────────────────────────────────────

  /// Запланировать уведомление для продукта.
  ///
  /// Уведомление сработает за [reminderDaysBefore] дней до [product.expiryDate].
  /// Возвращает notificationId, который сохраняется в БД.
  Future<int> scheduleNotification(Product product) async {
    final expiryDate = product.expiryDate;

    // Дата уведомления = срок годности минус N дней, в 9:00 утра
    final notificationDate = DateTime(
      expiryDate.year,
      expiryDate.month,
      expiryDate.day - reminderDaysBefore,
      9, // 9:00 утра
    );

    // Если дата уже прошла — не планируем
    if (notificationDate.isBefore(DateTime.now())) {
      return -1;
    }

    // Уникальный ID: используем product.id + большое смещение
    final notificationId = product.id! + 100000;

    final daysUntil = product.expiryDate
        .difference(DateTime.now())
        .inDays
        .clamp(0, 999);

    final title = 'Срок годности истекает';
    final body = daysUntil <= 0
        ? '${product.name} — срок годности истёк сегодня!'
        : '${product.name} — срок годности истекает через $daysUntil дн.';

    await _plugin.zonedSchedule(
      notificationId,
      title,
      body,
      tz.TZDateTime.from(notificationDate, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'expiry_reminders',
          'Напоминания о сроках',
          channelDescription: 'Уведомления о скором истечении срока годности',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dateAndTime,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );

    return notificationId;
  }

  /// Отменить уведомление для продукта.
  Future<void> cancelNotification(int notificationId) async {
    await _plugin.cancel(notificationId);
  }

  /// Отменить все уведомления (при перепланировании).
  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}