// lib/screens/teacher/attendance_screen.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maktab_ilova/screens/teacher/attendance_controller.dart';
import 'package:intl/intl.dart';

class AttendanceScreen extends StatelessWidget {
  final String sessionId;
  final String classId;

  const AttendanceScreen({
    super.key,
    required this.sessionId,
    required this.classId,
  });

  @override
  Widget build(BuildContext context) {
    final AttendanceController controller = Get.put(AttendanceController());
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Davomat qaydnomasi'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => controller.refreshData(),
            tooltip: 'Yangilash',
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (controller.students.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.people_outline, size: 80, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'Bu sinfda o\'quvchilar yo\'q',
                  style: TextStyle(fontSize: 18),
                ),
              ],
            ),
          );
        }
        
        return Column(
          children: [
            _buildStatistics(controller),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: controller.students.length,
                itemBuilder: (context, index) {
                  final student = controller.students[index];
                  final studentId = student['id'];
                  final currentStatus = controller.getStudentStatus(studentId);
                  
                  return _StudentCard(
                    student: student,
                    currentStatus: currentStatus,
                    onStatusChange: (status) => controller.setStatus(studentId, status),
                    onPhoneCall: () {
                      final parentPhone = student['parent_phone'];
                      if (parentPhone != null) {
                        controller.makePhoneCall(parentPhone);
                      }
                    },
                    onSendSMS: () {
                      final parentPhone = student['parent_phone'];
                      if (parentPhone != null && controller.hasDebt(student)) {
                        controller.sendDebtSMS(parentPhone, student);
                      }
                    },
                    onViewProfile: () {
                      Get.toNamed('/teacher/student/${student['id']}');
                    },
                  );
                },
              ),
            ),
            _buildSaveButton(controller),
          ],
        );
      }),
    );
  }
  
  Widget _buildStatistics(AttendanceController controller) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        border: Border(bottom: BorderSide(color: Colors.blue.shade100)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatItem(
            label: 'Keldi',
            value: controller.presentCount.value,
            color: Colors.green,
          ),
          _StatItem(
            label: 'Kelmadi',
            value: controller.absentCount.value,
            color: Colors.red,
          ),
          _StatItem(
            label: 'Kechikdi',
            value: controller.lateCount.value,
            color: Colors.orange,
          ),
          _StatItem(
            label: 'Jami',
            value: controller.totalCount.value,
            color: Colors.blue,
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton(AttendanceController controller) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: controller.isSaving.value
                ? null
                : () async {
                    final success = await controller.saveAttendance();
                    if (success) {
                      Get.back();
                    }
                  },
            icon: controller.isSaving.value
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.save),
            label: Text(
              controller.isSaving.value ? 'Saqlanmoqda...' : 'Saqlash',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              textStyle: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _StatItem({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value.toString(),
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
      ],
    );
  }
}

class _StudentCard extends StatelessWidget {
  final Map<String, dynamic> student;
  final String? currentStatus;
  final Function(String) onStatusChange;
  final VoidCallback onPhoneCall;
  final VoidCallback onSendSMS;
  final VoidCallback onViewProfile;

  const _StudentCard({
    required this.student,
    required this.currentStatus,
    required this.onStatusChange,
    required this.onPhoneCall,
    required this.onSendSMS,
    required this.onViewProfile,
  });

  @override
  Widget build(BuildContext context) {
    final parentPhone = student['parent_phone'];
    final hasDebt = (student['balance'] ?? 0) < 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                InkWell(
                  onTap: onViewProfile,
                  child: CircleAvatar(
                    radius: 30,
                    backgroundImage: student['photo_url'] != null
                        ? NetworkImage(student['photo_url'])
                        : null,
                    child: student['photo_url'] == null
                        ? Text(
                            '${student['first_name'][0]}${student['last_name'][0]}',
                            style: const TextStyle(fontSize: 20),
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 12),

                Expanded(
                  child: InkWell(
                    onTap: onViewProfile,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${student['first_name']} ${student['last_name']}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (parentPhone != null)
                          Row(
                            children: [
                              const Icon(Icons.phone, size: 14, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(
                                parentPhone,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        if (hasDebt)
                          Row(
                            children: [
                              const Icon(Icons.warning, size: 14, color: Colors.red),
                              const SizedBox(width: 4),
                              Text(
                                'Qarz: ${NumberFormat('#,###').format((student['balance'] ?? 0).abs())} so\'m',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.red,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),

                if (parentPhone != null)
                  IconButton(
                    icon: const Icon(Icons.phone, color: Colors.green),
                    onPressed: onPhoneCall,
                  ),
              ],
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _AttendanceButton(
                    label: 'Keldi',
                    icon: Icons.check_circle,
                    color: Colors.green,
                    isSelected: currentStatus == 'present',
                    onTap: () => onStatusChange('present'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _AttendanceButton(
                    label: 'Kelmadi',
                    icon: Icons.cancel,
                    color: Colors.red,
                    isSelected: currentStatus == 'absent',
                    onTap: () => onStatusChange('absent'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _AttendanceButton(
                    label: 'Kechikdi',
                    icon: Icons.access_time,
                    color: Colors.orange,
                    isSelected: currentStatus == 'late',
                    onTap: () => onStatusChange('late'),
                  ),
                ),
              ],
            ),

            if (hasDebt && parentPhone != null) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onSendSMS,
                  icon: const Icon(Icons.sms, size: 16),
                  label: const Text('Qarz haqida SMS yuborish'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AttendanceButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _AttendanceButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.2) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? color : Colors.grey, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? color : Colors.grey,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}