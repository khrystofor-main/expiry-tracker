import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/product.dart';
import 'expiry_indicator.dart';

/// Карточка продукта для главного списка.
///
/// - Цветная только левая полоска (зелёный / жёлтый / красный)
/// - Карточка — серая, монохромная
/// - Тап по карточке → редактирование названия и срока
/// - Свайп → мягкое удаление в корзину
class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onDelete;
  final VoidCallback onTap;

  const ProductCard({
    super.key,
    required this.product,
    required this.onDelete,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('dd.MM.yyyy');

    // Цвет полоски — единственный цветной элемент
    final stripeColor = switch (product.expiryStatus) {
      ExpiryStatus.fresh => const Color(0xFF4CAF50),
      ExpiryStatus.expiringSoon => const Color(0xFFFFC107),
      ExpiryStatus.expired => const Color(0xFFEF5350),
    };

    return Dismissible(
      key: Key('product_${product.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (direction) async {
        return await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Удалить продукт?'),
                content:
                    Text('Переместить «${product.name}» в корзину?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Отмена'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('Удалить'),
                  ),
                ],
              ),
            ) ??
            false;
      },
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: Colors.red.shade400,
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        elevation: 0,
        // Карточка без обводки — чисто серая
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap, // ← тап → редактирование
          child: IntrinsicHeight(
            child: Row(
              children: [
                // Цветная левая полоска — единственный цветной элемент
                Container(
                  width: 4,
                  decoration: BoxDecoration(
                    color: stripeColor,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(12),
                      bottomLeft: Radius.circular(12),
                    ),
                  ),
                ),
                // Монохромное содержимое
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFFEEEEEE),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today,
                                size: 14, color: Color(0xFF888888)),
                            const SizedBox(width: 6),
                            Text(
                              'До ${dateFormat.format(product.expiryDate)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: const Color(0xFF999999),
                              ),
                            ),
                            const Spacer(),
                            // Индикатор статуса — без текста, только иконка
                            Icon(
                              switch (product.expiryStatus) {
                                ExpiryStatus.fresh => Icons.check_circle,
                                ExpiryStatus.expiringSoon =>
                                  Icons.warning_amber_rounded,
                                ExpiryStatus.expired => Icons.error,
                              },
                              size: 18,
                              color: stripeColor,
                            ),
                          ],
                        ),
                        if (product.expiryStatus != ExpiryStatus.fresh) ...[
                          const SizedBox(height: 4),
                          Text(
                            _daysText(product.daysUntilExpiry),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: stripeColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _daysText(int days) {
    if (days < 0) return 'Просрочен на ${-days} дн.';
    if (days == 0) return 'Истекает сегодня';
    return 'Осталось $days дн.';
  }
}