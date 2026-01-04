import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/employee_model.dart';
import '../models/request_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with AutomaticKeepAliveClientMixin {
  List<Employee> _employees = [];
  List<Request> _requests = [];
  bool _isLoading = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }


  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final token = await AuthStorage.getToken();
      if (token == null || token.isEmpty) {
        throw Exception('Silakan login kembali');
      }

      final employeesUrl = Uri.parse('${ApiConfig.baseUrl}/api/employees');
      final requestsUrl = Uri.parse('${ApiConfig.baseUrl}/api/requests');

      final results = await Future.wait([
        http.get(
          employeesUrl,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
        http.get(
          requestsUrl,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      ]);

      final employeesResp = results[0];
      final requestsResp = results[1];

      final Map<String, dynamic> employeesBody =
          jsonDecode(employeesResp.body) as Map<String, dynamic>;
      final Map<String, dynamic> requestsBody =
          jsonDecode(requestsResp.body) as Map<String, dynamic>;

      if (employeesResp.statusCode < 200 || employeesResp.statusCode >= 300) {
        final msg = (employeesBody['error'] is Map &&
                (employeesBody['error']['message'] != null))
            ? employeesBody['error']['message'].toString()
            : 'Gagal memuat data karyawan';
        throw Exception(msg);
      }

      if (requestsResp.statusCode < 200 || requestsResp.statusCode >= 300) {
        final msg = (requestsBody['error'] is Map &&
                (requestsBody['error']['message'] != null))
            ? requestsBody['error']['message'].toString()
            : 'Gagal memuat data request';
        throw Exception(msg);
      }

      final employeesData =
          (employeesBody['data'] as List).cast<Map<String, dynamic>>();
      final requestsData =
          (requestsBody['data'] as List).cast<Map<String, dynamic>>();

      final employees = employeesData.map(Employee.fromApiJson).toList();
      final requests = requestsData.map(Request.fromApiJson).toList();
      
      setState(() {
        _employees = employees;
        _requests = requests;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading data: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Calculate statistics
  int get _totalEmployees => _employees.length;
  int get _pendingRequests => _requests.where((r) => r.status == 'Pending').length;
  int get _approvedRequests => _requests.where((r) => r.status == 'Approved').length;
  int get _rejectedRequests => _requests.where((r) => r.status == 'Rejected').length;

  // Get recent activities
  List<_ActivityData> get _recentActivities {
    final activities = <_ActivityData>[];

    // Add recent employees (last 5)
    final recentEmployees = _employees
        .where((e) => e.createdAt.isAfter(DateTime.now().subtract(const Duration(days: 30))))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    
    for (final emp in recentEmployees.take(3)) {
      activities.add(_ActivityData(
        icon: Icons.person_add,
        title: 'Karyawan Baru',
        subtitle: '${emp.name} bergabung',
        time: _formatTimeAgo(emp.createdAt),
        timestamp: emp.createdAt,
      ));
    }

    // Add recent requests (last 10)
    final recentRequests = _requests
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    
    for (final req in recentRequests.take(5)) {
      IconData icon;
      String title;
      
      if (req.status == 'Approved') {
        icon = Icons.check_circle;
        title = 'Request Disetujui';
      } else if (req.status == 'Rejected') {
        icon = Icons.cancel;
        title = 'Request Ditolak';
      } else {
        icon = Icons.request_quote;
        title = 'Request ${req.type}';
      }

      activities.add(_ActivityData(
        icon: icon,
        title: title,
        subtitle: req.status == 'Approved' || req.status == 'Rejected'
            ? 'Request ${req.type.toLowerCase()} ${req.employeeName} ${req.status == 'Approved' ? 'disetujui' : 'ditolak'}'
            : '${req.employeeName} mengajukan ${req.type.toLowerCase()}',
        time: _formatTimeAgo(req.createdAt),
        timestamp: req.createdAt,
      ));
    }

    // Sort by timestamp and take latest 5
    activities.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return activities.take(5).toList();
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays} hari yang lalu';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} jam yang lalu';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} menit yang lalu';
    } else {
      return 'Baru saja';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
            // Welcome Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    colors: [
                      Theme.of(context).colorScheme.primary,
                      Theme.of(context).colorScheme.primary.withOpacity(0.7),
                    ],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Selamat Datang!',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Aplikasi Human Resource Management',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: Colors.white.withOpacity(0.9),
                          ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Quick Stats
            Text(
              'Ringkasan',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.people,
                    title: 'Total Karyawan',
                    value: _totalEmployees.toString(),
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.pending_actions,
                    title: 'Pending Request',
                    value: _pendingRequests.toString(),
                    color: Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.check_circle,
                    title: 'Approved',
                    value: _approvedRequests.toString(),
                    color: Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.cancel,
                    title: 'Rejected',
                    value: _rejectedRequests.toString(),
                    color: Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // Recent Activity
            Text(
              'Aktivitas Terkini',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            if (_recentActivities.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    children: [
                      Icon(
                        Icons.inbox,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Tidak ada aktivitas',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              )
            else
              ..._recentActivities.map((activity) => _ActivityItem(
                    icon: activity.icon,
                    title: activity.title,
                    subtitle: activity.subtitle,
                    time: activity.time,
                  )),
          ],
                ),
              ),
      ),
    );
  }
}

class _ActivityData {
  final IconData icon;
  final String title;
  final String subtitle;
  final String time;
  final DateTime timestamp;

  _ActivityData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.time,
    required this.timestamp,
  });
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 12),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String time;

  const _ActivityItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
          child: Icon(icon, color: Theme.of(context).colorScheme.primary),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: Text(
          time,
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
      ),
    );
  }
}

