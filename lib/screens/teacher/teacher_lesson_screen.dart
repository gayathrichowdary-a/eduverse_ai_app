
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class TeacherLessonScreen extends StatefulWidget {
  const TeacherLessonScreen({super.key});

  @override
  State<TeacherLessonScreen> createState() => _TeacherLessonScreenState();
}

class _TeacherLessonScreenState extends State<TeacherLessonScreen> {
  static const Color navy = Color(0xFF0B2F63);
  static const Color background = Color(0xFFF6F5FD);
  static const Color border = Color(0xFFE6E2F7);
  static const Color subtitleColor = Color(0xFF7B8798);

  final List<Map<String, String>> lessons = [];

  Future<void> _openTextLessonForm() async {
    final result = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(
        builder: (_) => const TextLessonForm(),
      ),
    );

    if (!mounted || result == null) return;

    setState(() {
      lessons.add(result);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Text lesson created successfully!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _openYouTubeForm() async {
    final result = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(
        builder: (_) => const YouTubeLessonForm(),
      ),
    );

    if (!mounted || result == null) return;

    setState(() {
      lessons.add(result);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('YouTube lesson submitted successfully!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _openVideo(String videoUrl) async {
    final uri = Uri.tryParse(videoUrl.trim());

    if (uri == null ||
        !uri.hasAuthority ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid YouTube URL.')),
      );
      return;
    }

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to open the YouTube video.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open the video. Please try again.'),
        ),
      );
    }
  }

  Widget _buildLessonOption({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: border, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: navy.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(15),
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: Colors.white, size: 27),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: navy,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: subtitleColor,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF9AA3B5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLessonCard(Map<String, String> lesson) {
    final isVideo = lesson['type'] == 'video';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isVideo
                    ? Icons.play_circle_fill
                    : Icons.article_rounded,
                color: isVideo ? Colors.red : navy,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  lesson['title'] ?? '',
                  style: const TextStyle(
                    color: navy,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            '${lesson['subject']} • Class ${lesson['class']}',
            style: const TextStyle(
              color: subtitleColor,
              fontSize: 13,
            ),
          ),
          if (!isVideo &&
              (lesson['description'] ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              lesson['description']!,
              style: const TextStyle(fontSize: 13),
            ),
          ],
          if (isVideo) ...[
            const SizedBox(height: 12),
            InkWell(
              onTap: () => _openVideo(lesson['videoUrl'] ?? ''),
              child: const Row(
                children: [
                  Icon(
                    Icons.play_circle_fill,
                    color: Colors.red,
                    size: 22,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Open YouTube Video',
                    style: TextStyle(
                      color: Colors.blue,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: navy),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Teacher Lessons',
          style: TextStyle(
            color: navy,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Manage Lessons',
              style: TextStyle(
                color: navy,
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Create and share learning materials with your students.',
              style: TextStyle(
                color: subtitleColor,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 25),

            _buildLessonOption(
              icon: Icons.article_rounded,
              color: const Color(0xFF58C7F3),
              title: 'Create Text Lesson',
              subtitle: 'Prepare lessons using text and descriptions.',
              onTap: _openTextLessonForm,
            ),

            const SizedBox(height: 16),

            _buildLessonOption(
              icon: Icons.video_library_rounded,
              color: const Color(0xFFE94A56),
              title: 'Add YouTube Video',
              subtitle: 'Submit a YouTube video URL for your lesson.',
              onTap: _openYouTubeForm,
            ),

            const SizedBox(height: 28),

            const Text(
              'My Lessons',
              style: TextStyle(
                color: navy,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),

            if (lessons.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 35,
                  horizontal: 20,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: border),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.menu_book_rounded,
                      size: 48,
                      color: Color(0xFF9AA3B5),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No lessons available',
                      style: TextStyle(
                        color: navy,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Your created lessons will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: subtitleColor,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...lessons.map(_buildLessonCard),
          ],
        ),
      ),
    );
  }
}

// TEXT LESSON FORM

class TextLessonForm extends StatefulWidget {
  const TextLessonForm({super.key});

  @override
  State<TextLessonForm> createState() => _TextLessonFormState();
}

class _TextLessonFormState extends State<TextLessonForm> {
  static const Color navy = Color(0xFF0B2F63);
  static const Color background = Color(0xFFF6F5FD);

  final _formKey = GlobalKey<FormState>();

  final titleController = TextEditingController();
  final subjectController = TextEditingController();
  final classController = TextEditingController();
  final descriptionController = TextEditingController();
  final contentController = TextEditingController();

  @override
  void dispose() {
    titleController.dispose();
    subjectController.dispose();
    classController.dispose();
    descriptionController.dispose();
    contentController.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: navy),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE6E2F7)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE6E2F7)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: navy, width: 1.5),
      ),
    );
  }

  Widget _field({
    required String label,
    required IconData icon,
    required TextEditingController controller,
    int maxLines = 1,
    String? hint,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        decoration: _decoration(label, icon).copyWith(
          hintText: hint,
          alignLabelWithHint: maxLines > 1,
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Please enter $label';
          }
          return null;
        },
      ),
    );
  }

  void _saveLesson() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.pop(
      context,
      {
        'type': 'text',
        'title': titleController.text.trim(),
        'subject': subjectController.text.trim(),
        'class': classController.text.trim(),
        'description': descriptionController.text.trim(),
        'content': contentController.text.trim(),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: navy),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Create Text Lesson',
          style: TextStyle(
            color: navy,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Lesson Details',
                style: TextStyle(
                  color: navy,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Enter the details and learning content for your lesson.',
                style: TextStyle(color: Colors.blueGrey),
              ),
              const SizedBox(height: 24),
              _field(
                label: 'Lesson Title',
                icon: Icons.title,
                controller: titleController,
                hint: 'Example: Introduction to Python',
              ),
              _field(
                label: 'Subject',
                icon: Icons.menu_book,
                controller: subjectController,
                hint: 'Example: Computer Science',
              ),
              _field(
                label: 'Class',
                icon: Icons.groups,
                controller: classController,
                hint: 'Example: 10',
              ),
              _field(
                label: 'Lesson Description',
                icon: Icons.description,
                controller: descriptionController,
                maxLines: 3,
                hint: 'Briefly describe this lesson',
              ),
              _field(
                label: 'Lesson Content',
                icon: Icons.article,
                controller: contentController,
                maxLines: 10,
                hint: 'Write the complete lesson content here...',
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _saveLesson,
                  icon: const Icon(Icons.save),
                  label: const Text(
                    'Save Lesson',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// YOUTUBE VIDEO LESSON FORM

class YouTubeLessonForm extends StatefulWidget {
  const YouTubeLessonForm({super.key});

  @override
  State<YouTubeLessonForm> createState() => _YouTubeLessonFormState();
}

class _YouTubeLessonFormState extends State<YouTubeLessonForm> {
  static const Color navy = Color(0xFF0B2F63);
  static const Color background = Color(0xFFF6F5FD);

  final _formKey = GlobalKey<FormState>();

  final titleController = TextEditingController();
  final subjectController = TextEditingController();
  final classController = TextEditingController();
  final videoUrlController = TextEditingController();

  @override
  void dispose() {
    titleController.dispose();
    subjectController.dispose();
    classController.dispose();
    videoUrlController.dispose();
    super.dispose();
  }

  bool _isValidYouTubeUrl(String value) {
    final uri = Uri.tryParse(value.trim());

    if (uri == null ||
        !uri.hasAuthority ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      return false;
    }

    final host = uri.host.toLowerCase();

    return host == 'youtube.com' ||
        host == 'www.youtube.com' ||
        host == 'm.youtube.com' ||
        host == 'youtu.be' ||
        host == 'www.youtu.be';
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: navy),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE6E2F7)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE6E2F7)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: navy, width: 1.5),
      ),
    );
  }

  Widget _field({
    required String label,
    required IconData icon,
    required TextEditingController controller,
    String? hint,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextFormField(
        controller: controller,
        decoration: _decoration(label, icon).copyWith(
          hintText: hint,
        ),
        validator: validator ??
            (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Please enter $label';
              }
              return null;
            },
      ),
    );
  }

  void _submitVideoLesson() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.pop(
      context,
      {
        'type': 'video',
        'title': titleController.text.trim(),
        'subject': subjectController.text.trim(),
        'class': classController.text.trim(),
        'videoUrl': videoUrlController.text.trim(),
        'description': '',
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: navy),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Add YouTube Video',
          style: TextStyle(
            color: navy,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Video Lesson Details',
                style: TextStyle(
                  color: navy,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Add a YouTube video to share with your students.',
                style: TextStyle(color: Colors.blueGrey),
              ),
              const SizedBox(height: 24),
              _field(
                label: 'Lesson Title',
                icon: Icons.title,
                controller: titleController,
                hint: 'Example: Python Programming Basics',
              ),
              _field(
                label: 'Subject',
                icon: Icons.menu_book,
                controller: subjectController,
                hint: 'Example: Computer Science',
              ),
              _field(
                label: 'Class',
                icon: Icons.groups,
                controller: classController,
                hint: 'Example: 10',
              ),
              _field(
                label: 'YouTube Video URL',
                icon: Icons.link,
                controller: videoUrlController,
                hint: 'https://www.youtube.com/watch?v=...',
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a YouTube video URL';
                  }

                  if (!_isValidYouTubeUrl(value)) {
                    return 'Please enter a valid YouTube URL';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: Colors.red),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Paste a YouTube video link. Make sure the video is accessible to your students.',
                        style: TextStyle(
                          color: Colors.black87,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _submitVideoLesson,
                  icon: const Icon(Icons.video_library),
                  label: const Text(
                    'Submit Video Lesson',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navy,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
