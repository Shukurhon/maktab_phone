// lib/services/storage_service.dart
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static SharedPreferences? _prefs;

  static Future<SharedPreferences> getPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  // ============ USER INFO ============
  
  static Future<String> getUserId() async {
    final prefs = await getPrefs();
    return prefs.getString('user_id') ?? '';
  }

  static Future<void> setUserId(String value) async {
    final prefs = await getPrefs();
    await prefs.setString('user_id', value);
    print('💾 Saved user_id: $value');
  }

  static Future<String> getUserRole() async {
    final prefs = await getPrefs();
    return prefs.getString('user_role') ?? '';
  }

  static Future<void> setUserRole(String value) async {
    final prefs = await getPrefs();
    await prefs.setString('user_role', value);
    print('💾 Saved user_role: $value');
  }

  static Future<String> getUserName() async {
    final prefs = await getPrefs();
    return prefs.getString('user_name') ?? '';
  }

  static Future<void> setUserName(String value) async {
    final prefs = await getPrefs();
    await prefs.setString('user_name', value);
    print('💾 Saved user_name: $value');
  }

  static Future<String> getTeacherId() async {
    final prefs = await getPrefs();
    final id = prefs.getString('teacher_id') ?? '';
    print('📖 Read teacher_id: $id');
    return id;
  }

  static Future<void> setTeacherId(String value) async {
    final prefs = await getPrefs();
    await prefs.setString('teacher_id', value);
    print('💾 Saved teacher_id: $value');
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await getPrefs();
    return prefs.getBool('is_logged_in') ?? false;
  }

  static Future<void> setLoggedIn(bool value) async {
    final prefs = await getPrefs();
    await prefs.setBool('is_logged_in', value);
    print('💾 Saved is_logged_in: $value');
  }

  // ============ CREDENTIALS ============
  
  static Future<String> getEmail() async {
    final prefs = await getPrefs();
    return prefs.getString('username') ?? '';
  }

  static Future<void> setEmail(String value) async {
    final prefs = await getPrefs();
    await prefs.setString('username', value);
  }

  static Future<String> getPassword() async {
    final prefs = await getPrefs();
    return prefs.getString('password') ?? '';
  }

  static Future<void> setPassword(String value) async {
    final prefs = await getPrefs();
    await prefs.setString('password', value);
  }

  static Future<bool> getRememberMe() async {
    final prefs = await getPrefs();
    return prefs.getBool('rememberMe') ?? false;
  }

  static Future<void> setRememberMe(bool value) async {
    final prefs = await getPrefs();
    await prefs.setBool('rememberMe', value);
  }

  // ============ MAIN FUNCTIONS ============
  
  static Future<void> saveLoginData({
    required String userId,
    required String role,
    required String name,
    String? teacherId,
  }) async {
    print('💾 Saving login data: userId=$userId, role=$role, teacherId=$teacherId');
    
    await setUserId(userId);
    await setUserRole(role);
    await setUserName(name);
    await setLoggedIn(true);
    
    if (teacherId != null && teacherId.isNotEmpty) {
      await setTeacherId(teacherId);
    }
    
    print('✅ Login data saved successfully');
  }

  static Future<void> clearAll() async {
    final prefs = await getPrefs();
    await prefs.clear();
    print('🗑️ All data cleared');
  }
}