import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/product.dart';
import 'expiry_indicator.dart';

/// Карточка продукта для главного списка.
///
/// Отображает:
/// - Название продукта
/// - Дату срока годности
/// - Цветовой индикатор статуса
/// - Поддерживает свайп для удаления
class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onDelete;

  const ProductCard({
    super.key,
    required this.product,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('dd.MM.yyyy');
    final status = product.expiryStatus;

    // Цвет левой полоски — по статусу
    final stripeColor = switch (status) {
      ExpiryStatus.fresh => Colors.green.shade400,
      ExpiryStatus.expiringSoon => Colors.amber.shade600,
      ExpiryStatus.expired => Colors.red.shade400,
    };

    return Dismissible(
      key: Key('product_${product.id}'),
      direction: DismissDirection.endToStart,
      // Подтверждение удаления
      confirmDismiss: (direction) async {
        return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Удалить продукт?'),
            content: Text('Вы уверены, что хотите удалить «${product.name}»?'),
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
        ) ?? false;
      },
      onDismissed: (_) => onDelete(),
      // Фон под свайпом — красная полоса с иконкой
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: Colors.red.shade400,
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: theme.colorScheme.outlineVariant.withOpacity(0.3),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            // В будущем — экран деталей продукта
          },
          child: IntrinsicHeight(
            child: Row(
              children: [
                // Цветная левая полоска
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
                // Основное содержимое
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              size: 14,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'До ${dateFormat.format(product.expiryDate)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const Spacer(),
                            ExpiryIndicator(status: status),
                          ],
                        ),
                        // Строка с днями до истечения
                        if (status != ExpiryStatus.fresh) ...[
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

  /// Текст с количеством дней.
  String _daysText(int days) {
    if (days < 0) return 'Просрочен на ${-days} дн.';
    if (days == 0) return 'Истекает сегодня';
    return 'Осталось $days дн.';
  }
}