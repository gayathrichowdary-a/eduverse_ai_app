
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class SubmissionsApi {
  static const String _baseUrl = 'http://localhost:8080/api/v1';

  final SupabaseClient _supabase = Supabase.instance.client;

  Future<Map<String, String>> _headers() async {
    final session = _supabase.auth.currentSession;
    final token = session?.accessToken;

    if (token == null || token.isEmpty) {
      throw Exception('Please log in before accessing submissions.');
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
    return Map<String, dynamic>.from(response['data']);
  }

  List<Map<String, dynamic>> _getDataList(dynamic response) {
    return List<Map<String, dynamic>>.from(response['data']);
  }

  // 1. Submit an assignment
  Future<Map<String, dynamic>> createSubmission({
    required String assignmentId,
    required String studentId,
    String? content,
    String? fileUrl,
  }) async {
    if ((content == null || content.trim().isEmpty) &&
        (fileUrl == null || fileUrl.trim().isEmpty)) {
      throw ArgumentError('Provide assignment content or a file URL.');
    }

    final response = await http.post(
      Uri.parse('$_baseUrl/submissions'),
      headers: await _headers(),
      body: jsonEncode({
        'assignment_id': assignmentId,
        'content': content,
        'file_url': fileUrl,
      }),
    );

    return _getDataMap(_decodeResponse(response));
  }

  // 2. Get all submissions for an assignment
  Future<List<Map<String, dynamic>>> getAssignmentSubmissions(
    String assignmentId,
  ) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/submissions/assignment/$assignmentId'),
      headers: await _headers(),
    );

    return _getDataList(_decodeResponse(response));
  }

  // 3. Get all submissions by a student
  Future<List<Map<String, dynamic>>> getStudentSubmissions(
    String studentId,
  ) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/submissions/student/$studentId'),
      headers: await _headers(),
    );

    return _getDataList(_decodeResponse(response));
  }

  // 4. Get a submission by ID
  Future<Map<String, dynamic>> getSubmissionById(
    String submissionId,
  ) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/submissions/$submissionId'),
      headers: await _headers(),
    );

    return _getDataMap(_decodeResponse(response));
  }

  // 5. Update submission content or file
  Future<Map<String, dynamic>> updateSubmission({
    required String submissionId,
    String? content,
    String? fileUrl,
  }) async {
    final Map<String, dynamic> updates = {};

    if (content != null) {
      updates['content'] = content;
    }

    if (fileUrl != null) {
      updates['file_url'] = fileUrl;
    }

    if (updates.isEmpty) {
      throw ArgumentError('Provide at least one field to update.');
    }

    final response = await http.put(
      Uri.parse('$_baseUrl/submissions/$submissionId'),
      headers: await _headers(),
      body: jsonEncode(updates),
    );

    // Backend returns a success message, not the updated submission.
    return Map<String, dynamic>.from(_decodeResponse(response));
  }

  // 6. Grade a student's submission
  Future<Map<String, dynamic>> gradeSubmission({
    required String submissionId,
    required int score,
    String? feedback,
  }) async {
    if (score < 0) {
      throw ArgumentError('Score cannot be negative.');
    }

    final response = await http.put(
      Uri.parse('$_baseUrl/submissions/$submissionId/grade'),
      headers: await _headers(),
      body: jsonEncode({
        'score': score,
        'feedback': feedback,
      }),
    );

    // Backend returns a success message, not the graded submission.
    return Map<String, dynamic>.from(_decodeResponse(response));
  }

  // 7. Delete a submission
  Future<void> deleteSubmission(String submissionId) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/submissions/$submissionId'),
      headers: await _headers(),
    );

    _decodeResponse(response);
  }
}
