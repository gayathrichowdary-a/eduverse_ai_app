
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class ProgressApi {
  static const String _baseUrl = 'http://localhost:8080/api/v1';

  final SupabaseClient _supabase = Supabase.instance.client;

  Future<Map<String, String>> _headers() async {
    final session = _supabase.auth.currentSession;
    final token = session?.accessToken;

    if (token == null || token.isEmpty) {
      throw Exception('Please log in before accessing progress.');
    }

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  dynamic _decodeResponse(http.Response response) {
    final body = jsonDecode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        body is Map ? body['error'] ?? 'Request failed' : 'Request failed',
      );
    }

    return body;
  }

  Map<String, dynamic> _getDataMap(dynamic response) {
    return Map<String, dynamic>.from(response);
  }

  List<Map<String, dynamic>> _getDataList(dynamic response) {
    return List<Map<String, dynamic>>.from(response);
  }

  // 1. Get student progress for a course
  Future<Map<String, dynamic>?> getStudentProgress({
    required String studentId,
    required String courseId,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/progress/course/$courseId',
    ).replace(
      queryParameters: {'student_id': studentId},
    );

    final response = await http.get(
      uri,
      headers: await _headers(),
    );

    // Backend returns 404 when no progress record exists.
    if (response.statusCode == 404) {
      return null;
    }

    return _getDataMap(_decodeResponse(response));
  }

  // 2. Get progress across all courses for a student
  Future<List<Map<String, dynamic>>> getAllStudentProgress(
    String studentId,
  ) async {
    final uri = Uri.parse(
      '$_baseUrl/progress/student',
    ).replace(
      queryParameters: {'student_id': studentId},
    );

    final response = await http.get(
      uri,
      headers: await _headers(),
    );

    return _getDataList(_decodeResponse(response));
  }

  // 3. Create initial progress record
  Future<Map<String, dynamic>> createProgress({
    required String studentId,
    required String courseId,
    int totalLessons = 0,
  }) async {
    if (totalLessons < 0) {
      throw ArgumentError(
        'Total lessons cannot be negative.',
      );
    }

    final response = await http.post(
      Uri.parse('$_baseUrl/progress/'),
      headers: await _headers(),
      body: jsonEncode({
        'student_id': studentId,
        'course_id': courseId,
        'total_lessons': totalLessons,
      }),
    );

    return _getDataMap(_decodeResponse(response));
  }

  // 4. Update lesson progress
  Future<Map<String, dynamic>> updateProgress({
    required String studentId,
    required String courseId,
    required int completedLessons,
    required int totalLessons,
  }) async {
    if (totalLessons < 0 ||
        completedLessons < 0 ||
        completedLessons > totalLessons) {
      throw ArgumentError(
        'Invalid lesson progress values.',
      );
    }

    final uri = Uri.parse(
      '$_baseUrl/progress/course/$courseId',
    ).replace(
      queryParameters: {'student_id': studentId},
    );

    final response = await http.put(
      uri,
      headers: await _headers(),
      body: jsonEncode({
        'completed_lessons': completedLessons,
        'total_lessons': totalLessons,
      }),
    );

    return _getDataMap(_decodeResponse(response));
  }

  // 5. Save student quiz result
  Future<Map<String, dynamic>> saveQuizResult({
    required String studentId,
    required String courseId,
    required int score,
  }) async {
    if (score < 0) {
      throw ArgumentError(
        'Score cannot be negative.',
      );
    }

    final response = await http.post(
      Uri.parse('$_baseUrl/progress/result'),
      headers: await _headers(),
      body: jsonEncode({
        'student_id': studentId,
        'course_id': courseId,
        'score': score,
      }),
    );

    return _getDataMap(_decodeResponse(response));
  }

  // 6. Get student results for a course
  Future<Map<String, dynamic>?> getStudentResult({
    required String studentId,
    required String courseId,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/progress/result/$courseId',
    ).replace(
      queryParameters: {'student_id': studentId},
    );

    final response = await http.get(
      uri,
      headers: await _headers(),
    );

    // Backend returns 404 when no result exists.
    if (response.statusCode == 404) {
      return null;
    }

    return _getDataMap(_decodeResponse(response));
  }
}
