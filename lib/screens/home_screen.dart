import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/product_provider.dart';
import '../models/product.dart';
import '../widgets/product_card.dart';
import 'add_product_screen.dart';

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
          Consumer<ProductProvider>(
            builder: (_, provider, __) {
              if (provider.deletedProducts.isEmpty) {
                return const SizedBox.shrink();
              }
              return IconButton(
                icon: const Icon(Icons.delete_sweep_outlined),
                tooltip: 'Очистить корзину',
                onPressed: () => _showClearTrashDialog(),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Настройки',
            onPressed: () => _showSettingsDialog(),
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
              onPressed: () => _showAddOptions(),
              icon: const Icon(Icons.add),
              label: const Text('Добавить первый продукт'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(ProductProvider provider, ThemeData theme) {
    return RefreshIndicator(
      onRefresh: provider.loadProducts,
      child: ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 32),
        children: [
          ...provider.activeProducts.map(
            (product) => ProductCard(
              product: product,
              onDelete: () => provider.moveToTrash(product.id!),
              onTap: () => _showEditDialog(product),
            ),
          ),

          // Карточка «Добавить»
          _buildAddCard(theme),

          if (provider.deletedProducts.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildTrashSection(provider, theme),
          ],
        ],
      ),
    );
  }

  /// Серая карточка с плюсом — достаточно контрастная, чтобы быть заметной.
  Widget _buildAddCard(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        onTap: () => _showAddOptions(),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 68,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFF3E3E44),
              width: 1,
            ),
            color: const Color(0xFF2A2A30),
          ),
          child: const Center(
            child: Icon(Icons.add, size: 28, color: Color(0xFF777777)),
          ),
        ),
      ),
    );
  }

  // ─── Редактирование ────────────────────────────────────────────

  void _showEditDialog(Product product) {
    final nameCtrl = TextEditingController(text: product.name);
    final theme = Theme.of(context);
    var expiryDate = product.expiryDate;
    final dateFormat = DateFormat('dd.MM.yyyy, HH:mm');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Редактировать'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Название',
                  hintText: 'Например: Молоко',
                ),
                autofocus: true,
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: () async {
                  final pickedDate = await showDatePicker(
                    context: ctx,
                    initialDate: expiryDate,
                    firstDate:
                        DateTime.now().subtract(const Duration(days: 365)),
                    lastDate:
                        DateTime.now().add(const Duration(days: 365 * 5)),
                    helpText: 'Срок годности',
                  );
                  if (pickedDate == null) return;

                  // После даты — выбор времени
                  if (!ctx.mounted) return;
                  final pickedTime = await showTimePicker(
                    context: ctx,
                    initialTime: TimeOfDay.fromDateTime(expiryDate),
                    helpText: 'Время',
                  );

                  setDialogState(() {
                    expiryDate = DateTime(
                      pickedDate.year,
                      pickedDate.month,
                      pickedDate.day,
                      pickedTime?.hour ?? expiryDate.hour,
                      pickedTime?.minute ?? expiryDate.minute,
                    );
                  });
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: theme.colorScheme.outline.withOpacity(0.4)),
                    color: const Color(0xFF2A2A2F),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today,
                          size: 18, color: Color(0xFF999999)),
                      const SizedBox(width: 12),
                      Text(
                        dateFormat.format(expiryDate),
                        style: theme.textTheme.bodyLarge,
                      ),
                      const Spacer(),
                      Text(
                        'Изменить',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;

                final updated = product.copyWith(
                  name: name,
                  expiryDate: expiryDate,
                );
                context.read<ProductProvider>().updateProduct(updated);
                Navigator.pop(ctx);
              },
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Корзина ──────────────────────────────────────────────────

  Widget _buildTrashSection(ProductProvider provider, ThemeData theme) {
    final dateFormat = DateFormat('dd.MM.yyyy');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                  Text('Корзина',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      )),
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('${provider.deletedProducts.length}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        )),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _showClearTrashDialog(),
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
                ),
                child: ListTile(
                  leading: const Icon(Icons.delete_outline,
                      size: 20, color: Colors.grey),
                  title: Text(product.name,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        decoration: TextDecoration.lineThrough,
                        color: theme.colorScheme.onSurfaceVariant,
                      )),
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

  // ─── Диалоги ──────────────────────────────────────────────────

  void _showAddOptions() {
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
              Text('Добавить продукт',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.qr_code_scanner),
                title: const Text('Сканировать штрих-код'),
                subtitle: const Text('Наведите камеру на штрих-код'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const AddProductScreen(scanMode: true)));
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit_note),
                title: const Text('Ввести вручную'),
                subtitle: const Text('Укажите название и срок годности'),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const AddProductScreen(scanMode: false)));
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _showClearTrashDialog() {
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

  void _showSettingsDialog() {
    final provider = context.read<ProductProvider>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Настройки'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('⏱️ Тестовый режим:'),
            const SizedBox(height: 8),
            Text(
              'Уведомление приходит за ${provider.reminderMinutes} мин. '
              'до указанного срока годности (с точностью до минуты).',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Чтобы проверить: установите срок годности на сегодня '
              '+ несколько минут от текущего времени — '
              'уведомление придёт через заданное время.',
              style: TextStyle(fontSize: 12, color: Color(0xFF777777)),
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