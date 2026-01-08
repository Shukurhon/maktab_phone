import 'package:get/get.dart';
import 'package:maktab_ilova/auth_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final supabase = Supabase.instance.client;

class ProfileController extends GetxController {
  static ProfileController get to => Get.find();
  
  final AuthController _authController = Get.find();
  
  // Profile ma'lumotlari
  var isLoading = false.obs;
  var teacherData = <String, dynamic>{}.obs;
  
  @override
  void onInit() {
    super.onInit();
    fetchTeacherProfile();
  }
  
  Future<void> fetchTeacherProfile() async {
    try {
      isLoading.value = true;
      
      final teacherId = _authController.teacherId.value;
      final userId = _authController.userId.value;
      
      if (teacherId.isEmpty && userId.isEmpty) {
        Get.snackbar('Xatolik', 'Foydalanuvchi ma\'lumotlari topilmadi');
        return;
      }
      
      // Staff jadvalidan ma'lumotlarni olish
      final response = await supabase
          .from('staff')
          .select('''
            *,
            branches(name),
            rooms(name),
            users(first_name, last_name, email, phone)
          ''')
          .eq(teacherId.isNotEmpty ? 'id' : 'user_id', 
               teacherId.isNotEmpty ? teacherId : userId)
          .single();
      
      teacherData.value = response;
    } catch (e) {
      Get.snackbar('Xatolik', 'Profil ma\'lumotlari yuklanmadi: $e');
    } finally {
      isLoading.value = false;
    }
  }
  
  Future<void> logout() async {
    await _authController.logout();
  }
  
  // Qo'shimcha ma'lumotlar
  String get fullName {
    final user = teacherData['users'];
    if (user != null) {
      return '${user['first_name']} ${user['last_name']}';
    }
    return teacherData['first_name'] != null 
        ? '${teacherData['first_name']} ${teacherData['last_name']}'
        : 'Ism Familiya';
  }
  
  String get position => teacherData['position'] ?? 'O\'qituvchi';
  String get phone => teacherData['users']?['phone'] ?? teacherData['phone'] ?? 'Telefon ko\'rsatilmagan';
  String get email => teacherData['users']?['email'] ?? 'Email ko\'rsatilmagan';
  String get branch => teacherData['branches']?['name'] ?? 'Filial ko\'rsatilmagan';
  String get room => teacherData['rooms']?['name'] ?? 'Xona ko\'rsatilmagan';
  String get address => teacherData['address'] ?? 'Manzil ko\'rsatilmagan';
  String get birthDate => teacherData['birth_date'] ?? 'Tug\'ilgan sana ko\'rsatilmagan';
  String get salary => '${teacherData['base_salary'] ?? 0} so\'m';
  
  String getSalaryType(String? type) {
    switch (type) {
      case 'monthly': return 'Oylik';
      case 'hourly': return 'Soatlik';
      case 'daily': return 'Kunlik';
      default: return 'Ko\'rsatilmagan';
    }
  }
}