/// Модель продукта — основной объект предметной области.
/// Хранит информацию о продукте, его штрих-коде и сроке годности.
class Product {
  final int? id;
  final String name;
  final String? barcode;
  final DateTime dateAdded;
  final DateTime expiryDate;
  final int? notificationId; // ID запланированного уведомления (Android)
  final bool isDeleted; // Маркер мягкого удаления (корзина)
  final DateTime? deletedAt; // Когда был удалён (для сортировки в корзине)

  Product({
    this.id,
    required this.name,
    this.barcode,
    required this.dateAdded,
    required this.expiryDate,
    this.notificationId,
    this.isDeleted = false,
    this.deletedAt,
  });

  /// Количество дней до истечения срока годности.
  /// Отрицательное значение = срок уже истёк.
  int get daysUntilExpiry {
    final now = DateTime.now();
    // Сравниваем только даты, без времени
    final today = DateTime(now.year, now.month, now.day);
    final expiry = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    return expiry.difference(today).inDays;
  }

  /// Статус срока годности.
  ExpiryStatus get expiryStatus {
    if (daysUntilExpiry <= 0) return ExpiryStatus.expired;
    if (daysUntilExpiry <= 3) return ExpiryStatus.expiringSoon;
    return ExpiryStatus.fresh;
  }

  /// Создать Product из Map (результат SQLite-запроса).
  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as int?,
      name: map['name'] as String,
      barcode: map['barcode'] as String?,
      dateAdded: DateTime.fromMillisecondsSinceEpoch(map['date_added'] as int),
      expiryDate:
          DateTime.fromMillisecondsSinceEpoch(map['expiry_date'] as int),
      notificationId: map['notification_id'] as int?,
      isDeleted: (map['is_deleted'] as int?) == 1,
      deletedAt: map['deleted_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['deleted_at'] as int)
          : null,
    );
  }

  /// Преобразовать Product в Map для записи в SQLite.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'barcode': barcode,
      'date_added': dateAdded.millisecondsSinceEpoch,
      'expiry_date': expiryDate.millisecondsSinceEpoch,
      'notification_id': notificationId,
      'is_deleted': isDeleted ? 1 : 0,
      'deleted_at': deletedAt?.millisecondsSinceEpoch,
    };
  }

  /// Копировать Product с изменёнными полями (паттерн immutable).
  Product copyWith({
    int? id,
    String? name,
    String? barcode,
    DateTime? dateAdded,
    DateTime? expiryDate,
    int? notificationId,
    bool? isDeleted,
    DateTime? deletedAt,
    bool clearNotificationId = false,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      barcode: barcode ?? this.barcode,
      dateAdded: dateAdded ?? this.dateAdded,
      expiryDate: expiryDate ?? this.expiryDate,
      notificationId:
          clearNotificationId ? null : notificationId ?? this.notificationId,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  @override
  String toString() =>
      'Product(id: $id, name: $name, expiry: $expiryDate, '
      'deleted: $isDeleted, status: $expiryStatus)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Product &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          barcode == other.barcode &&
          isDeleted == other.isDeleted;

  @override
  int get hashCode =>
      Object.hash(id, name, barcode, dateAdded, expiryDate, isDeleted);
}

/// Статус срока годности продукта.
enum ExpiryStatus {
  /// Свежий — срок годности больше 3 дней (зелёный)
  fresh,

  /// Скоро истекает — 1–3 дня (жёлтый)
  expiringSoon,

  /// Истёк — сегодня или раньше (красный)
  expired,
}