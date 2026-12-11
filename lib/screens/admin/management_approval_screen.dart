
import 'package:flutter/material.dart';

enum ContentStatus {
  pending,
  approved,
  changesRequested,
  rejected,
  finalised,
}

class ContentSubmission {
  final String id;
  final String title;
  final String subject;
  final String className;
  final String teacher;
  final String type;
  final String description;
  final String videoUrl;

  ContentStatus status;
  String feedback;

  ContentSubmission({
    required this.id,
    required this.title,
    required this.subject,
    required this.className,
    required this.teacher,
    required this.type,
    required this.description,
    this.videoUrl = '',
    this.status = ContentStatus.pending,
    this.feedback = '',
  });
}

class ManagementApprovalScreen extends StatefulWidget {
  const ManagementApprovalScreen({super.key});

  @override
  State<ManagementApprovalScreen> createState() =>
      _ManagementApprovalScreenState();
}

class _ManagementApprovalScreenState
    extends State<ManagementApprovalScreen> {
  static const Color navy = Color(0xFF0B2F63);
  static const Color background = Color(0xFFF6F5FD);
  static const Color subtitle = Color(0xFF7B8798);

  String selectedFilter = 'All';

  // Sample entries for demonstrating the approval workflow.
  // Replace these with Supabase submissions during backend integration.
  final List<ContentSubmission> submissions = [
    ContentSubmission(
      id: 'SUB-001',
      title: 'Introduction to Algebra',
      subject: 'Mathematics',
      className: 'Class 9',
      teacher: 'Anita Sharma',
      type: 'Video',
      description: 'An introductory lesson covering basic algebra concepts.',
      videoUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
    ),
    ContentSubmission(
      id: 'SUB-002',
      title: 'Laws of Motion',
      subject: 'Physics',
      className: 'Class 10',
      teacher: 'Rahul Kumar',
      type: 'Text Lesson',
      description: 'A lesson explaining Newton’s three laws of motion.',
    ),
    ContentSubmission(
      id: 'SUB-003',
      title: 'Chemical Reactions',
      subject: 'Chemistry',
      className: 'Class 9',
      teacher: 'Priya Reddy',
      type: 'Video',
      description: 'An educational video about chemical reactions.',
      videoUrl: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      status: ContentStatus.approved,
    ),
  ];

  List<ContentSubmission> get filteredSubmissions {
    if (selectedFilter == 'All') {
      return submissions;
    }

    return submissions.where((item) {
      return _statusLabel(item.status) == selectedFilter;
    }).toList();
  }

  String _statusLabel(ContentStatus status) {
    switch (status) {
      case ContentStatus.pending:
        return 'Pending';
      case ContentStatus.approved:
        return 'Approved - Awaiting Finalisation';
      case ContentStatus.changesRequested:
        return 'Changes Requested';
      case ContentStatus.rejected:
        return 'Rejected';
      case ContentStatus.finalised:
        return 'Finalised';
    }
  }

  Color _statusColor(ContentStatus status) {
    switch (status) {
      case ContentStatus.pending:
        return const Color(0xFFF0A629);
      case ContentStatus.approved:
        return const Color(0xFF2879C7);
      case ContentStatus.changesRequested:
        return const Color(0xFF9B59B6);
      case ContentStatus.rejected:
        return const Color(0xFFE05252);
      case ContentStatus.finalised:
        return const Color(0xFF38A169);
    }
  }

  void _updateStatus(
    ContentSubmission submission,
    ContentStatus status, {
    String feedback = '',
  }) {
    setState(() {
      submission.status = status;
      submission.feedback = feedback;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          status == ContentStatus.approved
              ? 'Content approved. Final confirmation is still required.'
              : status == ContentStatus.finalised
                  ? 'Content successfully finalised.'
                  : status == ContentStatus.rejected
                      ? 'Submission rejected.'
                      : status == ContentStatus.changesRequested
                          ? 'Changes requested from the teacher.'
                          : 'Submission updated.',
        ),
      ),
    );
  }

  Future<String?> _getFeedback(String title) async {
    final controller = TextEditingController();

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Enter the reason or instructions...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final value = controller.text.trim();
                if (value.isEmpty) return;
                Navigator.pop(dialogContext, value);
              },
              child: const Text('Submit'),
            ),
          ],
        );
      },
    );

    controller.dispose();
    return result;
  }

  Future<void> _requestChanges(ContentSubmission submission) async {
    final feedback = await _getFeedback('Request Changes');

    if (!mounted || feedback == null) return;

    _updateStatus(
      submission,
      ContentStatus.changesRequested,
      feedback: feedback,
    );
  }

  Future<void> _rejectSubmission(ContentSubmission submission) async {
    final feedback = await _getFeedback('Rejection Reason');

    if (!mounted || feedback == null) return;

    _updateStatus(
      submission,
      ContentStatus.rejected,
      feedback: feedback,
    );
  }

  Future<void> _finaliseSubmission(ContentSubmission submission) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Final Confirmation'),
        content: const Text(
          'Are you sure you want to finalise this content? '
          'It will be marked as ready for publishing.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm Finalisation'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    _updateStatus(submission, ContentStatus.finalised);
  }

  void _showSubmissionDetails(ContentSubmission submission) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            submission.title,
            style: const TextStyle(
              color: navy,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _detailRow('Submission ID', submission.id),
                _detailRow('Teacher', submission.teacher),
                _detailRow('Subject', submission.subject),
                _detailRow('Class', submission.className),
                _detailRow('Content Type', submission.type),
                const SizedBox(height: 12),
                const Text(
                  'Description',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 5),
                Text(submission.description),
                if (submission.videoUrl.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Video URL',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  SelectableText(
                    submission.videoUrl,
                    style: const TextStyle(color: Colors.blue),
                  ),
                ],
                if (submission.feedback.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Management Feedback',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  Text(submission.feedback),
                ],
                const SizedBox(height: 12),
                const Text(
                  'Current Status',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                Text(
                  _statusLabel(submission.status),
                  style: TextStyle(
                    color: _statusColor(submission.status),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
            if (submission.status == ContentStatus.pending) ...[
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  _requestChanges(submission);
                },
                child: const Text('Request Changes'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  _rejectSubmission(submission);
                },
                child: const Text(
                  'Reject',
                  style: TextStyle(color: Colors.red),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  _updateStatus(
                    submission,
                    ContentStatus.approved,
                  );
                },
                child: const Text('Approve'),
              ),
            ],
            if (submission.status == ContentStatus.approved)
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  _finaliseSubmission(submission);
                },
                child: const Text('Finalise'),
              ),
          ],
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(
                color: subtitle,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: navy,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(
    String title,
    int count,
    Color color,
    IconData icon,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 23),
            const SizedBox(height: 9),
            Text(
              '$count',
              style: const TextStyle(
                color: navy,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              title,
              style: const TextStyle(
                color: subtitle,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmissionCard(ContentSubmission submission) {
    final color = _statusColor(submission.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE6E2F7)),
        boxShadow: [
          BoxShadow(
            color: navy.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFFEAF2FC),
                child: Icon(
                  submission.type == 'Video'
                      ? Icons.play_circle_fill
                      : Icons.menu_book_rounded,
                  color: navy,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      submission.title,
                      style: const TextStyle(
                        color: navy,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${submission.subject} • ${submission.className}',
                      style: const TextStyle(
                        color: subtitle,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.circle,
                color: color,
                size: 11,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Uploaded by ${submission.teacher}',
            style: const TextStyle(
              color: subtitle,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 9),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _statusLabel(submission.status),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _showSubmissionDetails(submission),
              icon: const Icon(Icons.visibility_outlined),
              label: const Text('Review Submission'),
            ),
          ),
          if (submission.status == ContentStatus.approved) ...[
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _finaliseSubmission(submission),
                icon: const Icon(Icons.verified_outlined),
                label: const Text('Finalise Content'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = submissions
        .where((item) => item.status == ContentStatus.pending)
        .length;

    final approvedCount = submissions
        .where((item) => item.status == ContentStatus.approved)
        .length;

    final finalisedCount = submissions
        .where((item) => item.status == ContentStatus.finalised)
        .length;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: navy,
        elevation: 2,
        title: const Text(
          'Management Approval',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 19,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'Content Approval Centre',
            style: TextStyle(
              color: navy,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Review teacher-uploaded videos and lessons before '
            'they are finalised for students.',
            style: TextStyle(color: subtitle, height: 1.4),
          ),
          const SizedBox(height: 20),

          Row(
            children: [
              _buildSummaryCard(
                'Pending',
                pendingCount,
                const Color(0xFFF0A629),
                Icons.pending_actions,
              ),
              const SizedBox(width: 10),
              _buildSummaryCard(
                'Awaiting Final',
                approvedCount,
                const Color(0xFF2879C7),
                Icons.verified_user_outlined,
              ),
              const SizedBox(width: 10),
              _buildSummaryCard(
                'Finalised',
                finalisedCount,
                const Color(0xFF38A169),
                Icons.check_circle_outline,
              ),
            ],
          ),

          const SizedBox(height: 22),

          const Text(
            'Filter Submissions',
            style: TextStyle(
              color: navy,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),

          DropdownButtonFormField<String>(
            value: selectedFilter,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
            items: const [
              'All',
              'Pending',
              'Approved - Awaiting Finalisation',
              'Changes Requested',
              'Rejected',
              'Finalised',
            ].map((filter) {
              return DropdownMenuItem(
                value: filter,
                child: Text(
                  filter,
                  style: const TextStyle(fontSize: 13),
                ),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => selectedFilter = value);
              }
            },
          ),

          const SizedBox(height: 20),

          const Text(
            'Teacher Submissions',
            style: TextStyle(
              color: navy,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          if (filteredSubmissions.isEmpty)
            Container(
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    size: 45,
                    color: subtitle,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'No submissions found',
                    style: TextStyle(
                      color: navy,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            )
          else
            ...filteredSubmissions.map(_buildSubmissionCard),

          const SizedBox(height: 15),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FC),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: navy),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Approval does not automatically publish content. '
                    'Management must complete the separate finalisation '
                    'step before the content is ready for students.',
                    style: TextStyle(
                      color: navy,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
