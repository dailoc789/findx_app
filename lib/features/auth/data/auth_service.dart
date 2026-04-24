import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const String _currentUserKey = 'current_user';
  static const String _tokenKey = 'token';
// MÁY ẢO DÙNG NÀY
// final String baseUrl = 'http://10.0.2.2:3000/api/auth';

// máy thật dùng này
final String baseUrl = 'http://192.168.2.10:3000/api/auth';

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
      }),
    );

    final data = jsonDecode(response.body);

    return {
      'success': data['success'] ?? false,
      'message': data['message'] ?? 'Có lỗi xảy ra',
      'error': data['error'],
    };
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, data['token']);
      await prefs.setString(_currentUserKey, jsonEncode(data['user']));
    }

    return {
      'success': data['success'] ?? false,
      'message': data['message'] ?? 'Có lỗi xảy ra',
      'user': data['user'],
      'token': data['token'],
      'error': data['error'],
    };
  }

  Future<Map<String, dynamic>?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString(_currentUserKey);
    if (userJson == null) return null;
    return Map<String, dynamic>.from(jsonDecode(userJson));
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserKey);
    await prefs.remove(_tokenKey);
  }
}