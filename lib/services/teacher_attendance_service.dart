// lib/services/teacher_attendance_service.dart
// Bu fayl teacher_dashboard.dart bilan birgalikda ishlaydi

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

final supabase = Supabase.instance.client;

class TeacherAttendanceService {
  /// O'qituvchining dars tugaganda avtomatik davomat yozuvini tugatish
  /// Bu funksiya dars vaqti tugaganda avtomatik chaqiriladi
  static Future<void> autoCompleteLesson(String sessionId) async {
    try {
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      
      // Darsning teacher_schedule_attendance yozuvini topish
      final attendanceRecord = await supabase
          .from('teacher_schedule_attendance')
          .select()
          .eq('schedule_session_id', sessionId)
          .eq('attendance_date', today)
          .maybeSingle();

      if (attendanceRecord == null) {
        debugPrint('❌ Dars boshlanmagan, avtomatik tugatib bo\'lmaydi');
        return;
      }

      // Agar allaqachon tugagan bo'lsa
      if (attendanceRecord['lesson_completed'] == true) {
        debugPrint('✅ Dars allaqachon tugagan');
        return;
      }

      // Darsni avtomatik tugatish
      await supabase
          .from('teacher_schedule_attendance')
          .update({
            'actual_end_time': DateFormat('HH:mm:ss').format(DateTime.now()),
            'lesson_completed': true,
          })
          .eq('id', attendanceRecord['id']);

      debugPrint('✅ Dars avtomatik tugatildi');
    } catch (e) {
      debugPrint('❌ Auto complete error: $e');
    }
  }

  /// O'qituvchining oylik davomat hisobini hisoblash
  /// Bu funksiya oylik maosh hisoblashda ishlatiladi (soatlik maosh oluvchilar uchun)
  static Future<Map<String, dynamic>> calculateMonthlyAttendance({
    required String teacherId,
    required int month,
    required int year,
  }) async {
    try {
      final startDate = DateTime(year, month, 1);
      final endDate = DateTime(year, month + 1, 0);
      
      final startDateStr = DateFormat('yyyy-MM-dd').format(startDate);
      final endDateStr = DateFormat('yyyy-MM-dd').format(endDate);

      // Barcha darslarni olish
      final attendanceRecords = await supabase
          .from('teacher_schedule_attendance')
          .select('''
            *,
            schedule_sessions!inner(
              start_time,
              end_time
            )
          ''')
          .eq('teacher_id', teacherId)
          .gte('attendance_date', startDateStr)
          .lte('attendance_date', endDateStr)
          .eq('is_present', true);

      double totalHours = 0;
      int completedLessons = 0;
      int lateLessons = 0;

      for (var record in attendanceRecords) {
        if (record['actual_start_time'] != null && record['actual_end_time'] != null) {
          // Dars davomiyligini hisoblash
          final startTime = _parseTime(record['actual_start_time']);
          final endTime = _parseTime(record['actual_end_time']);
          
          final duration = endTime.difference(startTime).inMinutes / 60;
          totalHours += duration;
          
          completedLessons++;

          // Kechikish tekshirish
          final scheduledStart = _parseTime(record['schedule_sessions']['start_time']);
          final actualStart = _parseTime(record['actual_start_time']);
          
          if (actualStart.isAfter(scheduledStart.add(const Duration(minutes: 10)))) {
            lateLessons++;
          }
        }
      }

      return {
        'total_hours': totalHours,
        'completed_lessons': completedLessons,
        'late_lessons': lateLessons,
        'attendance_percentage': completedLessons > 0 
            ? ((completedLessons - lateLessons) / completedLessons * 100).toStringAsFixed(1)
            : '0',
      };
    } catch (e) {
      debugPrint('❌ Calculate attendance error: $e');
      return {
        'total_hours': 0,
        'completed_lessons': 0,
        'late_lessons': 0,
        'attendance_percentage': '0',
      };
    }
  }

  /// O'qituvchining kunlik davomat hisoboti
  static Future<Map<String, dynamic>> getDailyReport({
    required String teacherId,
    required DateTime date,
  }) async {
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(date);

      final records = await supabase
          .from('teacher_schedule_attendance')
          .select('''
            *,
            schedule_sessions(
              start_time,
              end_time,
              classes(name),
              subjects(name)
            )
          ''')
          .eq('teacher_id', teacherId)
          .eq('attendance_date', dateStr);

      int totalLessons = records.length;
      int completedLessons = records.where((r) => r['lesson_completed'] == true).length;
      int onTimeLessons = 0;
      double totalHours = 0;

      for (var record in records) {
        if (record['actual_start_time'] != null && record['actual_end_time'] != null) {
          final start = _parseTime(record['actual_start_time']);
          final end = _parseTime(record['actual_end_time']);
          totalHours += end.difference(start).inMinutes / 60;

          final scheduledStart = _parseTime(record['schedule_sessions']['start_time']);
          final actualStart = _parseTime(record['actual_start_time']);
          
          if (actualStart.isBefore(scheduledStart.add(const Duration(minutes: 10)))) {
            onTimeLessons++;
          }
        }
      }

      return {
        'total_lessons': totalLessons,
        'completed_lessons': completedLessons,
        'on_time_lessons': onTimeLessons,
        'total_hours': totalHours.toStringAsFixed(1),
        'lessons': records,
      };
    } catch (e) {
      debugPrint('❌ Daily report error: $e');
      return {
        'total_lessons': 0,
        'completed_lessons': 0,
        'on_time_lessons': 0,
        'total_hours': '0',
        'lessons': [],
      };
    }
  }

  // Helper function
  static DateTime _parseTime(String time) {
    final parts = time.split(':');
    final now = DateTime.now();
    return DateTime(
      now.year,
      now.month,
      now.day,
      int.parse(parts[0]),
      int.parse(parts[1]),
      parts.length > 2 ? int.parse(parts[2].split('.')[0]) : 0,
    );
  }

  /// Oylik maosh hisoblash (soatlik maosh uchun)
  static Future<double> calculateSalary({
    required String teacherId,
    required int month,
    required int year,
  }) async {
    try {
      // O'qituvchi ma'lumotlarini olish
      final teacherData = await supabase
          .from('staff')
          .select('salary_type, hourly_rate, base_salary')
          .eq('id', teacherId)
          .single();

      if (teacherData['salary_type'] != 'hourly') {
        // Oylik maosh bo'lsa, shunchaki base_salary qaytarish
        return (teacherData['base_salary'] ?? 0).toDouble();
      }

      // Soatlik maosh bo'lsa, haqiqiy ishlagan soatlarni hisoblash
      final attendance = await calculateMonthlyAttendance(
        teacherId: teacherId,
        month: month,
        year: year,
      );

      final hourlyRate = (teacherData['hourly_rate'] ?? 0).toDouble();
      final totalHours = attendance['total_hours'] as double;

      return hourlyRate * totalHours;
    } catch (e) {
      debugPrint('❌ Calculate salary error: $e');
      return 0;
    }
  }
}

// AVTOMATIK DARS TUGATISH UCHUN BACKGROUND SERVICE
// Bu funksiya main.dart dan chaqirilishi kerak

class AutoLessonCompleter {
  static void startMonitoring() {
    // Har 1 daqiqada tekshirish
    Stream.periodic(const Duration(minutes: 1)).listen((_) async {
      await _checkAndCompleteLessons();
    });
  }

  static Future<void> _checkAndCompleteLessons() async {
    try {
      final now = DateTime.now();
      final currentTime = TimeOfDay.fromDateTime(now);
      final today = DateFormat('yyyy-MM-dd').format(now);

      // Bugungi tugagan darslarni topish
      final sessions = await supabase
          .from('schedule_sessions')
          .select()
          .eq('session_date', today);

      for (var session in sessions) {
        final endTime = _parseTimeOfDay(session['end_time']);
        
        // Agar dars tugagan bo'lsa (5 daqiqa o'tgan bo'lsa)
        if (_isAfter(currentTime, endTime, minutes: 5)) {
          await TeacherAttendanceService.autoCompleteLesson(session['id']);
        }
      }
    } catch (e) {
      debugPrint('❌ Auto complete monitoring error: $e');
    }
  }

  static TimeOfDay _parseTimeOfDay(String time) {
    final parts = time.split(':');
    return TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );
  }

  static bool _isAfter(TimeOfDay current, TimeOfDay target, {int minutes = 0}) {
    final currentMinutes = current.hour * 60 + current.minute;
    final targetMinutes = target.hour * 60 + target.minute + minutes;
    return currentMinutes >= targetMinutes;
  }
}