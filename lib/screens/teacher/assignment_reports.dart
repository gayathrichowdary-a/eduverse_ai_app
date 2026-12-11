
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:excel/excel.dart' as xls;

import '../../features/academics/data/assignments_api.dart';
import '../../features/academics/data/submissions_api.dart';

class AssignmentReports extends StatefulWidget {
  const AssignmentReports({super.key});

  @override
  State<AssignmentReports> createState() => _AssignmentReportsState();
}

class _AssignmentReportsState extends State<AssignmentReports> {
  final AssignmentsApi _assignmentsApi = AssignmentsApi();
  final SubmissionsApi _submissionsApi = SubmissionsApi();

  final TextEditingController _searchController =
      TextEditingController();

  List<Map<String, dynamic>> _assignments = [];
  List<Map<String, dynamic>> _reports = [];

  String _selectedAssignment = 'All Assignments';
  String _selectedStatus = 'All';
  String _searchQuery = '';

  bool _isLoading = true;
  bool _isExporting = false;
  String? _error;

  final Color navy = const Color(0xFF0B2F63);
  final Color pink = const Color(0xFFF12C68);
  final Color background = const Color(0xFFF6F5FD);

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadReports() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final user = Supabase.instance.client.auth.currentUser;

      if (user == null) {
        throw Exception('Please log in to view assignment reports.');
      }

      final assignments =
          await _assignmentsApi.getInstructorAssignments(user.id);

      final List<Map<String, dynamic>> reports = [];

      for (final assignment in assignments) {
        final assignmentId = assignment['id']?.toString();

        if (assignmentId == null || assignmentId.isEmpty) {
          continue;
        }

        final submissions =
            await _submissionsApi.getAssignmentSubmissions(assignmentId);

        for (final submission in submissions) {
          reports.add({
            ...submission,
            'assignment_title':
                assignment['title']?.toString() ?? 'Untitled Assignment',
            'max_score': assignment['max_score'] ?? 100,
          });
        }
      }

      if (!mounted) return;

      setState(() {
        _assignments = assignments;
        _reports = reports;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredReports {
    return _reports.where((report) {
      final assignmentTitle =
          report['assignment_title']?.toString() ?? '';

      final studentId = report['student_id']?.toString() ?? '';

      final score = report['score'];

      final bool isGraded = score != null;

      final bool assignmentMatches =
          _selectedAssignment == 'All Assignments' ||
          assignmentTitle == _selectedAssignment;

      final bool statusMatches =
          _selectedStatus == 'All' ||
          (_selectedStatus == 'Graded' && isGraded) ||
          (_selectedStatus == 'Awaiting Grading' && !isGraded);

      final bool searchMatches =
          studentId.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          assignmentTitle.toLowerCase().contains(_searchQuery.toLowerCase());

      return assignmentMatches && statusMatches && searchMatches;
    }).toList();
  }

  int get _gradedCount =>
      _filteredReports.where((r) => r['score'] != null).length;

  int get _awaitingCount =>
      _filteredReports.where((r) => r['score'] == null).length;

  double get _averagePercentage {
    final graded = _filteredReports
        .where((r) => r['score'] != null)
        .toList();

    if (graded.isEmpty) return 0;

    double total = 0;

    for (final report in graded) {
      final score = double.tryParse(report['score'].toString()) ?? 0;
      final maxScore =
          double.tryParse(report['max_score'].toString()) ?? 100;

      if (maxScore > 0) {
        total += (score / maxScore) * 100;
      }
    }

    return total / graded.length;
  }

  String _formatDate(dynamic value) {
    if (value == null) return 'Not available';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return 'Not available';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Future<void> _exportReport(String format) async {
    final rows = _filteredReports;

    if (rows.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No records available to export.'),
        ),
      );
      return;
    }

    setState(() => _isExporting = true);

    try {
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;

      final tableRows = <List<String>>[
        [
          'Assignment',
          'Student ID',
          'Score',
          'Maximum Score',
          'Status',
          'Submitted Date',
          'Feedback',
        ],
      ];

      for (final report in rows) {
        final score = report['score'];
        final maxScore = report['max_score'] ?? 100;

        tableRows.add([
          report['assignment_title']?.toString() ?? '',
          report['student_id']?.toString() ?? '',
          score?.toString() ?? 'Not graded',
          maxScore.toString(),
          score == null ? 'Awaiting Grading' : 'Graded',
          _formatDate(report['submitted_at']),
          report['feedback']?.toString() ?? '',
        ]);
      }

      late String filePath;

      if (format == 'CSV') {
        String escapeCsv(String value) {
          return '"${value.replaceAll('"', '""')}"';
        }

        final content = '\uFEFF${tableRows.map((row) {
          return row.map(escapeCsv).join(',');
        }).join('\r\n')}';

        filePath =
            '${directory.path}/assignment_report_$timestamp.csv';

        await File(filePath).writeAsString(
          content,
          encoding: utf8,
        );
      } else if (format == 'Excel') {
        final workbook = xls.Excel.createExcel();
        final sheet = workbook['Assignment Reports'];

        for (final row in tableRows) {
          sheet.appendRow(
            row.map((value) => xls.TextCellValue(value)).toList(),
          );
        }

        final bytes = workbook.save();

        if (bytes == null) {
          throw Exception('Unable to create Excel file.');
        }

        filePath =
            '${directory.path}/assignment_report_$timestamp.xlsx';

        await File(filePath).writeAsBytes(bytes);
      } else if (format == 'PDF') {
        final pdf = pw.Document();

        pdf.addPage(
          pw.MultiPage(
            build: (context) => [
              pw.Text(
                'Assignment Reports',
                style: pw.TextStyle(
                  fontSize: 22,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text('Total submissions: ${rows.length}'),
              pw.Text('Graded: $_gradedCount'),
              pw.Text('Awaiting grading: $_awaitingCount'),
              pw.Text(
                'Average score: ${_averagePercentage.toStringAsFixed(1)}%',
              ),
              pw.SizedBox(height: 18),
              pw.TableHelper.fromTextArray(
                headers: tableRows.first,
                data: tableRows.skip(1).toList(),
                headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 8,
                ),
                cellStyle: const pw.TextStyle(fontSize: 7),
                cellAlignment: pw.Alignment.centerLeft,
              ),
            ],
          ),
        );

        filePath =
            '${directory.path}/assignment_report_$timestamp.pdf';

        await File(filePath).writeAsBytes(await pdf.save());
      } else {
        throw Exception('Unsupported export format.');
      }

      final result = await OpenFile.open(filePath);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$format report generated. ${result.message}'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Widget _summaryCard(String title, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: const Color(0xFFE6E2F7)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: navy, size: 22),
            const SizedBox(height: 9),
            Text(
              value,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              title,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF5E6D7A),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportCard(Map<String, dynamic> report) {
    final score = report['score'];
    final maxScore = report['max_score'] ?? 100;
    final isGraded = score != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE6E2F7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  report['assignment_title']?.toString() ?? 'Assignment',
                  style: TextStyle(
                    color: navy,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isGraded
                      ? const Color(0xFFE5F5EA)
                      : const Color(0xFFFFF1D9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isGraded ? 'Graded' : 'Awaiting Grading',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isGraded
                        ? Colors.green.shade800
                        : Colors.orange.shade900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Student ID: ${report['student_id'] ?? 'Unavailable'}',
            style: const TextStyle(
              color: Color(0xFF5E6D7A),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            isGraded ? 'Score: $score / $maxScore' : 'Score: Not graded',
            style: TextStyle(
              color: navy,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Submitted: ${_formatDate(report['submitted_at'])}',
            style: const TextStyle(
              color: Color(0xFF5E6D7A),
              fontSize: 12,
            ),
          ),
          if (report['feedback'] != null &&
              report['feedback'].toString().trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Feedback: ${report['feedback']}',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reports = _filteredReports;

    final assignmentOptions = [
      'All Assignments',
      ..._assignments
          .map((a) => a['title']?.toString() ?? '')
          .where((title) => title.isNotEmpty)
          .toSet(),
    ];

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 17, 18, 20),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(25),
                  bottomRight: Radius.circular(25),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.arrow_back, color: navy),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Assignment Reports',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: navy,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _isLoading ? null : _loadReports,
                    icon: Icon(Icons.refresh, color: navy),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? Center(
                      child: CircularProgressIndicator(color: pink),
                    )
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(22),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  size: 45,
                                  color: Colors.red,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 15),
                                ElevatedButton(
                                  onPressed: _loadReports,
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadReports,
                          child: ListView(
                            padding: const EdgeInsets.all(18),
                            children: [
                              Row(
                                children: [
                                  _summaryCard(
                                    'Submissions',
                                    '${reports.length}',
                                    Icons.assignment_turned_in,
                                  ),
                                  const SizedBox(width: 9),
                                  _summaryCard(
                                    'Graded',
                                    '$_gradedCount',
                                    Icons.check_circle_outline,
                                  ),
                                  const SizedBox(width: 9),
                                  _summaryCard(
                                    'Awaiting',
                                    '$_awaitingCount',
                                    Icons.pending_actions,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 13),
                              Container(
                                padding: const EdgeInsets.all(15),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(
                                    color: const Color(0xFFE6E2F7),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.analytics_outlined,
                                      color: navy,
                                    ),
                                    const SizedBox(width: 10),
                                    const Expanded(
                                      child: Text(
                                        'Average score of graded submissions',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ),
                                    Text(
                                      '${_averagePercentage.toStringAsFixed(1)}%',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: navy,
                                        fontSize: 17,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 22),
                              Text(
                                'Filter Reports',
                                style: TextStyle(
                                  color: navy,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                value: _selectedAssignment,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Assignment',
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(),
                                ),
                                items: assignmentOptions.map((title) {
                                  return DropdownMenuItem(
                                    value: title,
                                    child: Text(
                                      title,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  if (value == null) return;
                                  setState(() {
                                    _selectedAssignment = value;
                                  });
                                },
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                value: _selectedStatus,
                                decoration: const InputDecoration(
                                  labelText: 'Submission Status',
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'All',
                                    child: Text('All'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Graded',
                                    child: Text('Graded'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Awaiting Grading',
                                    child: Text('Awaiting Grading'),
                                  ),
                                ],
                                onChanged: (value) {
                                  if (value == null) return;
                                  setState(() {
                                    _selectedStatus = value;
                                  });
                                },
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _searchController,
                                decoration: InputDecoration(
                                  hintText: 'Search by student ID...',
                                  prefixIcon: const Icon(Icons.search),
                                  suffixIcon: IconButton(
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                    icon: const Icon(Icons.clear),
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: const OutlineInputBorder(),
                                ),
                                onChanged: (value) {
                                  setState(() => _searchQuery = value.trim());
                                },
                              ),
                              const SizedBox(height: 22),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Submission Details',
                                    style: TextStyle(
                                      color: navy,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '${reports.length} records',
                                    style: const TextStyle(
                                      color: Color(0xFF5E6D7A),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              if (reports.isEmpty)
                                Container(
                                  padding: const EdgeInsets.all(25),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  child: const Column(
                                    children: [
                                      Icon(
                                        Icons.inbox_outlined,
                                        size: 42,
                                        color: Colors.grey,
                                      ),
                                      SizedBox(height: 10),
                                      Text('No matching submissions found.'),
                                    ],
                                  ),
                                )
                              else
                                ...reports.map(_buildReportCard),
                              const SizedBox(height: 20),
                              Text(
                                'Export Filtered Report',
                                style: TextStyle(
                                  color: navy,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  for (final format in [
                                    'PDF',
                                    'CSV',
                                    'Excel',
                                  ])
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          right: 7,
                                        ),
                                        child: ElevatedButton(
                                          onPressed: _isExporting
                                              ? null
                                              : () => _exportReport(format),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: pink,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 13,
                                            ),
                                          ),
                                          child: Text(
                                            format,
                                            style: const TextStyle(
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              if (_isExporting)
                                const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                ),
                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
