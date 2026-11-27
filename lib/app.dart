import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/routes/app_router.dart';
import 'core/theme/app_theme.dart';

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Access the go_router instance from Riverpod provider
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'AI Rock Paper Scissors',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightThemeData,
      darkTheme: AppTheme.darkThemeData,
      themeMode: ThemeMode.system, // Supports both dark and light modes
      routerConfig: router,
    );
  }
}
