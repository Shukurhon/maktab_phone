// lib/main.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maktab_ilova/auth_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Controllers

// Routes
import 'app_router.dart';

// Services
import 'services/auto_lesson_completer_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Supabase initialization
  await Supabase.initialize(
    url: 'https://bekibkfswdljsxwvcldg.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJla2lia2Zzd2RsanN4d3ZjbGRnIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjQxMzM0MjksImV4cCI6MjA3OTcwOTQyOX0.LY4Yq5109c1eWSGIuKOafgljR5aDlpQ7Ac1zI0Q4n04',
  );

  print('✅ Supabase initialized');

  // Avtomatik dars tugatish xizmatini boshlash
  AutoLessonCompleterService.startMonitoring();
  print('✅ Auto lesson completer service started');

  runApp(
    ProviderScope(
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Maktab Ilova',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.grey[50],
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 0,
        ),
      ),
      initialRoute: AppPages.initial,
      getPages: AppPages.routes,
      initialBinding: AppBindings(),
      locale: const Locale('uz', 'UZ'),
      fallbackLocale: const Locale('en', 'US'),
    );
  }
}

class AppBindings extends Bindings {
  @override
  void dependencies() {
    print('🔧 Initializing global controllers...');
    Get.put(AuthController(), permanent: true);
    print('✅ Global controllers initialized');
  }
}