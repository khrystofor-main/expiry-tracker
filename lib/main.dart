import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/product_provider.dart';
import 'services/notification_service.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final notificationService = NotificationService();
  await notificationService.init();
  await notificationService.requestPermission();

  runApp(const ExpiryTrackerApp());
}

class ExpiryTrackerApp extends StatelessWidget {
  const ExpiryTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) {
        final provider = ProductProvider();
        Future.microtask(() async {
          await provider.loadProducts();
          await provider.rescheduleAllNotifications();
        });
        return provider;
      },
      child: MaterialApp(
        title: 'Expiry Tracker',
        debugShowCheckedModeBanner: false,
        theme: _buildGrayTheme(),
        themeMode: ThemeMode.dark, // Тёмный режим — но серый, не чёрный
        home: const HomeScreen(),
      ),
    );
  }

  /// Серая тема: фон #1A1A1E, карточки #242428, акцент только на полосках.
  ThemeData _buildGrayTheme() {
    const surface = Color(0xFF1A1A1E);
    const card = Color(0xFF242428);
    const cardBorder = Color(0xFF2E2E33);

    final colorScheme = ColorScheme.dark(
      surface: surface,
      primary: const Color(0xFF9E9E9E), // Серый primary — для кнопок, иконок
      onPrimary: Colors.white,
      secondary: const Color(0xFF757575),
      onSurface: const Color(0xFFEEEEEE),
      onSurfaceVariant: const Color(0xFF999999),
      outline: cardBorder,
      outlineVariant: cardBorder,
      surfaceContainerHighest: const Color(0xFF2A2A2F),
      error: const Color(0xFFCF6679),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surface,
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 1,
        backgroundColor: surface,
        foregroundColor: Color(0xFFEEEEEE),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: cardBorder, width: 0.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: Color(0xFF222226),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xFF222226),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF3A3A40),
          foregroundColor: Colors.white,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF2A2A2F),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF555555)),
        ),
      ),
    );
  }
}