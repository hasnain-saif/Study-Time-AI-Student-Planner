import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';

class AiStudyPlanScreen extends StatefulWidget {
  const AiStudyPlanScreen({super.key});

  @override
  State<AiStudyPlanScreen> createState() => _AiStudyPlanScreenState();
}

class _AiStudyPlanScreenState extends State<AiStudyPlanScreen> {
  List<Map<String, dynamic>> subjects = [];

  Set<String> selectedSubjects = {};

  int dailyMinutes = 120;

  bool planGenerated = false;
  bool isGenerating = false;
  bool isLoaded = false;
  bool isLoadingCourses = false;

  Set<int> completedItems = {};

  List<Map<String, dynamic>> generatedPlan = [];

  String aiAdvice = '';
  String storagePrefix = 'ai_study_plan_guest_';
  String? courseError;

  @override
  void initState() {
    super.initState();
    _loadPlan();
  }

  // =========================
  // LOAD SAVED PLAN AND COURSES
  // =========================

  Future<void> _loadPlan() async {
    final prefs = await SharedPreferences.getInstance();

    final userId = prefs.getString('userId') ?? 'guest';

    storagePrefix = 'ai_study_plan_${userId}_';

    final savedSubjects = prefs.getStringList('${storagePrefix}subjects');

    final savedTime = prefs.getInt('${storagePrefix}dailyMinutes');

    final savedPlanStatus = prefs.getBool('${storagePrefix}planGenerated');

    final savedCompleted = prefs.getStringList(
      '${storagePrefix}completedItems',
    );

    final savedPlan = prefs.getString('${storagePrefix}generatedPlan');

    final savedAdvice = prefs.getString('${storagePrefix}aiAdvice');

    List<Map<String, dynamic>> loadedPlan = [];

    if (savedPlan != null && savedPlan.isNotEmpty) {
      try {
        final decoded = jsonDecode(savedPlan);

        if (decoded is List) {
          loadedPlan = decoded
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
        }
      } catch (_) {
        loadedPlan = [];
      }
    }

    List<Map<String, dynamic>> loadedCourses = [];
    String? loadingError;

    try {
      if (userId != 'guest') {
        loadedCourses = await ApiService.getSubjects(userId);
      } else {
        loadingError = 'Please login again to load your courses.';
      }
    } catch (e) {
      loadingError = e.toString().replaceFirst('Exception: ', '');
    }

    final availableNames = loadedCourses
        .map((course) => course['subject_name'].toString())
        .toSet();

    final savedSelection = savedSubjects?.toSet() ?? <String>{};

    if (!mounted) return;

    setState(() {
      subjects = loadedCourses;

      courseError = loadingError;

      selectedSubjects = loadingError == null
          ? savedSelection.intersection(availableNames)
          : savedSelection;

      if (savedTime != null) {
        dailyMinutes = savedTime;
      }

      completedItems = savedCompleted == null
          ? {}
          : savedCompleted
                .map((item) => int.tryParse(item))
                .whereType<int>()
                .toSet();

      generatedPlan = loadedPlan;

      aiAdvice = savedAdvice ?? '';

      planGenerated = (savedPlanStatus ?? false) && generatedPlan.isNotEmpty;

      isLoaded = true;
    });

    if (loadingError == null) {
      await _savePlan();
    }
  }

  // =========================
  // REFRESH COURSES
  // =========================

  Future<void> _refreshCourses() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    if (userId == null || userId.isEmpty) {
      setState(() {
        courseError = 'Please login again.';
      });
      return;
    }

    setState(() {
      isLoadingCourses = true;
      courseError = null;
    });

    try {
      final updatedCourses = await ApiService.getSubjects(userId);

      final availableNames = updatedCourses
          .map((course) => course['subject_name'].toString())
          .toSet();

      if (!mounted) return;

      setState(() {
        subjects = updatedCourses;

        final oldSelection = selectedSubjects.toSet();

        selectedSubjects = selectedSubjects.intersection(availableNames);

        if (oldSelection.length != selectedSubjects.length) {
          planGenerated = false;
          completedItems.clear();
        }
      });

      await _savePlan();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        courseError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoadingCourses = false;
        });
      }
    }
  }

  // =========================
  // SAVE PLAN
  // =========================

  Future<void> _savePlan() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList(
      '${storagePrefix}subjects',
      selectedSubjects.toList(),
    );

    await prefs.setInt('${storagePrefix}dailyMinutes', dailyMinutes);

    await prefs.setBool('${storagePrefix}planGenerated', planGenerated);

    await prefs.setStringList(
      '${storagePrefix}completedItems',
      completedItems.map((item) => item.toString()).toList(),
    );

    await prefs.setString(
      '${storagePrefix}generatedPlan',
      jsonEncode(generatedPlan),
    );

    await prefs.setString('${storagePrefix}aiAdvice', aiAdvice);
  }

  // =========================
  // SHOW MESSAGE
  // =========================

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // =========================
  // ADD / EDIT COURSE DIALOG
  // =========================

  Future<String?> _showCourseDialog({String? currentName}) async {
    final controller = TextEditingController(text: currentName ?? '');

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(currentName == null ? 'Add New Course' : 'Edit Course'),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Course Name',
              hintText: 'Enter course name',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.book),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = controller.text.trim();

                if (name.isEmpty) return;

                Navigator.pop(dialogContext, name);
              },
              child: Text(currentName == null ? 'Add' : 'Save'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    return result;
  }

  // =========================
  // ADD COURSE
  // =========================

  Future<void> _addCourse() async {
    final name = await _showCourseDialog();

    if (name == null || name.trim().isEmpty) return;

    final alreadyExists = subjects.any(
      (course) =>
          course['subject_name'].toString().trim().toLowerCase() ==
          name.trim().toLowerCase(),
    );

    if (alreadyExists) {
      _showMessage('This course already exists.');
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final studentId = prefs.getString('userId');

    if (studentId == null || studentId.isEmpty) {
      _showMessage('Please login again.');
      return;
    }

    try {
      await ApiService.addSubject(studentId: studentId, subjectName: name);

      await _refreshCourses();

      if (!mounted) return;

      _showMessage('Course added successfully!');
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Could not add course: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  // =========================
  // EDIT COURSE
  // =========================

  Future<void> _editCourse(Map<String, dynamic> course) async {
    final subjectId = course['id']?.toString() ?? '';
    final oldName = course['subject_name']?.toString() ?? '';

    if (subjectId.isEmpty) {
      _showMessage('Invalid course ID.');
      return;
    }

    final newName = await _showCourseDialog(currentName: oldName);

    if (newName == null || newName.trim().isEmpty) return;

    final duplicate = subjects.any(
      (item) =>
          item['id'].toString() != subjectId &&
          item['subject_name'].toString().trim().toLowerCase() ==
              newName.trim().toLowerCase(),
    );

    if (duplicate) {
      _showMessage('This course already exists.');
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final studentId = prefs.getString('userId');

    if (studentId == null || studentId.isEmpty) {
      _showMessage('Please login again.');
      return;
    }

    try {
      await ApiService.updateSubject(
        subjectId: subjectId,
        studentId: studentId,
        subjectName: newName,
      );

      if (!mounted) return;

      setState(() {
        final index = subjects.indexWhere(
          (item) => item['id'].toString() == subjectId,
        );

        if (index != -1) {
          subjects[index] = {
            ...subjects[index],
            'subject_name': newName.trim(),
          };
        }

        if (selectedSubjects.remove(oldName)) {
          selectedSubjects.add(newName.trim());

          planGenerated = false;
          completedItems.clear();
        }
      });

      await _savePlan();

      if (!mounted) return;

      _showMessage('Course updated successfully!');
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Could not update course: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  // =========================
  // DELETE COURSE
  // =========================

  Future<void> _deleteCourse(Map<String, dynamic> course) async {
    final subjectId = course['id']?.toString() ?? '';
    final subjectName = course['subject_name']?.toString() ?? '';

    if (subjectId.isEmpty) {
      _showMessage('Invalid course ID.');
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Course?'),
          content: Text('Are you sure you want to delete "$subjectName"?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    final prefs = await SharedPreferences.getInstance();
    final studentId = prefs.getString('userId');

    if (studentId == null || studentId.isEmpty) {
      _showMessage('Please login again.');
      return;
    }

    try {
      await ApiService.deleteSubject(
        subjectId: subjectId,
        studentId: studentId,
      );

      if (!mounted) return;

      setState(() {
        subjects.removeWhere((item) => item['id'].toString() == subjectId);

        if (selectedSubjects.remove(subjectName)) {
          planGenerated = false;
          completedItems.clear();
        }
      });

      await _savePlan();

      if (!mounted) return;

      _showMessage('Course deleted successfully!');
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Could not delete course: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  // =========================
  // GENERATE AI STUDY PLAN
  // =========================

  Future<void> generatePlan() async {
    if (selectedSubjects.isEmpty) {
      _showMessage('Please select at least one course.');
      return;
    }

    final prefs = await SharedPreferences.getInstance();

    final studentId = prefs.getString('userId');

    if (studentId == null || studentId.isEmpty) {
      if (!mounted) return;

      _showMessage('Please login again.');
      return;
    }

    setState(() {
      isGenerating = true;
    });

    try {
      final result = await ApiService.generateAiStudyPlan(
        studentId: studentId,
        selectedSubjects: selectedSubjects.toList(),
        dailyMinutes: dailyMinutes,
      );

      final plan = result['plan'];

      if (plan is! List || plan.isEmpty) {
        throw Exception('AI returned an empty study plan.');
      }

      final newPlan = plan
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;

      setState(() {
        generatedPlan = newPlan;
        aiAdvice = result['advice']?.toString() ?? '';

        completedItems.clear();

        planGenerated = true;
        isGenerating = false;
      });

      await _savePlan();

      if (!mounted) return;

      _showMessage('AI study plan generated successfully!');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isGenerating = false;
      });

      _showMessage(
        'AI generation failed: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  // =========================
  // COURSE MANAGEMENT SECTION
  // =========================

  Widget _buildCoursesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                '1. Select Your Courses',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            TextButton.icon(
              onPressed: isGenerating ? null : _addCourse,
              icon: const Icon(Icons.add),
              label: const Text('Add Course'),
            ),
          ],
        ),

        const SizedBox(height: 8),

        if (courseError != null)
          Card(
            color: Colors.red.shade50,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red),
                  const SizedBox(height: 8),
                  Text(courseError!),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: isLoadingCourses ? null : _refreshCourses,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          )
        else if (isLoadingCourses)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          )
        else if (subjects.isEmpty)
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    Icons.menu_book_outlined,
                    size: 42,
                    color: Colors.deepPurple.shade300,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'No courses added yet.',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Add your courses to create a personalized AI study plan.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: isGenerating ? null : _addCourse,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Your First Course'),
                  ),
                ],
              ),
            ),
          )
        else
          Card(
            color: Colors.white,
            child: Column(
              children: subjects.map((course) {
                final name = course['subject_name']?.toString() ?? '';

                return Column(
                  children: [
                    CheckboxListTile(
                      title: Text(
                        name,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      value: selectedSubjects.contains(name),
                      activeColor: Colors.deepPurple,
                      onChanged: isGenerating
                          ? null
                          : (checked) async {
                              setState(() {
                                if (checked == true) {
                                  selectedSubjects.add(name);
                                } else {
                                  selectedSubjects.remove(name);
                                }

                                planGenerated = false;
                                completedItems.clear();
                              });

                              await _savePlan();
                            },
                      secondary: PopupMenuButton<String>(
                        enabled: !isGenerating,
                        icon: const Icon(
                          Icons.more_vert,
                          color: Colors.deepPurple,
                        ),
                        onSelected: (action) {
                          if (action == 'edit') {
                            _editCourse(course);
                          } else if (action == 'delete') {
                            _deleteCourse(course);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit, size: 20),
                                SizedBox(width: 10),
                                Text('Edit'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete, color: Colors.red, size: 20),
                                SizedBox(width: 10),
                                Text('Delete'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (course != subjects.last) const Divider(height: 1),
                  ],
                );
              }).toList(),
            ),
          ),

        if (subjects.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '${selectedSubjects.length} course(s) selected',
              style: TextStyle(
                color: Colors.deepPurple.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }

  // =========================
  // BUILD SCREEN
  // =========================

  @override
  Widget build(BuildContext context) {
    if (!isLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final completedCount = completedItems.length;
    final totalItems = generatedPlan.length;

    final progress = totalItems == 0
        ? 0.0
        : (completedCount / totalItems).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FC),

      appBar: AppBar(
        title: const Text('AI Study Planner'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),

        children: [
          // INTRO CARD

          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Colors.deepPurple, Colors.indigo],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.auto_awesome, color: Colors.white, size: 34),
                SizedBox(height: 10),
                Text(
                  'Your Personal Study Planner',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Manage your courses, choose your study time '
                  'and create an AI-powered study schedule.',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // COURSES
          _buildCoursesSection(),

          const SizedBox(height: 20),

          // DAILY STUDY TIME
          const Text(
            '2. Daily Study Time',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: DropdownButtonFormField<int>(
                initialValue: dailyMinutes,
                decoration: const InputDecoration(
                  labelText: 'Available time per day',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.schedule),
                ),
                items: const [
                  DropdownMenuItem(value: 60, child: Text('1 hour')),
                  DropdownMenuItem(value: 120, child: Text('2 hours')),
                  DropdownMenuItem(value: 180, child: Text('3 hours')),
                  DropdownMenuItem(value: 240, child: Text('4 hours')),
                ],
                onChanged: isGenerating
                    ? null
                    : (value) async {
                        if (value != null) {
                          setState(() {
                            dailyMinutes = value;
                            planGenerated = false;
                            completedItems.clear();
                          });

                          await _savePlan();
                        }
                      },
              ),
            ),
          ),

          const SizedBox(height: 20),

          // GENERATE BUTTON
          SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: isGenerating || subjects.isEmpty || courseError != null
                  ? null
                  : generatePlan,
              icon: isGenerating
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(
                isGenerating
                    ? 'Generating AI Study Plan...'
                    : 'Generate My Study Plan',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.deepPurple.shade200,
                disabledForegroundColor: Colors.white,
              ),
            ),
          ),

          // GENERATED STUDY PLAN
          if (planGenerated) ...[
            const SizedBox(height: 28),

            const Text(
              '3. Your AI Study Schedule',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Study progress'),
                        Text(
                          '$completedCount / $totalItems completed',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.deepPurple,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      color: Colors.deepPurple,
                      backgroundColor: Colors.deepPurple.shade50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ],
                ),
              ),
            ),

            ...List.generate(generatedPlan.length, (index) {
              final item = generatedPlan[index];

              final subject = item['subject']?.toString() ?? 'Study';

              final task = item['task']?.toString() ?? subject;

              final duration = item['duration'] ?? item['minutes'] ?? 0;

              final day = item['day']?.toString() ?? '';

              final priority = item['priority']?.toString() ?? '';

              final isCompleted = completedItems.contains(index);

              final details = [
                if (duration.toString() != '0') '$duration minutes',
                if (day.isNotEmpty) day,
                if (priority.isNotEmpty) 'Priority: $priority',
              ].join(' • ');

              return Card(
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 10),
                child: CheckboxListTile(
                  value: isCompleted,
                  activeColor: Colors.deepPurple,
                  controlAffinity: ListTileControlAffinity.leading,
                  secondary: const Icon(
                    Icons.menu_book,
                    color: Colors.deepPurple,
                  ),
                  title: Text(
                    task,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      decoration: isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      '$subject${details.isNotEmpty ? ' • $details' : ''}',
                    ),
                  ),
                  onChanged: (checked) async {
                    setState(() {
                      if (checked == true) {
                        completedItems.add(index);
                      } else {
                        completedItems.remove(index);
                      }
                    });

                    await _savePlan();
                  },
                ),
              );
            }),

            // AI ADVICE
            if (aiAdvice.isNotEmpty) ...[
              const SizedBox(height: 12),

              Card(
                color: Colors.deepPurple.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.lightbulb, color: Colors.deepPurple),
                          SizedBox(width: 8),
                          Text(
                            'AI Study Advice',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.deepPurple,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        aiAdvice,
                        style: const TextStyle(fontSize: 14, height: 1.5),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
