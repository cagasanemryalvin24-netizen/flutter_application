import 'package:flutter/material.dart';
import '../services/api.service.dart';

/// FEATURE: Payroll Records with Status Filter Tabs
/// Uses GET /api/payroll?status=<filter>
class PayrollRecordsScreen extends StatefulWidget {
  const PayrollRecordsScreen({super.key});

  @override
  State<PayrollRecordsScreen> createState() => _PayrollRecordsScreenState();
}

class _PayrollRecordsScreenState extends State<PayrollRecordsScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  late final TabController _tabController;

  final List<_FilterTab> _tabs = const [
    _FilterTab(label: 'All',     status: '',        icon: Icons.list_alt),
    _FilterTab(label: 'Paid',    status: 'Paid',    icon: Icons.check_circle_outline),
    _FilterTab(label: 'Pending', status: 'Pending', icon: Icons.hourglass_top),
  ];

  List<dynamic> _records = [];
  bool _isLoading = true;
  String _errorMessage = '';
  String _currentStatus = '';

  // Running totals
  double _totalAmount = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _currentStatus = _tabs[_tabController.index].status;
        _loadPayroll();
      }
    });
    _loadPayroll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadPayroll() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    final result = await _apiService.getPayroll(status: _currentStatus);

    if (!mounted) return;

    if (result != null) {
      final raw = result['data'] ?? result['payroll'] ?? [];
      final list = raw is List ? raw : [];

      // Compute total from this result set
      double total = 0;
      for (final item in list) {
        final amt = item['amount_paid'] ?? item['net_pay'] ?? '0';
        total += double.tryParse(amt.toString()) ?? 0;
      }

      setState(() {
        _records = list;
        _totalAmount = total;
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage = 'Failed to load payroll records.';
        _isLoading = false;
      });
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'processing':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Summary Banner ──────────────────────────────────────────
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.blue.shade700, Colors.blue.shade400],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total Amount', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  Text(
                    '₱${_totalAmount.toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Records', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  Text(
                    '${_records.length}',
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
        ),

        // ── Filter Tabs ─────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(30),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: Colors.blueAccent,
                borderRadius: BorderRadius.circular(30),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: Colors.grey.shade700,
              dividerColor: Colors.transparent,
              tabs: _tabs
                  .map((t) => Tab(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(t.icon, size: 14),
                            const SizedBox(width: 4),
                            Text(t.label),
                          ],
                        ),
                      ))
                  .toList(),
            ),
          ),
        ),

        const SizedBox(height: 8),

        // ── Records List ────────────────────────────────────────────
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage.isNotEmpty
                  ? _buildErrorState()
                  : _records.isEmpty
                      ? _buildEmptyState()
                      : RefreshIndicator(
                          onRefresh: _loadPayroll,
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            itemCount: _records.length,
                            itemBuilder: (ctx, i) => _buildPayrollCard(_records[i]),
                          ),
                        ),
        ),
      ],
    );
  }

  Widget _buildPayrollCard(Map<String, dynamic> item) {
    final name = item['employee_name'] ?? item['name'] ?? 'N/A';
    final period = item['pay_period'] ?? item['period'] ?? 'N/A';
    final dept = item['department_name'] ?? item['department'] ?? '';
    final amount = item['amount_paid'] ?? item['net_pay'] ?? '0';
    final status = item['status'] ?? 'N/A';
    final statusColor = _statusColor(status);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: statusColor.withOpacity(0.3), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            // Left accent bar
            Container(
              width: 4,
              height: 56,
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 12),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 2),
                  Text(
                    dept.isNotEmpty ? '$period  ·  $dept' : period,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            // Right: amount + badge
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₱${double.tryParse(amount.toString())?.toStringAsFixed(2) ?? amount}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 56, color: Colors.grey),
            const SizedBox(height: 12),
            Text(_errorMessage, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadPayroll,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.receipt_long, size: 56, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text('No payroll records found.', style: TextStyle(color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}

class _FilterTab {
  final String label;
  final String status;
  final IconData icon;
  const _FilterTab({required this.label, required this.status, required this.icon});
}
