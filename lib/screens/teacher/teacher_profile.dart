import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maktab_ilova/screens/teacher/profile_controller.dart';

class TeacherProfile extends StatelessWidget {
  const TeacherProfile({super.key});

  @override
  Widget build(BuildContext context) {
    final ProfileController controller = Get.put(ProfileController());
    
    return Scaffold(
      appBar: AppBar(
        title: const Text("Mening ma'lumotlarim"),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => controller.fetchTeacherProfile(),
            tooltip: 'Yangilash',
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              // Profile rasmi
              CircleAvatar(
                radius: 60,
                backgroundColor: Colors.blue.shade100,
                backgroundImage: controller.teacherData['photo_url'] != null
                    ? NetworkImage(controller.teacherData['photo_url'])
                    : null,
                child: controller.teacherData['photo_url'] == null
                    ? const Icon(Icons.person, size: 60, color: Colors.blue)
                    : null,
              ),
              const SizedBox(height: 20),
              
              // Ism va lavozim
              Text(
                controller.fullName,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                controller.position,
                style: TextStyle(color: Colors.grey[600], fontSize: 16),
                textAlign: TextAlign.center,
              ),
              
              const Divider(height: 40),
              
              // Aloqa ma'lumotlari
              _buildInfoSection(
                title: 'Aloqa ma\'lumotlari',
                children: [
                  _buildInfoRow(Icons.phone, controller.phone),
                  _buildInfoRow(Icons.email, controller.email),
                  _buildInfoRow(Icons.location_on, controller.address),
                ],
              ),
              
              const SizedBox(height: 24),
              
              // Ish ma'lumotlari
              _buildInfoSection(
                title: 'Ish ma\'lumotlari',
                children: [
                  _buildInfoRow(Icons.business, controller.branch),
                  _buildInfoRow(Icons.meeting_room, controller.room),
                  _buildInfoRow(Icons.calendar_today, controller.birthDate),
                  _buildInfoRow(
                    Icons.attach_money,
                    '${controller.salary} (${controller.getSalaryType(controller.teacherData['salary_type'])})',
                  ),
                ],
              ),
              
              const SizedBox(height: 40),
              
              // Chiqish tugmasi
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Get.dialog(
                      AlertDialog(
                        title: const Text('Chiqish'),
                        content: const Text('Haqiqatan ham tizimdan chiqmoqchimisiz?'),
                        actions: [
                          TextButton(
                            onPressed: () => Get.back(),
                            child: const Text('Bekor qilish'),
                          ),
                          ElevatedButton(
                            onPressed: () {
                              Get.back();
                              controller.logout();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Chiqish'),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('Chiqish'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 20),
            ],
          ),
        );
      }),
    );
  }
  
  Widget _buildInfoSection({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.blue,
          ),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }
  
  Widget _buildInfoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.blue, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 16),
              softWrap: true,
            ),
          ),
        ],
      ),
    );
  }
}