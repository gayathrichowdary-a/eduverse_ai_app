
import 'package:flutter/material.dart';
import 'course_detail_screen.dart';
import '../../features/academics/data/courses_api.dart';

class CourseListScreen extends StatefulWidget {
  const CourseListScreen({super.key});

  @override
  State<CourseListScreen> createState() => _CourseListScreenState();
}

class _CourseListScreenState extends State<CourseListScreen> {
  final CoursesApi _coursesApi = CoursesApi();

  List<Map<String, dynamic>> courses = [];
  bool isLoading = true;
  bool isCreating = false;
  String? errorMessage;

  static const Color navy = Color(0xFF0B2F63);

  final TextEditingController nameController = TextEditingController();
  final TextEditingController descriptionController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    loadCourses();
  }

  @override
  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  // Fetch courses from the Go backend.
  Future<void> loadCourses() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final result = await _coursesApi.getCourses();

      if (!mounted) return;

      setState(() {
        courses = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  // Show the Add Course dialog.
  void _showAddCourseDialog() {
    nameController.clear();
    descriptionController.clear();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            "Add New Course",
            style: TextStyle(
              color: navy,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: "Course Name",
                  hintText: "e.g. Biology",
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: "Description",
                  hintText: "Enter course description",
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: navy,
              ),
              onPressed: isCreating
                  ? null
                  : () async {
                      final title = nameController.text.trim();

                      if (title.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Please enter a course name."),
                          ),
                        );
                        return;
                      }

                      setState(() {
                        isCreating = true;
                      });

                      try {
                        await _coursesApi.createCourse(
                          title: title,
                          description: descriptionController.text.trim(),
                        );

                        if (!mounted) return;

                        Navigator.pop(dialogContext);

                        nameController.clear();
                        descriptionController.clear();

                        await loadCourses();

                        if (!mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Course created successfully!"),
                          ),
                        );
                      } catch (e) {
                        if (!mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text("Unable to create course: $e"),
                          ),
                        );
                      } finally {
                        if (mounted) {
                          setState(() {
                            isCreating = false;
                          });
                        }
                      }
                    },
              child: const Text(
                "Add Course",
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F5FD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 3,
        shadowColor: const Color(0x1A0B2F63),
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(22),
          ),
        ),
        iconTheme: const IconThemeData(color: navy),
        titleTextStyle: const TextStyle(
          color: navy,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
        title: const Text("Courses"),
        actions: [
          IconButton(
            onPressed: isLoading ? null : loadCourses,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: "Refresh courses",
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton(
        backgroundColor: navy,
        onPressed: _showAddCourseDialog,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: navy),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: Colors.red,
                size: 45,
              ),
              const SizedBox(height: 12),
              const Text(
                "Unable to load courses",
                style: TextStyle(
                  color: navy,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: loadCourses,
                child: const Text("Try Again"),
              ),
            ],
          ),
        ),
      );
    }

    if (courses.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.menu_book_rounded,
              color: navy,
              size: 55,
            ),
            SizedBox(height: 12),
            Text(
              "No courses available",
              style: TextStyle(
                color: navy,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 6),
            Text("Add a course to get started."),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: loadCourses,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: courses.length,
        itemBuilder: (context, index) {
          final course = courses[index];

          final String courseName =
              course['title']?.toString() ?? 'Untitled Course';

          final String courseId =
              course['id']?.toString() ?? '';

          final String description =
              course['description']?.toString() ?? '';

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            color: Colors.white,
            elevation: 2,
            shadowColor: const Color(0x140B2F63),
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(
                color: Color(0xFFE6E2F7),
                width: 1.2,
              ),
            ),
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF12C68),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.layers_rounded,
                  color: Colors.white,
                ),
              ),
              title: Text(
                courseName,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              subtitle: Text(
                description.isNotEmpty
                    ? description
                    : "Course ID: $courseId",
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CourseDetailScreen(
                      courseName: courseName,
                      courseCode: courseId,
                      studentsText: "Students",
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
