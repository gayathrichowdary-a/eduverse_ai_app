
import 'package:supabase_flutter/supabase_flutter.dart';

class SubmissionsApi {
  final SupabaseClient _supabase = Supabase.instance.client;

  // 1. Submit an assignment
  Future<Map<String, dynamic>> createSubmission({
    required String assignmentId,
    required String studentId,
    String? content,
    String? fileUrl,
  }) async {
    if ((content == null || content.trim().isEmpty) &&
        (fileUrl == null || fileUrl.trim().isEmpty)) {
      throw ArgumentError(
        'Provide assignment content or a file URL.',
      );
    }

    final response = await _supabase
        .from('submissions')
        .insert({
          'assignment_id': assignmentId,
          'student_id': studentId,
          'content': content,
          'file_url': fileUrl,
        })
        .select()
        .single();

    return response;
  }

  // 2. Get all submissions for an assignment
  Future<List<Map<String, dynamic>>> getAssignmentSubmissions(
    String assignmentId,
  ) async {
    final response = await _supabase
        .from('submissions')
        .select()
        .eq('assignment_id', assignmentId)
        .order('submitted_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  // 3. Get all submissions by a student
  Future<List<Map<String, dynamic>>> getStudentSubmissions(
    String studentId,
  ) async {
    final response = await _supabase
        .from('submissions')
        .select()
        .eq('student_id', studentId)
        .order('submitted_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  // 4. Get a submission by ID
  Future<Map<String, dynamic>> getSubmissionById(
    String submissionId,
  ) async {
    final response = await _supabase
        .from('submissions')
        .select()
        .eq('id', submissionId)
        .single();

    return response;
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
      throw ArgumentError(
        'Provide at least one field to update.',
      );
    }

    final response = await _supabase
        .from('submissions')
        .update(updates)
        .eq('id', submissionId)
        .select()
        .single();

    return response;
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

    // Get the assignment's maximum score
    final submission = await _supabase
        .from('submissions')
        .select('assignment_id')
        .eq('id', submissionId)
        .single();

    final assignment = await _supabase
        .from('assignments')
        .select('max_score')
        .eq('id', submission['assignment_id'])
        .single();

    final int maxScore = assignment['max_score'] as int;

    if (score > maxScore) {
      throw ArgumentError(
        'Score cannot exceed the maximum score of $maxScore.',
      );
    }

    final response = await _supabase
        .from('submissions')
        .update({
          'score': score,
          'feedback': feedback,
          'graded_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', submissionId)
        .select()
        .single();

    return response;
  }

  // 7. Delete a submission
  Future<void> deleteSubmission(String submissionId) async {
    await _supabase
        .from('submissions')
        .delete()
        .eq('id', submissionId);
  }
}
