import 'package:flutter/material.dart';
import '../services/api.service.dart';

/// FEATURE: Departments Overview Screen
/// Uses GET /api/departments
class DepartmentsScreen extends StatefulWidget {
  const DepartmentsScreen({super.key});

  @override
  State<DepartmentsScreen> createState() => _DepartmentsScreenState();
}

class _DepartmentsScreenState extends State<DepartmentsScreen> {
  final ApiService _apiService = ApiService();

  List<dynamic> _departments = [];
  bool _isLoading = true;
  String _errorMessage = '';

  // Color palette cycled per department card
  final List<Color> _palette = [
    Colors.blue,
    Colors.orange,
    Colors.teal,
    Colors.purple,
    Colors.indigo,
    Colors.red,
    Colors.green,
    Colors.brown,
  ];

  @override
  void initState() {
    super.initState();
    _loadDepartments();
  }

  Future<void> _loadDepartments() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    final result = await _apiService.getDepartments();

    if (!mounted) return;

    if (result != null) {
      final raw = result['data'] ?? result['departments'] ?? [];
      setState(() {
        _departments = raw is List ? raw : [];
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage = 'Failed to load departments.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _isLoading
        ? const Center(child: CircularProgressIndicator())
        : _errorMessage.isNotEmpty
            ? _buildErrorState()
            : _departments.isEmpty
                ? _buildEmptyState()
                : RefreshIndicator(
                    onRefresh: _loadDepartments,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Header ────────────────────────────────────────
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                          child: Row(
                            children: [
                              const Icon(Icons.business, color: Colors.blueAccent),
                              const SizedBox(width: 8),
                              Text(
                                '${_departments.length} Department${_departments.length == 1 ? '' : 's'}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // ── Grid ──────────────────────────────────────────
                        Expanded(
                          child: GridView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 1.1,
                            ),
                            itemCount: _departments.length,
                            itemBuilder: (ctx, i) => _buildDeptCard(_departments[i], i),
                          ),
                        ),
                      ],
                    ),
                  );
  }

  Widget _buildDeptCard(Map<String, dynamic> dept, int index) {
    final color = _palette[index % _palette.length];
    final name = dept['name'] ?? dept['department_name'] ?? 'Unknown';
    final employeeCount = dept['employees_count'] ?? dept['employee_count'] ?? dept['total_employees'] ?? '-';
    final head = dept['head'] ?? dept['manager'] ?? dept['department_head'] ?? '';
    final code = dept['code'] ?? dept['dept_code'] ?? '';

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _showDeptDetail(dept, color),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Icon bubble
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.business_center, color: color, size: 26),
              ),
              // Name + employee count
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (code.isNotEmpty)
                    Text(code, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)),
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.people, size: 12, color: Colors.grey.shade600),
                      const SizedBox(width: 3),
                      Text(
                        '$employeeCount emp.',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeptDetail(Map<String, dynamic> dept, Color color) {
    final name = dept['name'] ?? dept['department_name'] ?? 'Unknown';
    final employeeCount = dept['employees_count'] ?? dept['employee_count'] ?? dept['total_employees'] ?? '-';
    final head = dept['head'] ?? dept['manager'] ?? dept['department_head'] ?? '';
    final code = dept['code'] ?? dept['dept_code'] ?? '';
    final desc = dept['description'] ?? '';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Header
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withOpacity(0.2),
                  child: Icon(Icons.business_center, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      if (code.isNotEmpty)
                        Text(code, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            // Detail rows
            _detailRow(Icons.people, 'Employees', '$employeeCount'),
            if (head.isNotEmpty) _detailRow(Icons.person, 'Department Head', head),
            if (desc.isNotEmpty) _detailRow(Icons.info_outline, 'Description', desc),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.blueAccent),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            ],
          ),
        ],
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
              onPressed: _loadDepartments,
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
          Icon(Icons.business_outlined, size: 56, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text('No departments found.', style: TextStyle(color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}
