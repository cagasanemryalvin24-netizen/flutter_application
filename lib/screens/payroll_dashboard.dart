import 'package:flutter/material.dart';
import '../services/api.service.dart';
import 'login_screen.dart';
import 'employees_screen.dart';
import 'payroll_records_screen.dart';
import 'departments_screen.dart';

class PayrollDashboard extends StatefulWidget {
  final Map<String, dynamic> dashboardData;

  const PayrollDashboard({super.key, required this.dashboardData});

  @override
  State<PayrollDashboard> createState() => _PayrollDashboardState();
}

class _PayrollDashboardState extends State<PayrollDashboard> {
  final ApiService _apiService = ApiService();
  int _currentIndex = 0;

  // Titles and icons for the bottom nav
  static const _titles = ['Dashboard', 'Employees', 'Payroll', 'Departments'];
  static const _icons = [
    Icons.dashboard_outlined,
    Icons.people_outline,
    Icons.receipt_long_outlined,
    Icons.business_outlined,
  ];
  static const _selectedIcons = [
    Icons.dashboard,
    Icons.people,
    Icons.receipt_long,
    Icons.business,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_currentIndex]),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _handleLogout,
          ),
        ],
      ),

      // ── Body: swaps between tabs ──────────────────────────────────
      body: IndexedStack(
        index: _currentIndex,
        children: [
          // Tab 0: Dashboard (with pull-to-refresh)
          _DashboardTab(dashboardData: widget.dashboardData, apiService: _apiService),
          // Tab 1: Employee List + Search
          const EmployeesScreen(),
          // Tab 2: Payroll Records + Filter
          const PayrollRecordsScreen(),
          // Tab 3: Departments Grid
          const DepartmentsScreen(),
        ],
      ),

      // ── Bottom Navigation Bar ─────────────────────────────────────
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        backgroundColor: Colors.white,
        indicatorColor: Colors.blue.shade100,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: List.generate(
          _titles.length,
          (i) => NavigationDestination(
            icon: Icon(_icons[i]),
            selectedIcon: Icon(_selectedIcons[i], color: Colors.blueAccent),
            label: _titles[i],
          ),
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    await _apiService.logout();
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Dashboard Tab — existing metrics + recent payroll, now with pull-to-refresh
// ─────────────────────────────────────────────────────────────────────────────
class _DashboardTab extends StatefulWidget {
  final Map<String, dynamic> dashboardData;
  final ApiService apiService;

  const _DashboardTab({required this.dashboardData, required this.apiService});

  @override
  State<_DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<_DashboardTab> {
  late Map<String, dynamic> _data;

  @override
  void initState() {
    super.initState();
    _data = widget.dashboardData;
  }

  Future<void> _refresh() async {
    final token = await widget.apiService.getToken();
    if (token == null) return;
    final fresh = await widget.apiService.getDashboardMetrics(token);
    if (fresh != null && mounted) {
      setState(() => _data = fresh);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stats         = _data['stats'] as Map<String, dynamic>? ?? {};
    final recentPayroll = _data['recent_payroll'] as List? ?? [];
    final generatedBy   = _data['generated_by'] ?? '';

    return RefreshIndicator(
      onRefresh: _refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // Welcome banner
            if (generatedBy.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.waving_hand, color: Colors.blueAccent, size: 18),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Welcome, $generatedBy',
                        style: const TextStyle(fontSize: 14, color: Colors.blueAccent),
                      ),
                    ),
                  ],
                ),
              ),

            // Pull-to-refresh hint
            Center(
              child: Text(
                'Pull down to refresh',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade400),
              ),
            ),
            const SizedBox(height: 12),

            const Text(
              'System Metrics Summary',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Stats grid
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: [
                _buildMetricCard(
                  'Total Employees',
                  '${stats['total_employees'] ?? 0}',
                  Icons.people,
                  Colors.blue,
                ),
                _buildMetricCard(
                  'Departments',
                  '${stats['total_departments'] ?? 0}',
                  Icons.business,
                  Colors.orange,
                ),
                _buildMetricCard(
                  'Pending Payrolls',
                  '${stats['pending_payroll'] ?? 0}',
                  Icons.hourglass_empty,
                  Colors.red,
                ),
                _buildMetricCard(
                  'Monthly Outflow',
                  '₱${stats['this_month_payroll'] ?? "0.00"}',
                  Icons.account_balance_wallet,
                  Colors.green,
                ),
              ],
            ),
            const SizedBox(height: 28),

            // Recent Payroll Activity
            const Text(
              'Recent Payroll Activity',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            recentPayroll.isEmpty
                ? const Text('No payroll transaction logs found.')
                : ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: recentPayroll.length,
                    itemBuilder: (context, index) {
                      final item = recentPayroll[index] as Map<String, dynamic>;
                      final isPaid = item['status'] == 'Paid';
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isPaid ? Colors.greenAccent : Colors.orangeAccent,
                            child: Icon(
                              Icons.payment,
                              color: isPaid ? Colors.green[800] : Colors.orange[800],
                            ),
                          ),
                          title: Text(
                            item['employee_name'] ?? 'N/A',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            'Period: ${item['pay_period'] ?? "N/A"} · ${item['department_name'] ?? ""}',
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '₱${item['amount_paid'] ?? "0"}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                  fontSize: 14,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isPaid ? Colors.green.shade100 : Colors.orange.shade100,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  item['status'] ?? '',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isPaid ? Colors.green[800] : Colors.orange[800],
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 13, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
