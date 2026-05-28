import 'package:flutter/material.dart';
import '../services/api.service.dart';

/// FEATURE: Employee List with Live Search
/// Uses GET /api/employees?search=<query>
class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _employees = [];
  bool _isLoading = true;
  bool _isSearching = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadEmployees({String search = ''}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    final result = await _apiService.getEmployees(search: search);

    if (!mounted) return;

    if (result != null) {
      // Handle both { data: [...] } and direct array responses
      final raw = result['data'] ?? result['employees'] ?? [];
      setState(() {
        _employees = raw is List ? raw : [];
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage = 'Failed to load employees. Check your connection.';
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String query) async {
    setState(() => _isSearching = query.isNotEmpty);
    await _loadEmployees(search: query);
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _isSearching = false);
    _loadEmployees();
  }

  Color _avatarColor(String name) {
    final colors = [
      Colors.blue,
      Colors.purple,
      Colors.teal,
      Colors.orange,
      Colors.indigo,
      Colors.pink,
    ];
    return colors[name.hashCode.abs() % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Search Bar ─────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Search by name, position…',
              prefixIcon: const Icon(Icons.search, color: Colors.blueAccent),
              suffixIcon: _isSearching
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: _clearSearch,
                    )
                  : null,
              filled: true,
              fillColor: Colors.grey.shade100,
              contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),

        // ── Employee Count Badge ───────────────────────────────────
        if (!_isLoading && _errorMessage.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Icon(Icons.people_outline, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Text(
                  '${_employees.length} employee${_employees.length == 1 ? '' : 's'}'
                  '${_isSearching ? ' found' : ' total'}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),

        // ── List / States ──────────────────────────────────────────
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _errorMessage.isNotEmpty
                  ? _buildErrorState()
                  : _employees.isEmpty
                      ? _buildEmptyState()
                      : RefreshIndicator(
                          onRefresh: () => _loadEmployees(search: _searchController.text),
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            itemCount: _employees.length,
                            itemBuilder: (ctx, i) => _buildEmployeeCard(_employees[i]),
                          ),
                        ),
        ),
      ],
    );
  }

  Widget _buildEmployeeCard(Map<String, dynamic> emp) {
    final name = emp['name'] ?? emp['full_name'] ?? 'Unknown';
    final position = emp['position'] ?? emp['job_title'] ?? 'N/A';
    final department = emp['department_name'] ?? emp['department']?['name'] ?? 'N/A';
    final email = emp['email'] ?? '';
    final status = emp['status'] ?? 'Active';
    final isActive = status.toString().toLowerCase() == 'active';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: _avatarColor(name),
          radius: 24,
          child: Text(
            initial,
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Row(
              children: [
                const Icon(Icons.work_outline, size: 12, color: Colors.grey),
                const SizedBox(width: 4),
                Flexible(child: Text(position, style: const TextStyle(fontSize: 12))),
              ],
            ),
            Row(
              children: [
                const Icon(Icons.business, size: 12, color: Colors.grey),
                const SizedBox(width: 4),
                Flexible(child: Text(department, style: const TextStyle(fontSize: 12))),
              ],
            ),
            if (email.isNotEmpty)
              Row(
                children: [
                  const Icon(Icons.email_outlined, size: 12, color: Colors.grey),
                  const SizedBox(width: 4),
                  Flexible(child: Text(email, style: const TextStyle(fontSize: 12))),
                ],
              ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: isActive ? Colors.green.shade100 : Colors.red.shade100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            status,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isActive ? Colors.green.shade800 : Colors.red.shade800,
            ),
          ),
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
            const Icon(Icons.wifi_off, size: 56, color: Colors.grey),
            const SizedBox(height: 12),
            Text(_errorMessage, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadEmployees,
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
          Icon(Icons.person_search, size: 56, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(
            _isSearching ? 'No employees match your search.' : 'No employees found.',
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}
