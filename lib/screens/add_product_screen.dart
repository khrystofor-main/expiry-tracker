import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/product.dart';
import '../providers/product_provider.dart';
import '../services/barcode_service.dart';

/// Экран добавления продукта.
///
/// Два режима:
/// - [scanMode] = true — открывается сканер штрих-кода
/// - [scanMode] = false — ручной ввод названия и даты
class AddProductScreen extends StatefulWidget {
  final bool scanMode;

  const AddProductScreen({super.key, required this.scanMode});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _barcodeService = BarcodeService();

  DateTime _expiryDate = DateTime.now().add(const Duration(days: 7));
  String? _barcode;
  bool _isScanning = false;
  bool _isLookingUp = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.scanMode ? 'Сканирование' : 'Новый продукт'),
      ),
      body: widget.scanMode && _isScanning
          ? _buildScanner()
          : _buildManualForm(theme),
    );
  }

  // ─── Сканер штрих-кода ────────────────────────────────────────────

  Widget _buildScanner() {
    return Stack(
      children: [
        // Камера-сканер
        MobileScanner(
          onDetect: (capture) {
            // Блокируем повторные срабатывания
            if (_isLookingUp) return;

            final barcode = capture.barcodes.firstOrNull;
            if (barcode == null || barcode.rawValue == null) return;

            _onBarcodeDetected(barcode.rawValue!);
          },
        ),
        // Оверлей с рамкой
        Center(
          child: Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: 2),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        // Инструкция
        Positioned(
          bottom: 100,
          left: 0,
          right: 0,
          child: Text(
            'Наведите камеру на штрих-код',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              shadows: [
                Shadow(
                  color: Colors.black.withOpacity(0.5),
                  blurRadius: 4,
                ),
              ],
            ),
          ),
        ),
        // Кнопка «Ввести вручную» если сканер не дал результата
        Positioned(
          bottom: 40,
          left: 32,
          right: 32,
          child: OutlinedButton.icon(
            onPressed: () {
              setState(() => _isScanning = false);
            },
            icon: const Icon(Icons.edit, color: Colors.white),
            label: const Text(
              'Ввести вручную',
              style: TextStyle(color: Colors.white),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.white),
            ),
          ),
        ),
        // Индикатор загрузки при поиске в API
        if (_isLookingUp)
          const Center(child: CircularProgressIndicator(color: Colors.white)),
      ],
    );
  }

  /// Обработчик найденного штрих-кода.
  void _onBarcodeDetected(String rawValue) async {
    setState(() {
      _barcode = rawValue;
      _isLookingUp = true;
    });

    // Ищем название продукта через Open Food Facts API
    final productName = await _barcodeService.lookupBarcode(rawValue);

    if (mounted) {
      setState(() {
        _isLookingUp = false;
        _isScanning = false;
        if (productName != null) {
          _nameController.text = productName;
        }
      });

      // Если продукт не найден — показываем сообщение
      if (productName == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Продукт не найден в базе. Введите название вручную.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // ─── Форма ручного ввода ──────────────────────────────────────────

  Widget _buildManualForm(ThemeData theme) {
    final dateFormat = DateFormat('dd.MM.yyyy, HH:mm');

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Название продукта
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Название продукта',
              hintText: 'Например: Молоко',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.shopping_basket),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Введите название';
              }
              return null;
            },
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: 24),

          // Дата срока годности
          Text(
            'Срок годности',
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: theme.colorScheme.outline),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today),
                  const SizedBox(width: 12),
                  Text(
                    dateFormat.format(_expiryDate),
                    style: theme.textTheme.bodyLarge,
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _pickDate,
                    child: const Text('Изменить'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Быстрые кнопки: +3 дня, +7 дней, +14 дней
          Row(
            children: [
              _QuickDateChip(
                label: '+3 дня',
                onTap: () => setState(() {
                  _expiryDate = DateTime.now().add(const Duration(days: 3));
                }),
              ),
              const SizedBox(width: 8),
              _QuickDateChip(
                label: '+7 дней',
                onTap: () => setState(() {
                  _expiryDate = DateTime.now().add(const Duration(days: 7));
                }),
              ),
              const SizedBox(width: 8),
              _QuickDateChip(
                label: '+14 дней',
                onTap: () => setState(() {
                  _expiryDate = DateTime.now().add(const Duration(days: 14));
                }),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Штрих-код (если был отсканирован)
          if (_barcode != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.qr_code, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Штрих-код: $_barcode',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 32),

          // Кнопка сохранения
          FilledButton.icon(
            onPressed: _isSaving ? null : _saveProduct,
            icon: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check),
            label: const Text('Сохранить'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 52),
            ),
          ),
        ],
      ),
    );
  }

  /// Выбор даты и времени через DatePicker + TimePicker.
  void _pickDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _expiryDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      helpText: 'Выберите срок годности',
    );

    if (pickedDate == null) return;

    // После выбора даты — сразу выбор времени
    if (!mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_expiryDate),
      helpText: 'Выберите время',
    );

    if (pickedTime != null) {
      setState(() {
        _expiryDate = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          pickedTime.hour,
          pickedTime.minute,
        );
      });
    } else {
      // Если время не выбрано — сохраняем время из предыдущего значения
      setState(() {
        _expiryDate = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          _expiryDate.hour,
          _expiryDate.minute,
        );
      });
    }
  }

  /// Сохранение продукта.
  void _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final product = Product(
      name: _nameController.text.trim(),
      barcode: _barcode,
      dateAdded: DateTime.now(),
      expiryDate: _expiryDate,
    );

    await context.read<ProductProvider>().addProduct(product);

    if (mounted) {
      Navigator.pop(context);
    }
  }
}

/// Маленький чип для быстрой установки даты.
class _QuickDateChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickDateChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label),
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
    );
  }
}