// lib/screens/teacher/student_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

final supabase = Supabase.instance.client;

// ==================== PROVIDERS ====================

final studentProfileProvider = FutureProvider.family<Map<String, dynamic>?, String>(
  (ref, studentId) async {
    final response = await supabase
        .from('students')
        .select('''
          *,
          classes(
            id,
            name,
            monthly_fee,
            rooms(name),
            class_levels(name)
          ),
          enrollments!inner(
            custom_monthly_fee,
            custom_discount_percent,
            enrolled_at
          )
        ''')
        .eq('id', studentId)
        .single();

    return response;
  },
);

final studentMonthlyAttendanceProvider = FutureProvider.family<Map<String, dynamic>, StudentAttendanceParams>(
  (ref, params) async {
    final startDate = DateTime(params.year, params.month, 1);
    final endDate = DateTime(params.year, params.month + 1, 0);
    
    final startDateStr = DateFormat('yyyy-MM-dd').format(startDate);
    final endDateStr = DateFormat('yyyy-MM-dd').format(endDate);

    final records = await supabase
        .from('attendance_students')
        .select()
        .eq('student_id', params.studentId)
        .gte('attendance_date', startDateStr)
        .lte('attendance_date', endDateStr);

    int present = 0, absent = 0, late = 0;
    
    for (var record in records) {
      switch (record['status']) {
        case 'present':
          present++;
          break;
        case 'absent':
          absent++;
          break;
        case 'late':
          late++;
          break;
      }
    }

    final total = present + absent + late;
    final percentage = total > 0 ? (present / total * 100).toStringAsFixed(1) : '0';

    return {
      'present': present,
      'absent': absent,
      'late': late,
      'total': total,
      'percentage': percentage,
    };
  },
);

class StudentAttendanceParams {
  final String studentId;
  final int month;
  final int year;

  StudentAttendanceParams({
    required this.studentId,
    required this.month,
    required this.year,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentAttendanceParams &&
          studentId == other.studentId &&
          month == other.month &&
          year == other.year;

  @override
  int get hashCode => studentId.hashCode ^ month.hashCode ^ year.hashCode;
}

final studentPaymentsProvider = FutureProvider.family<List<Map<String, dynamic>>, String>(
  (ref, studentId) async {
    final response = await supabase
        .from('payments')
        .select()
        .eq('student_id', studentId)
        .order('payment_date', ascending: false)
        .limit(10);

    return List<Map<String, dynamic>>.from(response);
  },
);

// ==================== MAIN SCREEN ====================

class StudentProfileScreen extends ConsumerWidget {
  final String studentId;

  const StudentProfileScreen({super.key, required this.studentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(studentProfileProvider(studentId));
    final now = DateTime.now();
    final attendanceAsync = ref.watch(
      studentMonthlyAttendanceProvider(
        StudentAttendanceParams(
          studentId: studentId,
          month: now.month,
          year: now.year,
        ),
      ),
    );
    final paymentsAsync = ref.watch(studentPaymentsProvider(studentId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('O\'quvchi profili'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(studentProfileProvider);
              ref.invalidate(studentMonthlyAttendanceProvider);
              ref.invalidate(studentPaymentsProvider);
            },
          ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text('Xatolik: $e')),
        data: (profile) {
          if (profile == null) {
            return const Center(child: Text('O\'quvchi topilmadi'));
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(studentProfileProvider);
              ref.invalidate(studentMonthlyAttendanceProvider);
              ref.invalidate(studentPaymentsProvider);
            },
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildHeader(context, profile),
                  const SizedBox(height: 24),
                  _buildClassInfo(profile),
                  const SizedBox(height: 16),
                  attendanceAsync.when(
                    loading: () => const CircularProgressIndicator(),
                    error: (e, s) => Text('Xatolik: $e'),
                    data: (stats) => _buildAttendanceStats(stats),
                  ),
                  const SizedBox(height: 16),
                  _buildPaymentInfo(profile),
                  const SizedBox(height: 16),
                  _buildParentInfo(context, profile),
                  const SizedBox(height: 16),
                  paymentsAsync.when(
                    loading: () => const CircularProgressIndicator(),
                    error: (e, s) => Text('Xatolik: $e'),
                    data: (payments) => _buildPaymentHistory(payments),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Map<String, dynamic> profile) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 40,
              backgroundImage: profile['photo_url'] != null
                  ? NetworkImage(profile['photo_url'])
                  : null,
              child: profile['photo_url'] == null
                  ? Text(
                      '${profile['first_name'][0]}${profile['last_name'][0]}',
                      style: const TextStyle(fontSize: 32),
                    )
                  : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${profile['first_name']} ${profile['last_name']}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (profile['phone'] != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.phone, size: 16, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          profile['phone'],
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                  if (profile['birth_date'] != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.cake, size: 16, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          profile['birth_date'],
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClassInfo(Map<String, dynamic> profile) {
    final classData = profile['classes'];
    final enrollment = profile['enrollments'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sinf ma\'lumotlari',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 24),
            _infoRow('Sinf', classData['name']),
            _infoRow('Daraja', classData['class_levels']?['name'] ?? 'Ko\'rsatilmagan'),
            _infoRow('Xona', classData['rooms']?['name'] ?? 'Ko\'rsatilmagan'),
            _infoRow(
              'Ro\'yxatdan o\'tgan',
              DateFormat('dd.MM.yyyy').format(DateTime.parse(enrollment['enrolled_at'])),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttendanceStats(Map<String, dynamic> stats) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Shu oy davomati',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _getPercentageColor(stats['percentage']),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${stats['percentage']}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _statColumn('Keldi', stats['present'], Colors.green),
                _statColumn('Kelmadi', stats['absent'], Colors.red),
                _statColumn('Kechikdi', stats['late'], Colors.orange),
                _statColumn('Jami', stats['total'], Colors.blue),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentInfo(Map<String, dynamic> profile) {
    final enrollment = profile['enrollments'];
    final monthlyFee = enrollment['custom_monthly_fee'] ?? 
                      profile['classes']['monthly_fee'] ?? 0;
    final discount = enrollment['custom_discount_percent'] ?? 
                     profile['discount_percent'] ?? 0;
    final balance = profile['balance'] ?? 0;
    final hasDebt = balance < 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'To\'lov ma\'lumotlari',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 24),
            _infoRow('Oylik to\'lov', '${NumberFormat('#,###').format(monthlyFee)} so\'m'),
            if (discount > 0)
              _infoRow('Chegirma', '$discount%'),
            _infoRow(
              'Balans',
              '${NumberFormat('#,###').format(balance.abs())} so\'m',
              valueColor: hasDebt ? Colors.red : Colors.green,
            ),
            if (hasDebt) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning, color: Colors.red),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'To\'lov qarz! ${NumberFormat('#,###').format(balance.abs())} so\'m',
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildParentInfo(BuildContext context, Map<String, dynamic> profile) {
    final parentPhone = profile['parent_phone'];
    final parentName = '${profile['parent_first_name'] ?? ''} ${profile['parent_last_name'] ?? ''}'.trim();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ota-ona ma\'lumotlari',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 24),
            if (parentName.isNotEmpty)
              _infoRow('F.I.O', parentName),
            if (parentPhone != null) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: _infoRow('Telefon', parentPhone)),
                  IconButton(
                    icon: const Icon(Icons.phone, color: Colors.green),
                    onPressed: () => _makePhoneCall(parentPhone),
                  ),
                ],
              ),
            ],
            if (profile['parent_workplace'] != null)
              _infoRow('Ish joyi', profile['parent_workplace']),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentHistory(List<Map<String, dynamic>> payments) {
    if (payments.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: const [
              Text(
                'To\'lov tarixi',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16),
              Text('To\'lovlar topilmadi', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'So\'nggi to\'lovlar',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 24),
            ...payments.map((payment) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.payment, color: Colors.green),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          DateFormat('dd MMMM yyyy').format(
                            DateTime.parse(payment['payment_date']),
                          ),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          _getPaymentType(payment['payment_type']),
                          style: TextStyle(color: Colors.grey[600], fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${NumberFormat('#,###').format(payment['final_amount'])} so\'m',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: const TextStyle(color: Colors.grey)),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statColumn(String label, int value, Color color) {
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

  Color _getPercentageColor(String percentage) {
    final value = double.parse(percentage);
    if (value >= 90) return Colors.green;
    if (value >= 70) return Colors.orange;
    return Colors.red;
  }

  String _getPaymentType(String type) {
    switch (type) {
      case 'monthly':
        return 'Oylik to\'lov';
      case 'registration':
        return 'Ro\'yxatga olish to\'lovi';
      case 'exam':
        return 'Imtihon to\'lovi';
      default:
        return 'Boshqa to\'lov';
    }
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final uri = Uri.parse('tel:$phoneNumber');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }
}