// import 'dart:convert';
// import 'package:http/http.dart' as http;
// import 'package:shared_preferences/shared_preferences.dart';
// import 'friend_map_model.dart';

// class MapService {
//   final String baseUrl = 'http://10.0.2.2:3000/api/map';

//   Future<String?> _getToken() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString('token');
//   }

//   Future<void> updateLocation({
//     required double latitude,
//     required double longitude,
//   }) async {
//     final token = await _getToken();

//     await http.post(
//       Uri.parse('$baseUrl/update-location'),
//       headers: {
//         'Content-Type': 'application/json',
//         'Authorization': 'Bearer $token',
//       },
//       body: jsonEncode({
//         'latitude': latitude,
//         'longitude': longitude,
//       }),
//     );
//   }

//   Future<List<FriendMapModel>> getFriendsMap() async {
//     final token = await _getToken();

//     final response = await http.get(
//       Uri.parse('$baseUrl/friends-map'),
//       headers: {
//         'Authorization': 'Bearer $token',
//       },
//     );

//     final data = jsonDecode(response.body);

//     if (response.statusCode == 200 && data['success'] == true) {
//       final List list = data['friends'];
//       return list.map((e) => FriendMapModel.fromJson(e)).toList();
//     }

//     return [];
//   }

//   Future<List<FriendMapModel>> searchFriends(String keyword) async {
//     final token = await _getToken();

//     final response = await http.get(
//       Uri.parse('$baseUrl/search-friends?keyword=${Uri.encodeComponent(keyword)}'),
//       headers: {
//         'Authorization': 'Bearer $token',
//       },
//     );

//     final data = jsonDecode(response.body);

//     if (response.statusCode == 200 && data['success'] == true) {
//       final List list = data['friends'];
//       return list.map((e) => FriendMapModel.fromJson(e)).toList();
//     }

//     return [];
//   }
// }



// import 'dart:convert';
// import 'package:http/http.dart' as http;
// import 'package:shared_preferences/shared_preferences.dart';
// import 'friend_map_model.dart';

// class MapService {
//   final String baseUrl = 'http://192.168.2.10:3000/api/map';

//   Future<String?> _getToken() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString('token');
//   }

//   Future<void> updateLocation({
//     required double latitude,
//     required double longitude,
//   }) async {
//     try {
//       final token = await _getToken();

//       final response = await http.post(
//         Uri.parse('$baseUrl/update-location'),
//         headers: {
//           'Content-Type': 'application/json',
//           'Authorization': 'Bearer $token',
//         },
//         body: jsonEncode({
//           'latitude': latitude,
//           'longitude': longitude,
//         }),
//       );

//       if (response.statusCode != 200) {
//         throw Exception('Cập nhật vị trí thất bại: ${response.body}');
//       }
//     } catch (e) {
//       throw Exception('updateLocation error: $e');
//     }
//   }

//   Future<void> setOffline() async {
//     try {
//       final token = await _getToken();

//       final response = await http.post(
//         Uri.parse('$baseUrl/set-offline'),
//         headers: {
//           'Content-Type': 'application/json',
//           'Authorization': 'Bearer $token',
//         },
//       );

//       if (response.statusCode != 200) {
//         throw Exception('Set offline thất bại: ${response.body}');
//       }
//     } catch (e) {
//       throw Exception('setOffline error: $e');
//     }
//   }

//   Future<List<FriendMapModel>> getFriendsMap() async {
//     try {
//       final token = await _getToken();

//       final response = await http.get(
//         Uri.parse('$baseUrl/friends-map'),
//         headers: {
//           'Content-Type': 'application/json',
//           'Authorization': 'Bearer $token',
//         },
//       );

//       final data = jsonDecode(response.body);

//       if (response.statusCode == 200 && data['success'] == true) {
//         final List list = data['friends'] ?? [];
//         return list.map((e) => FriendMapModel.fromJson(e)).toList();
//       }

//       return [];
//     } catch (e) {
//       throw Exception('getFriendsMap error: $e');
//     }
//   }

//   Future<List<FriendMapModel>> searchFriends(String keyword) async {
//     try {
//       final token = await _getToken();

//       final response = await http.get(
//         Uri.parse(
//           '$baseUrl/search-friends?keyword=${Uri.encodeComponent(keyword)}',
//         ),
//         headers: {
//           'Content-Type': 'application/json',
//           'Authorization': 'Bearer $token',
//         },
//       );

//       final data = jsonDecode(response.body);

//       if (response.statusCode == 200 && data['success'] == true) {
//         final List list = data['friends'] ?? [];
//         return list.map((e) => FriendMapModel.fromJson(e)).toList();
//       }

//       return [];
//     } catch (e) {
//       throw Exception('searchFriends error: $e');
//     }
//   }
// }




import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'friend_map_model.dart';

class MapService {
  final String baseUrl = 'http://192.168.2.10:3000/api/map';
  final String socketUrl = 'http://192.168.2.10:3000';

  io.Socket? socket;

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

  void connectSocket(int userId) {
    socket?.disconnect();
    socket?.dispose();

    socket = io.io(
      socketUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .enableForceNew()
          .build(),
    );

    socket!.connect();

    socket!.onConnect((_) {
      debugPrint('MAP SOCKET CONNECTED');
      socket!.emit('join_user_room', userId);
    });

    socket!.onDisconnect((_) {
      debugPrint('MAP SOCKET DISCONNECTED');
    });
  }

  void disconnectSocket() {
    socket?.disconnect();
    socket?.dispose();
    socket = null;
  }

  Future<void> updateLocation({
    required double latitude,
    required double longitude,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/update-location'),
      headers: await _headers(),
      body: jsonEncode({
        'latitude': latitude,
        'longitude': longitude,
      }),
    );

    debugPrint('UPDATE LOCATION STATUS = ${response.statusCode}');
    debugPrint('UPDATE LOCATION BODY = ${response.body}');
  }

  Future<void> setOffline() async {
    final response = await http.post(
      Uri.parse('$baseUrl/set-offline'),
      headers: await _headers(),
    );

    debugPrint('SET OFFLINE STATUS = ${response.statusCode}');
    debugPrint('SET OFFLINE BODY = ${response.body}');
  }

  Future<List<FriendMapModel>> getFriendsMap() async {
    final response = await http.get(
      Uri.parse('$baseUrl/friends-map'),
      headers: await _headers(),
    );

    debugPrint('GET FRIENDS MAP STATUS = ${response.statusCode}');
    debugPrint('GET FRIENDS MAP BODY = ${response.body}');

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      final List list = data['friends'] ?? [];
      return list.map((e) => FriendMapModel.fromJson(e)).toList();
    }

    return [];
  }

  Future<List<FriendMapModel>> searchFriends(String keyword) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/search-friends?keyword=${Uri.encodeComponent(keyword)}',
      ),
      headers: await _headers(),
    );

    debugPrint('SEARCH FRIENDS STATUS = ${response.statusCode}');
    debugPrint('SEARCH FRIENDS BODY = ${response.body}');

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      final List list = data['friends'] ?? [];
      return list.map((e) => FriendMapModel.fromJson(e)).toList();
    }

    return [];
  }
}