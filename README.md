# Expiry Tracker — трекер сроков годности продуктов

Офлайн-приложение на Flutter для отслеживания сроков годности продуктов.
Без бэкенда, без аккаунтов — все данные на устройстве.

---

## 🚀 Быстрый старт

```bash
# 1. Клонируй / скопируй проект
cd expiry_tracker

# 2. Установи зависимости
flutter pub get

# 3. Запусти на устройстве или эмуляторе
flutter run
```

---

## 📦 Зависимости

| Пакет | Назначение |
|---|---|
| `provider` | State management |
| `sqflite` | Локальная SQLite БД |
| `mobile_scanner` | Сканер штрих-кодов |
| `flutter_local_notifications` | Локальные пуш-уведомления |
| `http` | Запросы к Open Food Facts API |
| `intl` | Форматирование дат |
| `timezone` | Временные зоны для уведомлений |
| `permission_handler` | Запрос разрешений (камера) |

---

## 🔧 Настройка разрешений

### Android

Файл: `android/app/src/main/AndroidManifest.xml`

```xml
<manifest>
    <!-- Камера для сканера штрих-кодов -->
    <uses-permission android:name="android.permission.CAMERA" />

    <!-- Уведомления (Android 13+ требуется POST_NOTIFICATIONS) -->
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />

    <!-- Интернет для запросов к Open Food Facts API -->
    <uses-permission android:name="android.permission.INTERNET" />

    <application ...>
        <!-- Стандартный activity -->
        <activity android:name=".MainActivity" ... />
    </application>
</manifest>
```

### iOS

Файл: `ios/Runner/Info.plist`

Добавь внутрь `<dict>`:

```xml
<!-- Камера -->
<key>NSCameraUsageDescription</key>
<string>Камера нужна для сканирования штрих-кодов продуктов</string>

<!-- Фото-библиотека (опционально, если Mobile Scanner запросит) -->
<key>NSPhotoLibraryUsageDescription</key>
<string>Нужен доступ к фотографиям для сканирования штрих-кодов</string>
```

---

## 📂 Структура проекта

```
lib/
├── main.dart                    # Точка входа, тема, инициализация
├── models/
│   └── product.dart             # Модель Product + ExpiryStatus
├── db/
│   └── database_helper.dart     # SQLite CRUD (singleton)
├── services/
│   ├── notification_service.dart # Планирование/отмена уведомлений
│   └── barcode_service.dart     # Open Food Facts API lookup
├── providers/
│   └── product_provider.dart    # State management (ChangeNotifier)
├── screens/
│   ├── home_screen.dart         # Главный список + FAB + empty state
│   └── add_product_screen.dart  # Сканер / ручной ввод
└── widgets/
    ├── product_card.dart         # Карточка продукта с Dismissible
    └── expiry_indicator.dart     # Цветовой индикатор статуса
```

---

## 🧪 Тесты

```bash
# Запустить все тесты
flutter test

# Только тесты модели
flutter test test/models/product_test.dart

# Только тесты БД
flutter test test/db/database_helper_test.dart
```

---

## 🎨 Дизайн-решения

- **Почему sqflite, а не Hive/Isar?**  
  SQLite — зрелая, стабильная БД с десятилетиями использования. Для MVP с простым CRUD SQL проще дебажить, а миграции схемы предсказуемы. Hive быстрее на чтение, но для < 1000 продуктов разница незаметна.

- **Почему Provider, а не BLoC/Riverpod?**  
  Provider — самый простой state management без boilerplate. Для такого масштаба идеален. Если проект вырастет — мигрировать на Riverpod будет легко (тот же автор).

- **Почему mobile_scanner, а не google_mlkit?**  
  mobile_scanner легче, не требует Google Play Services, работает на устройствах без Google-сервисов (Huawei, etc.).

---

## ⚠️ Обработка ошибок

- **Нет интернета при сканировании** — graceful fallback: продукт не найден → пользователь вводит название вручную
- **Нет разрешения на камеру** — mobile_scanner сам показывает диалог с запросом
- **Нет разрешения на уведомления** — `NotificationService.requestPermission()` вернёт false, можно показать инструкцию пользователю
- **Перезапуск устройства** — при старте `main()` вызывает `rescheduleAllNotifications()`, перепланируя все уведомления заново

---

## 🔮 Что можно добавить позже

- Категории продуктов (молочка, овощи, etc.)
- Экспорт списка в PDF / картинку
- Виджет на домашний экран
- Тёмная тема (уже готова в коде!)
- Локализация (RU / EN / CZ)