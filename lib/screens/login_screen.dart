import 'package:flutter/material.dart';
import '../services/api.service.dart';
import 'payroll_dashboard.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController    = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // Uses the REAL ApiService from services/api.service.dart
  final ApiService _apiService = ApiService();
  bool _isLoading = false;
  bool _obscurePassword = true;

  // FEATURE 1: Authentication — calls Laravel /api/login
// FEATURE 1: Authentication — calls Laravel /api/login
  void _handleLogin() async {
    final identifier = _emailController.text.trim();
    final password   = _passwordController.text.trim();

    if (identifier.isEmpty || password.isEmpty) {
      _showErrorSnackBar('Please enter your credentials.');
      return;
    }

    setState(() => _isLoading = true);

    // Step 1: Login and get token
    final authResponse = await _apiService.login(identifier, password);

    // FIX: Look for the 'token' instead of a missing 'success' key
    if (authResponse != null && authResponse['token'] != null) {
      final String token = authResponse['token'];

      // Step 2: Fetch dashboard data using the token
      final dashboardData = await _apiService.getDashboardMetrics(token);

      setState(() => _isLoading = false);

      // FIX: Ensure data arrived, bypassing strict 'success' checks
      if (dashboardData != null) {
        // Step 3: Navigate to dashboard
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => PayrollDashboard(dashboardData: dashboardData),
            ),
          );
        }
      } else {
        _showErrorSnackBar('Login succeeded but could not load dashboard.');
      }
    } else {
      setState(() => _isLoading = false);
      _showErrorSnackBar('Invalid credentials.');
    }
  }

  void _showErrorSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.lock_person, size: 80, color: Colors.blueAccent),
            const SizedBox(height: 16),
            const Text(
              'SIA Integration Portal',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'IT224 — Systems Integration & Architecture',
              style: TextStyle(fontSize: 12, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),

            // Email field (Laravel uses email, not username)
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.email),
              ),
            ),
            const SizedBox(height: 16),

            // Password field
            TextField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: 'Password',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.lock),
                suffixIcon: IconButton(
                  icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
            ),
            const SizedBox(height: 24),

            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(
                    onPressed: _handleLogin,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.blueAccent,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Login', style: TextStyle(fontSize: 16)),
                  ),
          ],
        ),
      ),
    );
  }
}
