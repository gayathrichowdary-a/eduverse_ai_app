
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class AssignmentsApi {
  static const String _baseUrl = 'http://localhost:8080/api/v1';

  final SupabaseClient _supabase = Supabase.instance.client;

  Future<Map<String, String>> _headers() async {
    final session = _supabase.auth.currentSession;
    final token = session?.accessToken;

    if (token == null || token.isEmpty) {
      throw Exception('Please log in before accessing assignments.');
    }

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  dynamic _decodeResponse(http.Response response) {
    final body = jsonDecode(response.body);

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw Exception(
        body is Map
            ? body['error'] ?? 'Request failed'
            : 'Request failed',
      );
    }

    return body;
  }

  // 1. Get all assignments for a course
  Future<List<Map<String, dynamic>>> getAssignments(
    String courseId,
  ) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/assignments')
          .replace(queryParameters: {'course_id': courseId}),
      headers: await _headers(),
    );

    final body = _decodeResponse(response);
    return List<Map<String, dynamic>>.from(body['data']);
  }

  // 2. Get a single assignment by ID
  Future<Map<String, dynamic>> getAssignmentById(
    String assignmentId,
  ) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/assignments/$assignmentId'),
      headers: await _headers(),
    );

    final body = _decodeResponse(response);
    return Map<String, dynamic>.from(body['data']);
  }

  // 3. Create a new assignment
  Future<Map<String, dynamic>> createAssignment({
    required String courseId,
    required String instructorId,
    required String title,
    String? description,
    DateTime? dueAt,
    int maxScore = 100,
  }) async {
    if (maxScore <= 0) {
      throw ArgumentError('Maximum score must be greater than zero.');
    }

    if (title.trim().isEmpty) {
      throw ArgumentError('Assignment title cannot be empty.');
    }

    final response = await http.post(
      Uri.parse('$_baseUrl/assignments'),
      headers: await _headers(),
      body: jsonEncode({
        'course_id': courseId,
        'title': title.trim(),
        'description': description,
        'due_at': dueAt?.toUtc().toIso8601String(),
        'max_score': maxScore,
      }),
    );

    final body = _decodeResponse(response);
    return Map<String, dynamic>.from(body['data']);
  }

  // 4. Update an existing assignment
  Future<Map<String, dynamic>> updateAssignment({
    required String assignmentId,
    String? title,
    String? description,
    DateTime? dueAt,
    int? maxScore,
  }) async {
    final Map<String, dynamic> updates = {};

    if (title != null) {
      if (title.trim().isEmpty) {
        throw ArgumentError('Assignment title cannot be empty.');
      }
      updates['title'] = title.trim();
    }

    if (description != null) {
      updates['description'] = description;
    }

    if (dueAt != null) {
      updates['due_at'] = dueAt.toUtc().toIso8601String();
    }

    if (maxScore != null) {
      if (maxScore <= 0) {
        throw ArgumentError('Maximum score must be greater than zero.');
      }
      updates['max_score'] = maxScore;
    }

    if (updates.isEmpty) {
      throw ArgumentError('Provide at least one field to update.');
    }

    final response = await http.put(
      Uri.parse('$_baseUrl/assignments/$assignmentId'),
      headers: await _headers(),
      body: jsonEncode(updates),
    );

    // The Go update endpoint returns a message, not the updated row.
    return Map<String, dynamic>.from(_decodeResponse(response));
  }

  // 5. Delete an assignment
  Future<void> deleteAssignment(String assignmentId) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/assignments/$assignmentId'),
      headers: await _headers(),
    );

    _decodeResponse(response);
  }

  // 6. Get all assignments created by an instructor
  Future<List<Map<String, dynamic>>> getInstructorAssignments(
    String instructorId,
  ) async {
    final response = await http.get(
      Uri.parse(
        '$_baseUrl/assignments/instructor/$instructorId',
      ),
      headers: await _headers(),
    );

    final body = _decodeResponse(response);
    return List<Map<String, dynamic>>.from(body['data']);
  }
}
