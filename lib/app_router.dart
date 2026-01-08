// lib/app_router.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maktab_ilova/services/storage_service.dart';

// Screens
import 'screens/login/login_screen.dart';
import 'screens/teacher/teacher_dashboard.dart';
import 'screens/teacher/attendance_screen.dart';
import 'screens/teacher/student_profile_screen.dart';

class AppPages {
  static const String initial = '/';
  
  static final List<GetPage> routes = [
    // Root redirect
    GetPage(
      name: '/',
      page: () => const _SplashScreen(),
      middlewares: [AuthMiddleware()],
    ),
    
    // Login
    GetPage(
      name: '/login',
      page: () => const LoginScreen(),
      transition: Transition.fade,
    ),
    
    // Teacher Routes
    GetPage(
      name: '/teacher',
      page: () => const TeacherDashboard(),
      transition: Transition.fadeIn,
      middlewares: [AuthMiddleware()],
    ),
    
    GetPage(
      name: '/teacher/attendance/:sessionId/:classId',
      page: () {
        final params = Get.parameters;
        return AttendanceScreen(
          sessionId: params['sessionId']!,
          classId: params['classId']!,
        );
      },
      transition: Transition.rightToLeft,
      middlewares: [AuthMiddleware()],
    ),
    
    GetPage(
      name: '/teacher/student/:studentId',
      page: () {
        final params = Get.parameters;
        return StudentProfileScreen(
          studentId: params['studentId']!,
        );
      },
      transition: Transition.rightToLeft,
      middlewares: [AuthMiddleware()],
    ),
  ];
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}

class AuthMiddleware extends GetMiddleware {
  @override
  int? get priority => 1;

  @override
  Future<GetNavConfig?> redirectDelegate(GetNavConfig route) async {
    final isLoggedIn = await StorageService.isLoggedIn();
    final role = await StorageService.getUserRole();
    final currentRoute = route.location ?? '';

    print('🔍 Middleware: route=$currentRoute, isLoggedIn=$isLoggedIn, role=$role');

    // 1️⃣ Login qilinmagan -> Login screen
    if (!isLoggedIn && currentRoute != '/login') {
      print('❌ Not logged in, redirecting to /login');
      return GetNavConfig.fromRoute('/login');
    }

    // 2️⃣ Login qilingan + root yoki login da -> Dashboard
    if (isLoggedIn && (currentRoute == '/login' || currentRoute == '/')) {
      print('✅ Logged in, redirecting to /$role');
      return GetNavConfig.fromRoute('/$role');
    }

    // 3️⃣ Role check
    if (isLoggedIn) {
      if (currentRoute.startsWith('/teacher') && role != 'teacher') {
        print('⚠️ Wrong role, redirecting to /$role');
        return GetNavConfig.fromRoute('/$role');
      }
    }

    print('✅ Allowing navigation to $currentRoute');
    return null;
  }

  @override
  GetPage? onPageCalled(GetPage? page) {
    print('📄 Opening page: ${page?.name}');
    return super.onPageCalled(page);
  }
}