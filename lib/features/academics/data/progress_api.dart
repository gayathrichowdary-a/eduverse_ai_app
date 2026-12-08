
import 'package:supabase_flutter/supabase_flutter.dart';

class ProgressApi {
  final SupabaseClient _supabase = Supabase.instance.client;

  // 1. Get student progress for a course
  Future<Map<String, dynamic>?> getStudentProgress({
    required String studentId,
    required String courseId,
  }) async {
    final response = await _supabase
        .from('results_progress')
        .select()
        .eq('student_id', studentId)
        .eq('course_id', courseId)
        .maybeSingle();

    return response;
  }

  // 2. Get progress across all courses for a student
  Future<List<Map<String, dynamic>>> getAllStudentProgress(
    String studentId,
  ) async {
    final response = await _supabase
        .from('results_progress')
        .select()
        .eq('student_id', studentId)
        .order('updated_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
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

    final response = await _supabase
        .from('results_progress')
        .insert({
          'student_id': studentId,
          'course_id': courseId,
          'total_lessons': totalLessons,
          'completed_lessons': 0,
          'progress_percentage': 0,
        })
        .select()
        .single();

    return response;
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

    final double percentage = totalLessons == 0
        ? 0.0
        : (completedLessons / totalLessons) * 100;

    final String now =
        DateTime.now().toUtc().toIso8601String();

    final response = await _supabase
        .from('results_progress')
        .update({
          'completed_lessons': completedLessons,
          'total_lessons': totalLessons,
          'progress_percentage': percentage,
          'last_accessed_at': now,
          'completed_at':
              completedLessons == totalLessons &&
                      totalLessons > 0
                  ? now
                  : null,
          'updated_at': now,
        })
        .eq('student_id', studentId)
        .eq('course_id', courseId)
        .select()
        .single();

    return response;
  }

  // 5. Save student quiz result
  // Stores the latest score for the course.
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

    final String now =
        DateTime.now().toUtc().toIso8601String();

    final response = await _supabase
        .from('results_progress')
        .update({
          'score': score,
          'last_accessed_at': now,
          'updated_at': now,
        })
        .eq('student_id', studentId)
        .eq('course_id', courseId)
        .select()
        .single();

    return response;
  }

  // 6. Get student results for a course
  Future<Map<String, dynamic>?> getStudentResult({
    required String studentId,
    required String courseId,
  }) async {
    final response = await _supabase
        .from('results_progress')
        .select(
          'id, student_id, course_id, score, '
          'progress_percentage, completed_lessons, '
          'total_lessons, completed_at',
        )
        .eq('student_id', studentId)
        .eq('course_id', courseId)
        .maybeSingle();

    return response;
  }
}
