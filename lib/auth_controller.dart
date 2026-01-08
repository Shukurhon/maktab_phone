// lib/controllers/auth_controller.dart
import 'package:get/get.dart';
import 'package:maktab_ilova/services/storage_service.dart';

class AuthController extends GetxController {
  static AuthController get to => Get.find();
  
  var isLoggedIn = false.obs;
  var userRole = ''.obs;
  var userId = ''.obs;
  var userName = ''.obs;
  var teacherId = ''.obs;
  var isLoading = false.obs;
  
  @override
  void onInit() {
    super.onInit();
    checkLoginStatus();
  }
  
  Future<void> checkLoginStatus() async {
    try {
      isLoading.value = true;
      
      isLoggedIn.value = await StorageService.isLoggedIn();
      userId.value = await StorageService.getUserId();
      userRole.value = await StorageService.getUserRole();
      userName.value = await StorageService.getUserName();
      teacherId.value = await StorageService.getTeacherId();
      
      print('✅ Login status: isLoggedIn=${isLoggedIn.value}, role=${userRole.value}, teacherId=${teacherId.value}');
    } catch (e) {
      print('❌ Error checking login status: $e');
    } finally {
      isLoading.value = false;
    }
  }
  
  Future<void> login({
    required String userId,
    required String role,
    required String name,
    String? staffId,
  }) async {
    try {
      print('🔐 Logging in: userId=$userId, role=$role, staffId=$staffId');
      
      // Storage ga saqlash
      await StorageService.saveLoginData(
        userId: userId,
        role: role,
        name: name,
        teacherId: staffId,
      );
      
      // State yangilash
      isLoggedIn.value = true;
      userRole.value = role;
      this.userId.value = userId;
      userName.value = name;
      if (staffId != null) teacherId.value = staffId;
      
      print('✅ Login successful, teacherId saved: ${teacherId.value}');
      
      // Navigate
      await Future.delayed(const Duration(milliseconds: 100));
      Get.offAllNamed('/$role');
    } catch (e) {
      print('❌ Login error: $e');
      rethrow;
    }
  }
  
  Future<void> logout() async {
    try {
      print('🚪 Logging out...');
      
      await StorageService.clearAll();
      
      isLoggedIn.value = false;
      userRole.value = '';
      userId.value = '';
      userName.value = '';
      teacherId.value = '';
      
      Get.offAllNamed('/login');
      
      print('✅ Logout successful');
    } catch (e) {
      print('❌ Logout error: $e');
    }
  }
}