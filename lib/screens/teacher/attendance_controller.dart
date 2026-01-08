// lib/screens/teacher/attendance_controller.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maktab_ilova/auth_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

final supabase = Supabase.instance.client;

class AttendanceController extends GetxController {
  static AttendanceController get to => Get.find();
  
  final AuthController _authController = Get.find();
  
  var isLoading = false.obs;
  var isSaving = false.obs;
  var students = <Map<String, dynamic>>[].obs;
  var existingAttendance = <String, Map<String, dynamic>>{}.obs;
  var selectedStatuses = <String, String>{}.obs;
  
  String? sessionId;
  String? classId;
  
  var presentCount = 0.obs;
  var absentCount = 0.obs;
  var lateCount = 0.obs;
  var totalCount = 0.obs;
  
  @override
  void onInit() {
    super.onInit();
    
    final params = Get.parameters;
    sessionId = params['sessionId'];
    classId = params['classId'];
    
    print('📋 Attendance: sessionId=$sessionId, classId=$classId');
    
    if (sessionId != null && classId != null) {
      fetchData();
    } else {
      Get.snackbar('Xatolik', 'Session ID yoki Class ID topilmadi');
      Get.back();
    }
  }
  
  Future<void> fetchData() async {
    try {
      isLoading.value = true;
      await fetchStudents();
      await fetchTodayAttendance();
      calculateStatistics();
    } catch (e) {
      print('❌ Fetch data error: $e');
      Get.snackbar('Xatolik', 'Ma\'lumotlar yuklanmadi: $e');
    } finally {
      isLoading.value = false;
    }
  }
  
  Future<void> fetchStudents() async {
    if (classId == null) return;
    
    try {
      print('👥 Fetching students for class: $classId');
      
      final response = await supabase
          .from('students')
          .select('''
            id,
            first_name,
            last_name,
            photo_url,
            phone,
            parent_phone,
            parent_first_name,
            parent_last_name,
            balance,
            enrollments!inner(
              id,
              class_id,
              is_active
            )
          ''')
          .eq('enrollments.class_id', classId!)
          .eq('enrollments.is_active', true)
          .eq('status', 'active')
          .order('last_name');
      
      students.value = List<Map<String, dynamic>>.from(response);
      totalCount.value = students.length;
      
      print('✅ Loaded ${students.length} students');
    } catch (e) {
      print('❌ Fetch students error: $e');
      throw Exception('O\'quvchilar yuklanmadi: $e');
    }
  }
  
  Future<void> fetchTodayAttendance() async {
    if (classId == null || sessionId == null) return;
    
    try {
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      
      print('📅 Fetching attendance: date=$today, session=$sessionId, class=$classId');
      
      final response = await supabase
          .from('attendance_students')
          .select()
          .eq('class_id', classId!)
          .eq('session_id', sessionId!)
          .eq('attendance_date', today);
      
      final Map<String, Map<String, dynamic>> attendanceMap = {};
      for (var item in response) {
        attendanceMap[item['student_id']] = item;
      }
      existingAttendance.value = attendanceMap;
      
      print('✅ Loaded ${attendanceMap.length} attendance records');
    } catch (e) {
      print('❌ Fetch attendance error: $e');
      throw Exception('Davomat yuklanmadi: $e');
    }
  }
  
  void setStatus(String studentId, String status) {
    selectedStatuses[studentId] = status;
    calculateStatistics();
  }
  
  void calculateStatistics() {
    int present = 0, absent = 0, late = 0;
    
    for (var student in students) {
      final studentId = student['id'];
      final status = selectedStatuses[studentId] ?? 
                     existingAttendance[studentId]?['status'];
      
      if (status == 'present') present++;
      if (status == 'absent') absent++;
      if (status == 'late') late++;
    }
    
    presentCount.value = present;
    absentCount.value = absent;
    lateCount.value = late;
  }
  
  Future<bool> saveAttendance() async {
    if (selectedStatuses.isEmpty) {
      Get.snackbar('Diqqat', 'Hech qanday o\'zgartirish kiritilmagan');
      return false;
    }
    
    try {
      isSaving.value = true;
      
      final now = DateTime.now();
      final today = DateFormat('yyyy-MM-dd').format(now);
      final currentTime = DateFormat('HH:mm:ss').format(now);
      final teacherId = _authController.teacherId.value;
      
      // Branch ID ni olish (class orqali)
      final classData = await supabase
          .from('classes')
          .select('branch_id')
          .eq('id', classId!)
          .single();
      
      final branchId = classData['branch_id'];
      
      print('💾 Saving attendance: ${selectedStatuses.length} records');
      
      final List<Map<String, dynamic>> records = [];
      
      for (var entry in selectedStatuses.entries) {
        records.add({
          'student_id': entry.key,
          'class_id': classId,
          'session_id': sessionId,
          'branch_id': branchId,
          'attendance_date': today,
          'status': entry.value,
          'arrival_time': entry.value == 'present' || entry.value == 'late' 
              ? currentTime 
              : null,
          'marked_by': _authController.userId.value,
          'marked_at': now.toIso8601String(),
        });
      }
      
      // Upsert qilish
      await supabase.from('attendance_students').upsert(
        records,
        onConflict: 'student_id,class_id,attendance_date,session_id',
      );
      
      print('✅ Attendance saved successfully');
      
      await fetchTodayAttendance();
      selectedStatuses.clear();
      
      Get.snackbar(
        'Muvaffaqiyatli',
        'Davomat saqlandi',
        backgroundColor: Colors.green,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
      
      return true;
    } catch (e) {
      print('❌ Save attendance error: $e');
      Get.snackbar('Xatolik', 'Davomat saqlanmadi: $e');
      return false;
    } finally {
      isSaving.value = false;
    }
  }
  
  Future<void> makePhoneCall(String phoneNumber) async {
    final uri = Uri.parse('tel:$phoneNumber');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      Get.snackbar('Xatolik', 'Telefon qo\'ng\'irog\'i amalga oshirilmadi');
    }
  }
  
  Future<void> sendDebtSMS(String phoneNumber, Map<String, dynamic> student) async {
    final debt = (student['balance'] ?? 0).abs();
    final name = '${student['first_name']} ${student['last_name']}';
    
    final message = Uri.encodeComponent(
      'Hurmatli ota-ona! ${name}ning ${NumberFormat('#,###').format(debt)} so\'m qarzi bor. '
      'Iltimos, to\'lovni amalga oshiring. Rahmat!',
    );
    
    final uri = Uri.parse('sms:$phoneNumber?body=$message');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      Get.snackbar('Xatolik', 'SMS yuborilmadi');
    }
  }
  
  void refreshData() {
    selectedStatuses.clear();
    fetchData();
  }
  
  String? getStudentStatus(String studentId) {
    return selectedStatuses[studentId] ?? 
           existingAttendance[studentId]?['status'];
  }
  
  bool hasDebt(Map<String, dynamic> student) {
    return (student['balance'] ?? 0) < 0;
  }
}