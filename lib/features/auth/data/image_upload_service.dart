import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ImageUploadService {
  // ĐỔI 2 giá trị này theo Cloudinary của bạn
  static const String cloudName = 'dj6vnkedr';
  static const String uploadPreset = 'flutter_avatar';

  Future<String?> uploadImage(File imageFile) async {
    try {
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
      );

      final request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = uploadPreset
        ..files.add(
          await http.MultipartFile.fromPath('file', imageFile.path),
        );

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      debugPrint('UPLOAD IMAGE STATUS = ${response.statusCode}');
      debugPrint('UPLOAD IMAGE BODY = $responseBody');

      final data = jsonDecode(responseBody);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return data['secure_url'];
      }

      return null;
    } catch (e) {
      debugPrint('uploadImage error: $e');
      return null;
    }
  }
}