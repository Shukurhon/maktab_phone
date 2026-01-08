// lib/screens/teacher/teacher_controller.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maktab_ilova/auth_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

final supabase = Supabase.instance.client;

class TeacherController extends GetxController {
  static TeacherController get to => Get.find();
  
  final AuthController _authController = Get.find();
  
  var currentTeacherId = ''.obs;
  var todayLessons = <Map<String, dynamic>>[].obs;
  var teacherProfile = <String, dynamic>{}.obs;
  var teacherAttendanceRecords = <Map<String, dynamic>>[].obs;
  var isLoading = false.obs;
  var lessonStatusMap = <String, LessonStatus>{}.obs;
  
  @override
  void onInit() {
    super.onInit();
    loadTeacherId();
  }
  
  Future<void> loadTeacherId() async {
    final teacherId = _authController.teacherId.value;
    
    if (teacherId.isEmpty) {
      print('❌ Teacher ID topilmadi!');
      Get.snackbar('Xatolik', 'Teacher ID topilmadi. Qayta login qiling.');
      return;
    }
    
    currentTeacherId.value = teacherId;
    print('✅ Teacher ID loaded: $teacherId');
    
    await fetchAllData();
  }
  
  Future<void> fetchAllData() async {
    await Future.wait([
      fetchTodaySchedule(),
      fetchTeacherProfile(),
    ]);
  }
  
  Future<void> fetchTodaySchedule() async {
    if (currentTeacherId.isEmpty) return;
    
    isLoading.value = true;
    try {
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      print('📅 Fetching schedule for: $today, teacher: ${currentTeacherId.value}');
      
      final response = await supabase
          .from('schedule_sessions')
          .select('''
            id,
            teacher_id,
            class_id,
            subject_id,
            room_id,
            session_date,
            start_time,
            end_time,
            classes!inner(id, name, room_id),
            subjects(name),
            rooms(name)
          ''')
          .eq('teacher_id', currentTeacherId.value)
          .eq('session_date', today)
          .order('start_time');
      
      todayLessons.value = List<Map<String, dynamic>>.from(response);
      print('✅ Loaded ${todayLessons.length} lessons');
      
      // Har bir dars uchun statusni tekshirish
      for (var lesson in todayLessons) {
        await _checkLessonStatus(lesson['id']);
      }
    } catch (e) {
      print('❌ Fetch schedule error: $e');
      Get.snackbar('Xatolik', 'Darslar yuklanmadi: $e');
    } finally {
      isLoading.value = false;
    }
  }
  
  Future<void> fetchTeacherProfile() async {
    if (currentTeacherId.isEmpty) return;
    
    try {
      print('👤 Fetching teacher profile: ${currentTeacherId.value}');
      
      final response = await supabase
          .from('staff')
          .select('''
            *,
            branches(name),
            rooms(name)
          ''')
          .eq('id', currentTeacherId.value)
          .single();
      
      teacherProfile.value = response;
      print('✅ Profile loaded: ${response['first_name']} ${response['last_name']}');
    } catch (e) {
      print('❌ Fetch profile error: $e');
      Get.snackbar('Xatolik', 'Profil yuklanmadi: $e');
    }
  }
  
  Future<void> _checkLessonStatus(String sessionId) async {
    try {
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      
      final response = await supabase
          .from('teacher_schedule_attendance')
          .select()
          .eq('schedule_session_id', sessionId)
          .eq('attendance_date', today)
          .maybeSingle();
      
      if (response != null) {
        lessonStatusMap[sessionId] = LessonStatus(
          isStarted: response['actual_start_time'] != null,
          isCompleted: response['lesson_completed'] == true,
          attendanceId: response['id'],
          startTime: response['actual_start_time'] != null 
              ? _parseTimeString(response['actual_start_time']) 
              : null,
          isLate: response['is_late'] == true,
        );
      } else {
        lessonStatusMap[sessionId] = LessonStatus();
      }
    } catch (e) {
      print('❌ Status check error: $e');
    }
  }
  
  Future<bool> startLesson(String sessionId, TimeOfDay scheduledStart) async {
    try {
      final now = DateTime.now();
      final currentTime = TimeOfDay.fromDateTime(now);
      
      // Vaqtni minutlarga aylantirish
      final currentMinutes = currentTime.hour * 60 + currentTime.minute;
      final scheduledMinutes = scheduledStart.hour * 60 + scheduledStart.minute;
      final differenceMinutes = currentMinutes - scheduledMinutes;
      
      print('⏰ Start lesson attempt:');
      print('   Current time: ${currentTime.hour}:${currentTime.minute}');
      print('   Scheduled time: ${scheduledStart.hour}:${scheduledStart.minute}');
      print('   Difference: $differenceMinutes minutes');
      
      // ❌ 10 daqiqadan ko'p kechikkan bo'lsa
      if (differenceMinutes > 10) {
        Get.snackbar(
          'Kech qoldingiz',
          '10 daqiqadan ko\'p kechikdingiz! Darsni boshlab bo\'lmaydi.',
          backgroundColor: Colors.red,
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
        return false;
      }
      
      // ❌ Dars vaqtidan oldin boshlashga urinish
      if (differenceMinutes < -5) {
        Get.snackbar(
          'Erta',
          'Dars hali boshlanmadi. 5 daqiqa oldin boshla olasiz.',
          backgroundColor: Colors.orange,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );
        return false;
      }
      
      final today = DateFormat('yyyy-MM-dd').format(now);
      final currentTimeStr = DateFormat('HH:mm:ss').format(now);
      final isLate = differenceMinutes > 5;
      
      final response = await supabase
          .from('teacher_schedule_attendance')
          .insert({
            'schedule_session_id': sessionId,
            'teacher_id': currentTeacherId.value,
            'attendance_date': today,
            'actual_start_time': currentTimeStr,
            'is_present': true,
            'is_late': isLate,
            'is_substitute': false,
          })
          .select()
          .single();
      
      lessonStatusMap[sessionId] = LessonStatus(
        isStarted: true,
        attendanceId: response['id'],
        startTime: now,
        isLate: isLate,
      );
      
      Get.snackbar(
        'Muvaffaqiyatli',
        isLate ? 'Dars boshlandi (Kechikdingiz)' : 'Dars boshlandi',
        backgroundColor: isLate ? Colors.orange : Colors.green,
        colorText: Colors.white,
        duration: const Duration(seconds: 2),
      );
      
      return true;
    } catch (e) {
      print('❌ Start lesson error: $e');
      Get.snackbar('Xatolik', 'Darsni boshlashda xatolik: $e');
      return false;
    }
  }
  
  Future<void> endLesson(String sessionId) async {
    final status = lessonStatusMap[sessionId];
    if (status?.attendanceId == null) return;
    
    try {
      final now = DateTime.now();
      final endTimeStr = DateFormat('HH:mm:ss').format(now);
      
      await supabase
          .from('teacher_schedule_attendance')
          .update({
            'actual_end_time': endTimeStr,
            'lesson_completed': true,
          })
          .eq('id', status!.attendanceId!);
      
      lessonStatusMap[sessionId] = status.copyWith(isCompleted: true);
      
      Get.snackbar(
        'Muvaffaqiyatli',
        'Dars tugallandi',
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      print('❌ End lesson error: $e');
      Get.snackbar('Xatolik', 'Darsni tugatishda xatolik: $e');
    }
  }
  
  DateTime? _parseTimeString(String timeStr) {
    try {
      final parts = timeStr.split(':');
      final now = DateTime.now();
      return DateTime(
        now.year,
        now.month,
        now.day,
        int.parse(parts[0]),
        int.parse(parts[1]),
        parts.length > 2 ? int.parse(parts[2].split('.')[0]) : 0,
      );
    } catch (e) {
      print('❌ Parse time error: $e');
      return null;
    }
  }
  
  LessonStatus? getLessonStatus(String sessionId) {
    return lessonStatusMap[sessionId];
  }
  
  void refreshData() {
    fetchAllData();
  }
}

class LessonStatus {
  final bool isStarted;
  final bool isCompleted;
  final String? attendanceId;
  final DateTime? startTime;
  final bool isLate;
  
  LessonStatus({
    this.isStarted = false,
    this.isCompleted = false,
    this.attendanceId,
    this.startTime,
    this.isLate = false,
  });
  
  LessonStatus copyWith({
    bool? isStarted,
    bool? isCompleted,
    String? attendanceId,
    DateTime? startTime,
    bool? isLate,
  }) {
    return LessonStatus(
      isStarted: isStarted ?? this.isStarted,
      isCompleted: isCompleted ?? this.isCompleted,
      attendanceId: attendanceId ?? this.attendanceId,
      startTime: startTime ?? this.startTime,
      isLate: isLate ?? this.isLate,
    );
  }
}