import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // Android Emulator: use 10.0.2.2
  // Physical device: replace with your PC's local IP e.g. http://192.168.1.5:8000/api
  final String baseUrl = 'http://10.0.2.2:8000/api';

  // ─── Save / load token ───────────────────────────────────────────
  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  // ─── Endpoint 1: POST /api/login ─────────────────────────────────
  Future<Map<String, dynamic>?> login(String email, String password) async {
    final url = Uri.parse('$baseUrl/login');
    try {
      final response = await http.post(
        url,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'email': email,       // Laravel uses 'email' not 'username'
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // Save the token so we don't lose it on navigation
        if (data['token'] != null) {
          await saveToken(data['token']);
        }
        return data;
      }
      return null;
    } catch (e) {
      print('Login error: $e');
      return null;
    }
  }

  // ─── Endpoint 2: GET /api/dashboard ──────────────────────────────
  Future<Map<String, dynamic>?> getDashboardMetrics(String token) async {
    final url = Uri.parse('$baseUrl/dashboard');
    try {
      final response = await http.get(
        url,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print('Dashboard error: $e');
      return null;
    }
  }

  // ─── Endpoint 3: GET /api/employees ──────────────────────────────
  Future<Map<String, dynamic>?> getEmployees({String search = ''}) async {
    final token = await getToken();
    if (token == null) return null;
    final url = Uri.parse('$baseUrl/employees?search=${Uri.encodeComponent(search)}');
    try {
      final response = await http.get(
        url,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) return jsonDecode(response.body);
      return null;
    } catch (e) {
      print('Employees error: $e');
      return null;
    }
  }

  // ─── Endpoint 4: GET /api/payroll ────────────────────────────────
  Future<Map<String, dynamic>?> getPayroll({String status = ''}) async {
    final token = await getToken();
    if (token == null) return null;
    var urlStr = '$baseUrl/payroll';
    if (status.isNotEmpty) urlStr += '?status=${Uri.encodeComponent(status)}';
    try {
      final response = await http.get(
        Uri.parse(urlStr),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) return jsonDecode(response.body);
      return null;
    } catch (e) {
      print('Payroll error: $e');
      return null;
    }
  }

  // ─── Endpoint 5: GET /api/departments ────────────────────────────
  Future<Map<String, dynamic>?> getDepartments() async {
    final token = await getToken();
    if (token == null) return null;
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/departments'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) return jsonDecode(response.body);
      return null;
    } catch (e) {
      print('Departments error: $e');
      return null;
    }
  }

  // ─── Endpoint 6: POST /api/logout ────────────────────────────────
  Future<void> logout() async {
    final token = await getToken();
    if (token == null) return;
    try {
      await http.post(
        Uri.parse('$baseUrl/logout'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
    } catch (_) {}
    await clearToken();
  }
}
