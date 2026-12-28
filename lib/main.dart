import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'features/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inizializza window_manager (con timeout difensivo)
  try {
    await windowManager.ensureInitialized().timeout(
      const Duration(seconds: 3),
      onTimeout: () {
        debugPrint('[Interceptor] windowManager.ensureInitialized timeout');
      },
    );
  } catch (e) {
    debugPrint('[Interceptor] windowManager.ensureInitialized error: $e');
  }

  // Dimensioni finestra fisse (screen_retriever rimosso)
  const initialW = 1280.0;
  const initialH = 800.0;
  const minW = 800.0;
  const minH = 500.0;

  final windowOptions = WindowOptions(
    size: const Size(initialW, initialH),
    minimumSize: const Size(minW, minH),
    center: true,
    title: 'Interceptor',
  );

  // Avvia l'app PRIMA, poi mostra la finestra in modo asincrono
  runApp(const InterceptorApp());

  try {
    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
    }).timeout(
      const Duration(seconds: 3),
      onTimeout: () {
        debugPrint('[Interceptor] waitUntilReadyToShow timeout');
      },
    );
  } catch (e) {
    debugPrint('[Interceptor] waitUntilReadyToShow error: $e');
    try {
      await windowManager.setSize(const Size(initialW, initialH));
      await windowManager.center();
      await windowManager.show();
      await windowManager.focus();
    } catch (_) {}
  }
}

class InterceptorApp extends StatelessWidget {
  const InterceptorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ThemeController(),
      child: Consumer<ThemeController>(
        builder: (context, themeController, _) {
          return MaterialApp(
            title: 'Interceptor',
            debugShowCheckedModeBanner: false,
            themeMode: themeController.themeMode,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}