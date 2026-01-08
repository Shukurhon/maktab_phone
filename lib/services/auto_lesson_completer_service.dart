// lib/services/auto_lesson_completer_service.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'dart:async';

final supabase = Supabase.instance.client;

class AutoLessonCompleterService {
  static Timer? _timer;
  
  static void startMonitoring() {
    // Har 1 daqiqada tekshirish
    _timer = Timer.periodic(const Duration(minutes: 1), (_) async {
      await _checkAndCompleteLessons();
    });
    
    print('✅ Auto lesson completer started');
  }
  
  static void stopMonitoring() {
    _timer?.cancel();
    print('⏹️ Auto lesson completer stopped');
  }
  
  static Future<void> _checkAndCompleteLessons() async {
    try {
      final now = DateTime.now();
      final currentTime = TimeOfDay.fromDateTime(now);
      final today = DateFormat('yyyy-MM-dd').format(now);
      
      print('🔍 Checking lessons to auto-complete at ${currentTime.hour}:${currentTime.minute}');
      
      // Bugungi barcha darslarni olish
      final sessions = await supabase
          .from('schedule_sessions')
          .select('id, end_time')
          .eq('session_date', today);
      
      int completedCount = 0;
      
      for (var session in sessions) {
        final sessionId = session['id'];
        final endTimeStr = session['end_time'] as String;
        final endTime = _parseTimeOfDay(endTimeStr);
        
        // Agar dars tugagan bo'lsa (5 daqiqa o'tgan bo'lsa)
        if (_isAfter(currentTime, endTime, minutes: 5)) {
          final completed = await _autoCompleteLesson(sessionId);
          if (completed) completedCount++;
        }
      }
      
      if (completedCount > 0) {
        print('✅ Auto-completed $completedCount lessons');
      }
    } catch (e) {
      print('❌ Auto complete monitoring error: $e');
    }
  }
  
  static Future<bool> _autoCompleteLesson(String sessionId) async {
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
        // Dars boshlanmagan
        return false;
      }

      // Agar allaqachon tugagan bo'lsa
      if (attendanceRecord['lesson_completed'] == true) {
        return false;
      }

      // Darsni avtomatik tugatish
      await supabase
          .from('teacher_schedule_attendance')
          .update({
            'actual_end_time': DateFormat('HH:mm:ss').format(DateTime.now()),
            'lesson_completed': true,
          })
          .eq('id', attendanceRecord['id']);

      print('✅ Lesson $sessionId auto-completed');
      return true;
    } catch (e) {
      print('❌ Auto complete lesson error: $e');
      return false;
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