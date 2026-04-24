import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class FriendService {
  final String baseUrl = 'http://192.168.2.10:3000/api/friends';

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    debugPrint('FRIEND SERVICE TOKEN = $token');
    return token;
  }

  Future<Map<String, String>> _headers() async {
    final token = await _getToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<List<dynamic>> searchUsers(String keyword) async {
    try {
      final response = await http.get(
        Uri.parse(
          '$baseUrl/search-users?keyword=${Uri.encodeComponent(keyword)}',
        ),
        headers: await _headers(),
      );

      debugPrint('SEARCH USERS STATUS = ${response.statusCode}');
      debugPrint('SEARCH USERS BODY = ${response.body}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return data['users'] ?? [];
      }

      return [];
    } catch (e) {
      debugPrint('searchUsers error: $e');
      throw Exception('searchUsers error: $e');
    }
  }

  Future<Map<String, dynamic>> sendRequest(int receiverId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/send-request'),
        headers: await _headers(),
        body: jsonEncode({
          'receiverId': receiverId,
        }),
      );

      debugPrint('SEND REQUEST STATUS = ${response.statusCode}');
      debugPrint('SEND REQUEST BODY = ${response.body}');

      return jsonDecode(response.body);
    } catch (e) {
      debugPrint('sendRequest error: $e');
      return {
        'success': false,
        'message': 'Gửi lời mời thất bại',
        'error': e.toString(),
      };
    }
  }

  Future<List<dynamic>> getRequests() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/requests'),
        headers: await _headers(),
      );

      debugPrint('GET REQUESTS STATUS = ${response.statusCode}');
      debugPrint('GET REQUESTS BODY = ${response.body}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return data['requests'] ?? [];
      }

      return [];
    } catch (e) {
      debugPrint('getRequests error: $e');
      throw Exception('getRequests error: $e');
    }
  }

  Future<Map<String, dynamic>> acceptRequest(int requestId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/accept-request'),
        headers: await _headers(),
        body: jsonEncode({
          'requestId': requestId,
        }),
      );

      debugPrint('ACCEPT REQUEST STATUS = ${response.statusCode}');
      debugPrint('ACCEPT REQUEST BODY = ${response.body}');

      return jsonDecode(response.body);
    } catch (e) {
      debugPrint('acceptRequest error: $e');
      return {
        'success': false,
        'message': 'Chấp nhận lời mời thất bại',
        'error': e.toString(),
      };
    }
  }

  Future<List<dynamic>> getMyFriends() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/my-friends'),
        headers: await _headers(),
      );

      debugPrint('GET MY FRIENDS STATUS = ${response.statusCode}');
      debugPrint('GET MY FRIENDS BODY = ${response.body}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return data['friends'] ?? [];
      }

      return [];
    } catch (e) {
      debugPrint('getMyFriends error: $e');
      throw Exception('getMyFriends error: $e');
    }
  }
}