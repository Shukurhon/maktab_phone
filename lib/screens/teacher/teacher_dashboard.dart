// lib/screens/teacher/teacher_dashboard.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maktab_ilova/auth_controller.dart';
import 'package:maktab_ilova/screens/teacher/teacher_controller.dart';

class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key});

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  final TeacherController _controller = Get.put(TeacherController());
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      const _HomeTab(),
      const _ProfileTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text("O'qituvchi Paneli"),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _controller.refreshData(),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Get.dialog(
                AlertDialog(
                  title: const Text('Chiqish'),
                  content: const Text('Tizimdan chiqmoqchimisiz?'),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(),
                      child: const Text('Yo\'q'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        Get.back();
                        Get.find<AuthController>().logout();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Ha'),
                    ),
                  ],
                ),
              );
            },
          )
        ],
      ),
      body: screens[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Darslar',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

// ==================== HOME TAB ====================

class _HomeTab extends StatelessWidget {
  const _HomeTab();

  @override
  Widget build(BuildContext context) {
    final TeacherController controller = Get.find();
    
    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }
      
      final lessons = controller.todayLessons;
      
      if (lessons.isEmpty) {
        return const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.event_busy, size: 80, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                "Bugun darslar yo'q",
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            ],
          ),
        );
      }

      return RefreshIndicator(
        onRefresh: () async => controller.refreshData(),
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: lessons.length,
          itemBuilder: (context, i) => _LessonCard(lesson: lessons[i]),
        ),
      );
    });
  }
}

class _LessonCard extends StatelessWidget {
  final Map<String, dynamic> lesson;

  const _LessonCard({required this.lesson});

  @override
  Widget build(BuildContext context) {
    final TeacherController controller = Get.find();
    final lessonStatus = controller.getLessonStatus(lesson['id']);
    
    final startTime = TimeOfDay(
      hour: int.parse(lesson['start_time'].split(':')[0]),
      minute: int.parse(lesson['start_time'].split(':')[1]),
    );
    final endTime = TimeOfDay(
      hour: int.parse(lesson['end_time'].split(':')[0]),
      minute: int.parse(lesson['end_time'].split(':')[1]),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.book, color: Colors.blue, size: 30),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lesson['subjects']?['name'] ?? 'Fan nomi yo\'q',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${startTime.format(context)} - ${endTime.format(context)}',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      Text(
                        '${lesson['classes']?['name'] ?? ''} • ${lesson['rooms']?['name'] ?? 'Xona ko\'rsatilmagan'}',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (lessonStatus?.isLate == true)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.warning,
                          size: 16,
                          color: Colors.orange,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Kech',
                          style: TextStyle(
                            color: Colors.orange.shade900,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (lessonStatus == null || !lessonStatus.isStarted) ...[
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        await controller.startLesson(lesson['id'], startTime);
                      },
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Darsni boshlash'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ] else if (!lessonStatus.isCompleted) ...[
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Get.toNamed(
                        '/teacher/attendance/${lesson['id']}/${lesson['class_id']}',
                      ),
                      icon: const Icon(Icons.checklist),
                      label: const Text('Davomat'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ] else ...[
                  const Expanded(
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle, color: Colors.green),
                          SizedBox(width: 8),
                          Text(
                            'Dars tugallangan',
                            style: TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== PROFILE TAB ====================

class _ProfileTab extends StatelessWidget {
  const _ProfileTab();

  @override
  Widget build(BuildContext context) {
    final TeacherController controller = Get.find();
    
    return Obx(() {
      final profile = controller.teacherProfile;
      
      if (profile.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }

      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            CircleAvatar(
              radius: 60,
              backgroundImage: profile['photo_url'] != null 
                  ? NetworkImage(profile['photo_url'])
                  : null,
              child: profile['photo_url'] == null 
                  ? Text(
                      '${profile['first_name']?[0] ?? '?'}${profile['last_name']?[0] ?? '?'}',
                      style: const TextStyle(fontSize: 40),
                    )
                  : null,
            ),
            const SizedBox(height: 16),
            Text(
              '${profile['first_name'] ?? ''} ${profile['last_name'] ?? ''}',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text(
              profile['position'] ?? 'O\'qituvchi',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),
            _InfoCard(
              title: 'Shaxsiy ma\'lumotlar',
              children: [
                _InfoRow('Telefon', profile['phone'] ?? 'Ko\'rsatilmagan'),
                _InfoRow('Manzil', profile['address'] ?? 'Ko\'rsatilmagan'),
                _InfoRow('Tug\'ilgan sana', profile['birth_date'] ?? 'Ko\'rsatilmagan'),
              ],
            ),
            _InfoCard(
              title: 'Ish ma\'lumotlari',
              children: [
                _InfoRow('Filial', profile['branches']?['name'] ?? 'Ko\'rsatilmagan'),
                _InfoRow('Xona', profile['rooms']?['name'] ?? 'Ko\'rsatilmagan'),
                _InfoRow('Maosh turi', _getSalaryType(profile['salary_type'])),
                _InfoRow('Maosh', '${profile['base_salary'] ?? 0} so\'m'),
              ],
            ),
          ],
        ),
      );
    });
  }

  String _getSalaryType(String? type) {
    switch (type) {
      case 'monthly': return 'Oylik';
      case 'hourly': return 'Soatlik';
      case 'daily': return 'Kunlik';
      default: return 'Ko\'rsatilmagan';
    }
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _InfoCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 24),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: TextStyle(color: Colors.grey[600])),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}