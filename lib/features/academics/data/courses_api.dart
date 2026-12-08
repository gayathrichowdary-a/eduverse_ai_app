
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class CoursesApi {
  static const String _baseUrl = 'http://localhost:8080/api/v1';

  final SupabaseClient _supabase = Supabase.instance.client;

  Future<Map<String, String>> _headers() async {
    final token = _supabase.auth.currentSession?.accessToken;

    if (token == null || token.isEmpty) {
      throw Exception('Please log in before accessing courses.');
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
        body is Map
            ? body['error'] ?? 'Request failed'
            : 'Request failed',
      );
    }

    return body;
  }

  // Fetch courses from the Go backend.
  Future<List<Map<String, dynamic>>> getCourses() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/courses'),
      headers: await _headers(),
    );

    final body = _decodeResponse(response);

    return List<Map<String, dynamic>>.from(body['data']);
  }

  // Create a course through the Go backend.
  Future<Map<String, dynamic>> createCourse({
    required String title,
    String description = '',
  }) async {
    if (title.trim().isEmpty) {
      throw ArgumentError('Course name cannot be empty.');
    }

    final response = await http.post(
      Uri.parse('$_baseUrl/courses'),
      headers: await _headers(),
      body: jsonEncode({
        'title': title.trim(),
        'description': description.trim(),
      }),
    );

    final body = _decodeResponse(response);

    return Map<String, dynamic>.from(body['course']);
  }
}

