import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/attendance_models.dart';

class FaceApiService {
  Future<Map<String, dynamic>> checkHealth() async {
    final config = await AppConfig.load();
    final uri = Uri.parse('${config.baseUrl}/health');
    final resp = await http.get(uri).timeout(const Duration(seconds: 8));
    if (resp.statusCode == 200) {
      return jsonDecode(resp.body) as Map<String, dynamic>;
    }
    throw Exception('Server returned HTTP ${resp.statusCode}');
  }

  Future<String> enrollUser({
    required String userId,
    required String fullName,
    required File imageFile,
  }) async {
    final config = await AppConfig.load();
    final uri = Uri.parse('${config.baseUrl}/enroll');

    final request = http.MultipartRequest('POST', uri)
      ..fields['user_id'] = userId.trim()
      ..fields['full_name'] = fullName.trim()
      ..files.add(await http.MultipartFile.fromPath('image', imageFile.path));

    final streamed = await request.send().timeout(const Duration(seconds: 25));
    final body = await streamed.stream.bytesToString();
    final data = _safeJsonDecode(body);

    if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
      return 'Enrolled ${data['user']?['full_name'] ?? fullName}.';
    }
    throw Exception(data['detail']?.toString() ?? 'Enrollment failed.');
  }

  Future<AttendanceResponse> markAttendance({
    required File imageFile,
    required double latitude,
    required double longitude,
    required double targetLat,
    required double targetLng,
    String? userId,
  }) async {
    final config = await AppConfig.load();
    final uri = Uri.parse('${config.baseUrl}/mark-attendance');

    final request = http.MultipartRequest('POST', uri)
      ..fields['latitude'] = latitude.toString()
      ..fields['longitude'] = longitude.toString()
      ..fields['target_lat'] = targetLat.toString()
      ..fields['target_lng'] = targetLng.toString()
      ..files.add(await http.MultipartFile.fromPath('image', imageFile.path));

    if (userId != null && userId.trim().isNotEmpty) {
      request.fields['user_id'] = userId.trim();
    }

    final streamed = await request.send().timeout(const Duration(seconds: 25));
    final body = await streamed.stream.bytesToString();
    final data = _safeJsonDecode(body);

    if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
      final recJson = data['attendance'] as Map<String, dynamic>?;
      return AttendanceResponse(
        success: true,
        message: data['message']?.toString() ?? 'Attendance marked.',
        record: recJson != null ? AttendanceRecord.fromJson(recJson) : null,
      );
    }

    return AttendanceResponse(
      success: false,
      message: data['detail']?.toString() ?? 'Attendance failed (HTTP ${streamed.statusCode}).',
    );
  }

  Future<List<AttendanceRecord>> fetchHistory({int limit = 50}) async {
    final config = await AppConfig.load();
    final uri = Uri.parse('${config.baseUrl}/attendance?limit=$limit');
    final resp = await http.get(uri).timeout(const Duration(seconds: 10));
    if (resp.statusCode != 200) {
      throw Exception('Failed to load attendance history.');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final list = (data['records'] as List<dynamic>? ?? []);
    return list
        .map((e) => AttendanceRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Map<String, dynamic> _safeJsonDecode(String raw) {
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return {'detail': raw};
    }
  }
}
