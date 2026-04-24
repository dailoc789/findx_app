import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ProfileService {
  final String baseUrl = 'http://192.168.2.10:3000/api/auth';

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<Map<String, String>> _headers() async {
    final token = await _getToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>?> getMe() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/me'),
        headers: await _headers(),
      );

      debugPrint('GET ME STATUS = ${response.statusCode}');
      debugPrint('GET ME BODY = ${response.body}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return data['user'];
      }

      return null;
    } catch (e) {
      debugPrint('getMe error: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>> updateProfile({
    required String name,
    String? avatar,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/update-profile'),
        headers: await _headers(),
        body: jsonEncode({
          'name': name,
          'avatar': avatar,
        }),
      );

      debugPrint('UPDATE PROFILE STATUS = ${response.statusCode}');
      debugPrint('UPDATE PROFILE BODY = ${response.body}');

      return jsonDecode(response.body);
    } catch (e) {
      return {
        'success': false,
        'message': 'Cập nhật profile thất bại',
        'error': e.toString(),
      };
    }
  }
}