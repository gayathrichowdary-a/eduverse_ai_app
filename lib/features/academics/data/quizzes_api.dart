
import 'package:supabase_flutter/supabase_flutter.dart';

class QuizzesApi {
  final SupabaseClient _supabase = Supabase.instance.client;

  // 1. Get quiz questions for students
  // Correct answers are not included.
  Future<List<Map<String, dynamic>>> getStudentQuizQuestions(
    String courseId,
  ) async {
    final response = await _supabase
        .from('quizzes_questions')
        .select(
          'id, course_id, question, option_a, option_b, '
          'option_c, option_d, marks, question_order, created_at',
        )
        .eq('course_id', courseId)
        .order('question_order');

    return List<Map<String, dynamic>>.from(response);
  }

  // 2. Get quiz questions for teachers
  // Includes correct answers.
  Future<List<Map<String, dynamic>>> getTeacherQuizQuestions(
    String courseId,
  ) async {
    final response = await _supabase
        .from('quizzes_questions')
        .select()
        .eq('course_id', courseId)
        .order('question_order');

    return List<Map<String, dynamic>>.from(response);
  }

  // 3. Get a single question for a student
  // Does not expose the correct answer.
  Future<Map<String, dynamic>> getStudentQuestionById(
    String questionId,
  ) async {
    final response = await _supabase
        .from('quizzes_questions')
        .select(
          'id, course_id, question, option_a, option_b, '
          'option_c, option_d, marks, question_order, created_at',
        )
        .eq('id', questionId)
        .single();

    return response;
  }

  // 4. Get a single question for a teacher
  // Includes the correct answer.
  Future<Map<String, dynamic>> getTeacherQuestionById(
    String questionId,
  ) async {
    final response = await _supabase
        .from('quizzes_questions')
        .select()
        .eq('id', questionId)
        .single();

    return response;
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

    final response = await _supabase
        .from('quizzes_questions')
        .insert({
          'course_id': courseId,
          'question': question.trim(),
          'option_a': optionA.trim(),
          'option_b': optionB.trim(),
          'option_c': optionC.trim(),
          'option_d': optionD.trim(),
          'correct_option': normalizedOption,
          'marks': marks,
          'question_order': questionOrder,
        })
        .select()
        .single();

    return response;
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

    final response = await _supabase
        .from('quizzes_questions')
        .update(updates)
        .eq('id', questionId)
        .select()
        .single();

    return response;
  }

  // 7. Delete a quiz question
  Future<void> deleteQuestion(String questionId) async {
    await _supabase
        .from('quizzes_questions')
        .delete()
        .eq('id', questionId);
  }
}
