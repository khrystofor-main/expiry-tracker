import 'dart:convert';
import 'package:http/http.dart' as http;

/// Сервис для поиска продукта по штрих-коду через Open Food Facts API.
///
/// API бесплатный, не требует ключа, но имеет лимиты.
/// Если продукт не найден или сеть недоступна — возвращает null.
class BarcodeService {
  static const _baseUrl = 'https://world.openfoodfacts.org/api/v2/product';

  /// Искать продукт по штрих-коду.
  ///
  /// Возвращает название продукта или null, если:
  /// - продукт не найден в базе
  /// - нет интернета
  /// - API вернул ошибку
  Future<String?> lookupBarcode(String barcode) async {
    try {
      final uri = Uri.parse('$_baseUrl/$barcode');
      final response = await http.get(uri).timeout(
        const Duration(seconds: 5),
      );

      if (response.statusCode != 200) return null;

      final data = json.decode(response.body) as Map<String, dynamic>;

      // Статус 1 = продукт найден
      if (data['status'] != 1) return null;

      final product = data['product'] as Map<String, dynamic>?;
      if (product == null) return null;

      // Пробуем несколько полей: сначала полное имя, потом бренд + название
      final productName = product['product_name'] as String?;
      final genericName = product['generic_name'] as String?;
      final brand = product['brands'] as String?;

      if (productName != null && productName.isNotEmpty) {
        return productName;
      }

      if (genericName != null && genericName.isNotEmpty) {
        if (brand != null && brand.isNotEmpty) {
          return '$brand $genericName';
        }
        return genericName;
      }

      return null;
    } catch (_) {
      // Сеть недоступна, таймаут, или другая ошибка — graceful fallback
      return null;
    }
  }
}