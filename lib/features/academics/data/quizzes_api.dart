
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class QuizzesApi {
  static const String _baseUrl = 'http://localhost:8080/api/v1';

  final SupabaseClient _supabase = Supabase.instance.client;

  Future<Map<String, String>> _headers() async {
    final session = _supabase.auth.currentSession;
    final token = session?.accessToken;

    if (token == null || token.isEmpty) {
      throw Exception('Please log in before accessing quizzes.');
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

  // 1. Get quiz questions for students (without correct answers)
  Future<List<Map<String, dynamic>>> getStudentQuizQuestions(
    String courseId,
  ) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/quizzes/course/$courseId/questions'),
      headers: await _headers(),
    );

    return _getDataList(_decodeResponse(response));
  }

  // 2. Get quiz questions for teachers (includes correct answers)
  Future<List<Map<String, dynamic>>> getTeacherQuizQuestions(
    String courseId,
  ) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/quizzes/course/$courseId/teacher'),
      headers: await _headers(),
    );

    return _getDataList(_decodeResponse(response));
  }

  // 3. Get a single question for a student
  Future<Map<String, dynamic>> getStudentQuestionById(
    String questionId,
  ) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/quizzes/questions/$questionId'),
      headers: await _headers(),
    );

    return _getDataMap(_decodeResponse(response));
  }

  // 4. Get a single question for a teacher
  Future<Map<String, dynamic>> getTeacherQuestionById(
    String questionId,
  ) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/quizzes/questions/$questionId/teacher'),
      headers: await _headers(),
    );

    return _getDataMap(_decodeResponse(response));
  }

  // 5. Add a new quiz question
  Future<Map<String, dynamic>> createQuestion({
    required String courseId,
    required String question,
    required String optionA,
    required String optionB,
    required String optionC,
    required String optionD,
    required String correctOption,
    int marks = 1,
    required int questionOrder,
  }) async {
    final normalizedOption = correctOption.trim().toUpperCase();

    if (question.trim().isEmpty ||
        optionA.trim().isEmpty ||
        optionB.trim().isEmpty ||
        optionC.trim().isEmpty ||
        optionD.trim().isEmpty) {
      throw ArgumentError(
        'Question and all four options are required.',
      );
    }

    if (!['A', 'B', 'C', 'D'].contains(normalizedOption)) {
      throw ArgumentError(
        'Correct option must be A, B, C, or D.',
      );
    }

    if (marks <= 0 || questionOrder <= 0) {
      throw ArgumentError(
        'Marks and question order must be positive.',
      );
    }

    final response = await http.post(
      Uri.parse('$_baseUrl/quizzes/questions'),
      headers: await _headers(),
      body: jsonEncode({
        'course_id': courseId,
        'question': question.trim(),
        'option_a': optionA.trim(),
        'option_b': optionB.trim(),
        'option_c': optionC.trim(),
        'option_d': optionD.trim(),
        'correct_option': normalizedOption,
        'marks': marks,
        'question_order': questionOrder,
      }),
    );

    return _getDataMap(_decodeResponse(response));
  }

  // 6. Update an existing quiz question
  Future<Map<String, dynamic>> updateQuestion({
    required String questionId,
    String? question,
    String? optionA,
    String? optionB,
    String? optionC,
    String? optionD,
    String? correctOption,
    int? marks,
    int? questionOrder,
  }) async {
    final Map<String, dynamic> updates = {};

    if (question != null) {
      if (question.trim().isEmpty) {
        throw ArgumentError('Question cannot be empty.');
      }
      updates['question'] = question.trim();
    }

    if (optionA != null) {
      if (optionA.trim().isEmpty) {
        throw ArgumentError('Option A cannot be empty.');
      }
      updates['option_a'] = optionA.trim();
    }

    if (optionB != null) {
      if (optionB.trim().isEmpty) {
        throw ArgumentError('Option B cannot be empty.');
      }
      updates['option_b'] = optionB.trim();
    }

    if (optionC != null) {
      if (optionC.trim().isEmpty) {
        throw ArgumentError('Option C cannot be empty.');
      }
      updates['option_c'] = optionC.trim();
    }

    if (optionD != null) {
      if (optionD.trim().isEmpty) {
        throw ArgumentError('Option D cannot be empty.');
      }
      updates['option_d'] = optionD.trim();
    }

    if (correctOption != null) {
      final normalizedOption = correctOption.trim().toUpperCase();

      if (!['A', 'B', 'C', 'D'].contains(normalizedOption)) {
        throw ArgumentError(
          'Correct option must be A, B, C, or D.',
        );
      }

      updates['correct_option'] = normalizedOption;
    }

    if (marks != null) {
      if (marks <= 0) {
        throw ArgumentError('Marks must be positive.');
      }
      updates['marks'] = marks;
    }

    if (questionOrder != null) {
      if (questionOrder <= 0) {
        throw ArgumentError(
          'Question order must be positive.',
        );
      }
      updates['question_order'] = questionOrder;
    }

    if (updates.isEmpty) {
      throw ArgumentError(
        'Provide at least one field to update.',
      );
    }

    final response = await http.put(
      Uri.parse('$_baseUrl/quizzes/questions/$questionId'),
      headers: await _headers(),
      body: jsonEncode(updates),
    );

    // Backend returns a success message, not the updated question.
    return Map<String, dynamic>.from(_decodeResponse(response));
  }

  // 7. Delete a quiz question
  Future<void> deleteQuestion(String questionId) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/quizzes/questions/$questionId'),
      headers: await _headers(),
    );

    _decodeResponse(response);
  }
}
