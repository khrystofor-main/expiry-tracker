import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/product_provider.dart';
import '../models/product.dart';
import '../widgets/product_card.dart';
import 'add_product_screen.dart';

/// Главный экран — список продуктов + скрытая корзина.
///
/// Сортировка: от ближайшего срока годности к дальнему.
/// Пустое состояние: понятная подсказка пользователю.
/// Корзина: скрываемый список удалённых продуктов (как Google Tasks).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      context.read<ProductProvider>().loadProducts();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Сроки годности'),
        centerTitle: false,
        actions: [
          // Кнопка очистки корзины (показывается если есть удалённые)
          Consumer<ProductProvider>(
            builder: (_, provider, __) {
              if (provider.deletedProducts.isEmpty) {
                return const SizedBox.shrink();
              }
              return IconButton(
                icon: const Icon(Icons.delete_sweep_outlined),
                tooltip: 'Очистить корзину',
                onPressed: () => _showClearTrashDialog(context),
              );
            },
          ),
          // Настройки
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Настройки',
            onPressed: () => _showSettingsDialog(context),
          ),
        ],
      ),
      body: Consumer<ProductProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.activeProducts.isEmpty &&
              provider.deletedProducts.isEmpty) {
            return _buildEmptyState(theme);
          }

          return _buildList(provider, theme);
        },
      ),
    );
  }

  // ─── Пустое состояние ──────────────────────────────────────────

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.kitchen_outlined,
              size: 80,
              color: theme.colorScheme.onSurfaceVariant.withOpacity(0.4),
            ),
            const SizedBox(height: 24),
            Text(
              'Нет продуктов',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Добавьте продукты, чтобы отслеживать\nих сроки годности',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: () => _showAddOptions(context),
              icon: const Icon(Icons.add),
              label: const Text('Добавить первый продукт'),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Список ─────────────────────────────────────────────────────

  Widget _buildList(ProductProvider provider, ThemeData theme) {
    return RefreshIndicator(
      onRefresh: provider.loadProducts,
      child: ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 32),
        children: [
          // Активные продукты
          ...provider.activeProducts.map(
            (product) => ProductCard(
              product: product,
              onDelete: () => provider.moveToTrash(product.id!),
            ),
          ),

          // Карточка «Добавить» (всегда внизу списка)
          _buildAddCard(theme),

          // Корзина (если есть удалённые)
          if (provider.deletedProducts.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildTrashSection(provider, theme),
          ],
        ],
      ),
    );
  }

  // ─── Карточка «Добавить» ────────────────────────────────────────

  Widget _buildAddCard(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        onTap: () => _showAddOptions(context),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 72,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withOpacity(0.4),
              style: BorderStyle.solid,
            ),
            // Прозрачный фон — как у пустой карточки
            color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.3),
          ),
          child: Center(
            child: Icon(
              Icons.add,
              size: 28,
              color: theme.colorScheme.primary.withOpacity(0.6),
            ),
          ),
        ),
      ),
    );
  }

  // ─── Корзина ────────────────────────────────────────────────────

  Widget _buildTrashSection(ProductProvider provider, ThemeData theme) {
    final dateFormat = DateFormat('dd.MM.yyyy');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Заголовок корзины (тап для раскрытия/скрытия)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: InkWell(
            onTap: provider.toggleTrash,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Icon(
                    provider.showTrash
                        ? Icons.expand_less
                        : Icons.expand_more,
                    size: 20,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Корзина',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${provider.deletedProducts.length}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const Spacer(),
                  // Кнопка очистки всей корзины
                  TextButton.icon(
                    onPressed: () => _showClearTrashDialog(context),
                    icon: const Icon(Icons.delete_outline, size: 16),
                    label: const Text('Очистить'),
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Список удалённых (если раскрыт)
        if (provider.showTrash)
          ...provider.deletedProducts.map(
            (product) => Dismissible(
              key: Key('deleted_${product.id}'),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 24),
                color: Colors.red.shade400,
                child:
                    const Icon(Icons.delete_forever, color: Colors.white),
              ),
              confirmDismiss: (_) async {
                return await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Удалить навсегда?'),
                    content: Text(
                        '«${product.name}» будет удалён без возможности восстановления.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Отмена'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: TextButton.styleFrom(
                            foregroundColor: Colors.red),
                        child: const Text('Удалить'),
                      ),
                    ],
                  ),
                ) ??
                    false;
              },
              onDismissed: (_) => provider.permanentlyDelete(product.id!),
              child: Card(
                margin:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                elevation: 0,
                color: theme.colorScheme.surfaceContainerHighest
                    .withOpacity(0.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: theme.colorScheme.outlineVariant.withOpacity(0.2),
                  ),
                ),
                child: ListTile(
                  leading: const Icon(Icons.delete_outline,
                      size: 20, color: Colors.grey),
                  title: Text(
                    product.name,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      decoration: TextDecoration.lineThrough,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  subtitle: Text(
                    'Удалён ${dateFormat.format(product.deletedAt!)}',
                    style: theme.textTheme.labelSmall,
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.restore_from_trash_outlined,
                        size: 20),
                    tooltip: 'Восстановить',
                    onPressed: () => provider.restoreProduct(product.id!),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ─── Диалоги ────────────────────────────────────────────────────

  void _showAddOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurfaceVariant
                      .withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Добавить продукт',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.qr_code_scanner),
                title: const Text('Сканировать штрих-код'),
                subtitle: const Text('Наведите камеру на штрих-код'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const AddProductScreen(scanMode: true),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit_note),
                title: const Text('Ввести вручную'),
                subtitle: const Text('Укажите название и срок годности'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const AddProductScreen(scanMode: false),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _showClearTrashDialog(BuildContext context) {
    final provider = context.read<ProductProvider>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Очистить корзину?'),
        content: Text(
            'Все ${provider.deletedProducts.length} продуктов будут удалены навсегда.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              provider.clearTrash();
              Navigator.pop(ctx);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Очистить'),
          ),
        ],
      ),
    );
  }

  void _showSettingsDialog(BuildContext context) {
    final provider = context.read<ProductProvider>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Настройки'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Напоминать за N дней до истечения срока:'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [1, 2, 3, 5, 7].map((days) {
                return ChoiceChip(
                  label: Text('$days дн.'),
                  selected: days == provider.reminderDays,
                  onSelected: (selected) {
                    if (selected) {
                      provider.setReminderDays(days);
                      Navigator.pop(ctx);
                    }
                  },
                );
              }).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }
}