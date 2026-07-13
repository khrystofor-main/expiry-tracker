import 'package:flutter/material.dart';
import '../models/product.dart';

/// Виджет-индикатор срока годности.
///
/// Цветовая схема:
/// - 🟢 Зелёный — свежий (> 3 дней)
/// - 🟡 Жёлтый — истекает (1–3 дня)
/// - 🔴 Красный — истёк
class ExpiryIndicator extends StatelessWidget {
  final ExpiryStatus status;
  final bool showLabel;

  const ExpiryIndicator({
    super.key,
    required this.status,
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (color, label, icon) = switch (status) {
      ExpiryStatus.fresh => (
        Colors.green.shade400,
        'Свежий',
        Icons.check_circle_outline,
      ),
      ExpiryStatus.expiringSoon => (
        Colors.amber.shade600,
        'Скоро истекает',
        Icons.warning_amber_rounded,
      ),
      ExpiryStatus.expired => (
        Colors.red.shade400,
        'Истёк',
        Icons.error_outline,
      ),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 18),
        if (showLabel) ...[
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}