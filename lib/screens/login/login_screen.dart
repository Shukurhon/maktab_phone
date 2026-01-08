// lib/screens/login/login_screen.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maktab_ilova/auth_controller.dart';
import 'package:maktab_ilova/services/storage_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final supabase = Supabase.instance.client;

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}
//salom
class _LoginScreenState extends State<LoginScreen> {
  final AuthController _authController = Get.find();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _rememberMe = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedCredentials() async {
    try {
      final username = await StorageService.getEmail();
      final password = await StorageService.getPassword();
      final rememberMe = await StorageService.getRememberMe();
      
      if (mounted) {
        setState(() {
          _usernameController.text = username;
          _passwordController.text = password;
          _rememberMe = rememberMe;
        });
      }
    } catch (e) {
      print('❌ Load credentials error: $e');
    }
  }

  Future<void> _saveCredentials() async {
    try {
      if (_rememberMe) {
        await StorageService.setEmail(_usernameController.text);
        await StorageService.setPassword(_passwordController.text);
        await StorageService.setRememberMe(true);
        print('✅ Credentials saved');
      } else {
        await StorageService.setEmail('');
        await StorageService.setPassword('');
        await StorageService.setRememberMe(false);
        print('✅ Credentials cleared');
      }
    } catch (e) {
      print('❌ Save credentials error: $e');
    }
  }

  Future<void> _login() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      _showError('Iltimos, barcha maydonlarni to\'ldiring');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      print('🔐 Login attempt: username=$username');
      
      // Users jadvalidan foydalanuvchini topish
      final userResponse = await supabase
          .from('users')
          .select('id, role, first_name, last_name, phone, username, password')
          .or('phone.eq.$username,username.eq.$username')
          .maybeSingle();

      if (userResponse == null) {
        throw Exception('Foydalanuvchi topilmadi');
      }

      print('✅ User found: ${userResponse['first_name']} ${userResponse['last_name']}');

      // Parolni tekshirish
      final storedPassword = userResponse['password'];
      if (storedPassword == null || storedPassword != password) {
        throw Exception('Parol noto\'g\'ri');
      }

      print('✅ Password correct');

      // Role ni tekshirish
      final role = userResponse['role'];
      final allowedRoles = ['teacher', 'director', 'owner', 'staff'];
      
      if (!allowedRoles.contains(role)) {
        throw Exception('Sizda tizimga kirish huquqi yo\'q');
      }

      print('✅ Role allowed: $role');

      // Agar teacher bo'lsa, staff jadvalidan ID ni olish
      String? staffId;
      if (role == 'teacher') {
        final staffResponse = await supabase
            .from('staff')
            .select('id')
            .eq('user_id', userResponse['id'])
            .maybeSingle();
        
        if (staffResponse != null) {
          staffId = staffResponse['id'];
          print('✅ Teacher staff_id: $staffId');
        } else {
          print('⚠️ Staff record not found for user');
        }
      }

      // Ma'lumotlarni saqlash
      await _saveCredentials();
      
      // AuthController orqali login qilish
      await _authController.login(
        userId: userResponse['id'],
        role: role,
        name: '${userResponse['first_name']} ${userResponse['last_name']}',
        staffId: staffId,
      );

      Get.snackbar(
        'Muvaffaqiyatli',
        'Xush kelibsiz, ${userResponse['first_name']}!',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );

    } catch (e) {
      print('❌ Login error: $e');
      
      String errorMessage;
      final errorStr = e.toString().toLowerCase();
      
      if (errorStr.contains('foydalanuvchi topilmadi') || errorStr.contains('null')) {
        errorMessage = 'Foydalanuvchi topilmadi';
      } else if (errorStr.contains('parol noto\'g\'ri')) {
        errorMessage = 'Parol noto\'g\'ri';
      } else if (errorStr.contains('tizimga kirish huquqi')) {
        errorMessage = 'Sizda tizimga kirish huquqi yo\'q';
      } else {
        errorMessage = 'Kirishda xatolik yuz berdi';
      }
      
      _showError(errorMessage);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showError(String message) {
    setState(() {
      _errorMessage = message;
    });
    
    Get.snackbar(
      'Xatolik',
      message,
      backgroundColor: Colors.red,
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.school_outlined, size: 80, color: Colors.blue),
                const SizedBox(height: 16),
                const Text(
                  'Maktab Ilova',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(height: 40),

                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: Colors.red, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                _buildInputField(
                  controller: _usernameController,
                  label: 'Telefon yoki username',
                  icon: Icons.person_outline,
                  keyboardType: TextInputType.text,
                  hintText: 'teacher yoki +998901234567',
                ),
                const SizedBox(height: 20),

                _buildInputField(
                  controller: _passwordController,
                  label: 'Parol',
                  icon: Icons.lock_outline,
                  isPassword: true,
                ),
                
                Row(
                  children: [
                    Checkbox(
                      value: _rememberMe,
                      activeColor: Colors.blue,
                      onChanged: (val) => setState(() => _rememberMe = val!),
                    ),
                    const Text(
                      'Ma\'lumotlarni eslab qolish',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                ElevatedButton(
                  onPressed: _isLoading ? null : _login,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading 
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Kirish',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                ),
                
                const SizedBox(height: 20),
                
                const Text(
                  'Test akkauntlar:',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const SizedBox(height: 8),
                const Text(
                  '• Username: teacher / Parol: 123456',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 10),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
    TextInputType? keyboardType,
    String? hintText,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: TextField(
        controller: controller,
        obscureText: isPassword && _obscurePassword,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.blue.shade300),
          hintText: hintText,
          hintStyle: TextStyle(color: Colors.blue.shade200, fontSize: 12),
          prefixIcon: Icon(icon, color: Colors.blue.shade400),
          suffixIcon: isPassword
              ? IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility : Icons.visibility_off,
                    color: Colors.blue.shade400,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }
}