
import 'package:supabase_flutter/supabase_flutter.dart';

class AssignmentsApi {
  final SupabaseClient _supabase = Supabase.instance.client;

  // 1. Get all assignments for a course
  Future<List<Map<String, dynamic>>> getAssignments(
    String courseId,
  ) async {
    final response = await _supabase
        .from('assignments')
        .select()
        .eq('course_id', courseId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }

  // 2. Get a single assignment by ID
  Future<Map<String, dynamic>> getAssignmentById(
    String assignmentId,
  ) async {
    final response = await _supabase
        .from('assignments')
        .select()
        .eq('id', assignmentId)
        .single();

    return response;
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
      throw ArgumentError(
        'Maximum score must be greater than zero.',
      );
    }

    if (title.trim().isEmpty) {
      throw ArgumentError('Assignment title cannot be empty.');
    }

    final response = await _supabase
        .from('assignments')
        .insert({
          'course_id': courseId,
          'instructor_id': instructorId,
          'title': title.trim(),
          'description': description,
          'due_at': dueAt?.toUtc().toIso8601String(),
          'max_score': maxScore,
        })
        .select()
        .single();

    return response;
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
        throw ArgumentError(
          'Maximum score must be greater than zero.',
        );
      }
      updates['max_score'] = maxScore;
    }

    if (updates.isEmpty) {
      throw ArgumentError(
        'Provide at least one field to update.',
      );
    }

    updates['updated_at'] =
        DateTime.now().toUtc().toIso8601String();

    final response = await _supabase
        .from('assignments')
        .update(updates)
        .eq('id', assignmentId)
        .select()
        .single();

    return response;
  }

  // 5. Delete an assignment
  Future<void> deleteAssignment(String assignmentId) async {
    await _supabase
        .from('assignments')
        .delete()
        .eq('id', assignmentId);
  }

  // 6. Get all assignments created by an instructor
  Future<List<Map<String, dynamic>>> getInstructorAssignments(
    String instructorId,
  ) async {
    final response = await _supabase
        .from('assignments')
        .select()
        .eq('instructor_id', instructorId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }
}
