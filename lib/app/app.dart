import 'package:flutter/material.dart';

import 'router.dart';

class DhinadtsApp extends StatelessWidget {
  const DhinadtsApp({super.key});

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF182A2A);
    return MaterialApp.router(
      title: 'DHINADTS AI Call Assistant',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF4F6F1),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFB6402D),
          surface: const Color(0xFFF4F6F1),
          onSurface: ink,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF4F6F1),
          foregroundColor: ink,
          surfaceTintColor: Colors.transparent,
        ),
        textTheme: const TextTheme(
          headlineMedium: TextStyle(
            color: ink,
            fontFamily: 'serif',
            fontWeight: FontWeight.w700,
            height: 1.05,
          ),
          titleLarge: TextStyle(color: ink, fontWeight: FontWeight.w700),
          titleMedium: TextStyle(color: ink, fontWeight: FontWeight.w600),
          bodyLarge: TextStyle(color: ink, height: 1.4),
          bodyMedium: TextStyle(color: Color(0xFF52615D), height: 1.4),
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Color(0xFFF4F6F1),
          indicatorColor: Color(0xFFE7D9D1),
          labelTextStyle: WidgetStatePropertyAll(
            TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      routerConfig: appRouter,
    );
  }
}
