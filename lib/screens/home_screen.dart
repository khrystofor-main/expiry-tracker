import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/product_provider.dart';
import '../models/product.dart';
import '../widgets/product_card.dart';
import 'add_product_screen.dart';

/// Главный экран — список продуктов с FAB.
///
/// Сортировка: от ближайшего срока годности к дальнему.
/// Пустое состояние: понятная подсказка пользователю.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Загружаем продукты при первом показе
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
          // Кнопка настроек (интервал напоминаний)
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

          if (provider.products.isEmpty) {
            return _buildEmptyState(theme);
          }

          return _buildProductList(provider);
        },
      ),
      // FAB: добавление продукта
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddOptions(context),
        icon: const Icon(Icons.add),
        label: const Text('Добавить'),
      ),
    );
  }

  /// Пустое состояние — когда список продуктов пуст.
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

  /// Список продуктов с поддержкой свайпа для удаления.
  Widget _buildProductList(ProductProvider provider) {
    return RefreshIndicator(
      onRefresh: provider.loadProducts,
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 8, bottom: 96),
        itemCount: provider.products.length,
        itemBuilder: (context, index) {
          final product = provider.products[index];
          return ProductCard(
            product: product,
            onDelete: () => _deleteProduct(provider, product),
          );
        },
      ),
    );
  }

  /// Удаление продукта с undo-возможностью через Snackbar.
  void _deleteProduct(ProductProvider provider, Product product) {
    // Сохраняем копию для возможного восстановления
    final deletedProduct = product;

    provider.deleteProduct(product.id!);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('«${deletedProduct.name}» удалён'),
        action: SnackBarAction(
          label: 'Отмена',
          onPressed: () {
            // Восстанавливаем продукт
            provider.addProduct(deletedProduct.copyWith(id: null));
          },
        ),
        duration: const Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Диалог выбора способа добавления: сканировать или вручную.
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
              // Ручка для свайпа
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
                      builder: (_) => const AddProductScreen(
                        scanMode: true,
                      ),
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
                      builder: (_) => const AddProductScreen(
                        scanMode: false,
                      ),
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

  /// Диалог настроек: интервал напоминания.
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
            // Простой выбор из предустановленных значений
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