import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../models/study_task.dart';
import '../models/timetable_model.dart';
import '../services/api_service.dart';
import 'profile_screen.dart';
import 'timetable_screen.dart';
import 'settings_screen.dart';
import 'login_screen.dart';
import 'ai_study_plan_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  UserModel? currentUser;
  List<StudyTask> tasks = [];
  List<TimetableModel> timetable = [];
  bool isLoading = true;
  bool tasksError = false;
  bool timetableError = false;
  String semesterValue = '';
  String sapIdValue = '';
  String nameValue = 'Student';
  String currentQuote = '';

  final quotes = const [
    'Study hard, dream big!',
    'Success is built on consistency.',
    'One step at a time leads to success.',
    'Learning never exhausts the mind.',
    "Today's effort, tomorrow's achievement.",
  ];

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('userId') ?? '';
    nameValue = prefs.getString('name') ?? 'Student';
    semesterValue = prefs.getString('semester') ?? '';
    sapIdValue = prefs.getString('sapId') ?? '';

    currentUser = UserModel(
      id: id,
      name: nameValue,
      email: prefs.getString('email') ?? '',
      fatherName: prefs.getString('fatherName') ?? '',
      sapId: sapIdValue,
      semester: semesterValue,
    );

    if (id.isNotEmpty) {
      try {
        final profile = await ApiService.getProfile(id);
        if (profile != null) {
          currentUser = UserModel(
            id: profile.id,
            name: profile.name,
            email: profile.email,
            fatherName: currentUser!.fatherName,
            sapId: sapIdValue,
            semester: semesterValue,
          );

          if (profile.name.isNotEmpty) {
            nameValue = profile.name;
          }
        }
      } catch (e) {
        debugPrint('Profile endpoint not available or failed: $e');
      }

      try {
        tasks = await ApiService.getTasks(id);
      } catch (e) {
        tasksError = true;
        debugPrint('Tasks load failed: $e');
      }

      try {
        timetable = await ApiService.getTimetable(id);
      } catch (e) {
        timetableError = true;
        debugPrint('Timetable load failed: $e');
      }
    }

    if (!mounted) return;

    setState(() {
      currentQuote = (quotes.toList()..shuffle()).first;
      isLoading = false;
    });
  }

  Future<void> refreshDashboard() async {
    setState(() {
      isLoading = true;
      tasksError = false;
      timetableError = false;
    });
    await loadDashboard();
  }

  Future<void> toggleTask(StudyTask task, bool completed) async {
    if (task.id.isEmpty) return;

    final index = tasks.indexWhere((t) => t.id == task.id);
    if (index < 0) return;

    final previous = tasks[index];

    setState(() {
      tasks[index] = StudyTask(
        id: previous.id,
        title: previous.title,
        subject: previous.subject,
        dueDate: previous.dueDate,
        isCompleted: completed,
      );
    });

    try {
      await ApiService.updateTaskStatus(task.id, completed);
    } catch (e) {
      setState(() {
        tasks[index] = previous;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('userId');
    await prefs.remove('name');
    await prefs.remove('email');
    await prefs.remove('fatherName');
    await prefs.remove('sapId');
    await prefs.remove('semester');

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void showAiStudyPlan() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AiStudyPlanScreen()),
    );
  }

  Widget sectionTitle(String title) => Text(
    title,
    style: TextStyle(
      fontSize: 19,
      fontWeight: FontWeight.bold,
      color: Colors.blue[900],
    ),
  );

  Widget infoCard(String title, String value, IconData icon) => Expanded(
    child: Card(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Colors.blue[800], size: 27),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 5),
            Text(
              value.isEmpty ? 'Not provided' : value,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> addTaskDialog() async {
    final titleController = TextEditingController();
    final dueController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add Study Task'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Task title'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Enter task title' : null,
              ),
              TextFormField(
                controller: dueController,
                decoration: const InputDecoration(
                  labelText: 'Due date (YYYY-MM-DD, optional)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (saved == true && currentUser?.id.isNotEmpty == true) {
      try {
        await ApiService.addTask(
          studentId: currentUser!.id,
          title: titleController.text.trim(),
          dueDate: dueController.text.trim().isEmpty
              ? null
              : dueController.text.trim(),
        );

        await refreshDashboard();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(e.toString().replaceFirst('Exception: ', '')),
            ),
          );
        }
      }
    }

    titleController.dispose();
    dueController.dispose();
  }

  Future<void> removeTask(StudyTask task) async {
    if (task.id.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete Task'),
        content: Text('Delete "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ApiService.deleteTask(task.id);
      await refreshDashboard();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  Widget taskCard(StudyTask task) => Card(
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 10),
    child: CheckboxListTile(
      value: task.isCompleted,
      activeColor: Colors.blue[800],
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(
        task.title,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          decoration: task.isCompleted ? TextDecoration.lineThrough : null,
          color: task.isCompleted ? Colors.grey : Colors.black87,
        ),
      ),
      subtitle: Text(
        '${task.subject}${task.dueDate.isEmpty ? '' : ' • Due ${task.dueDate}'}',
      ),
      onChanged: (value) => toggleTask(task, value ?? false),
      secondary: IconButton(
        tooltip: 'Delete task',
        icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
        onPressed: () => removeTask(task),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Study Time'),
          backgroundColor: Colors.blue[900],
          foregroundColor: Colors.white,
        ),
        body: Center(child: CircularProgressIndicator(color: Colors.blue[900])),
      );
    }

    final total = tasks.length;
    final done = tasks.where((t) => t.isCompleted).length;
    final progress = total == 0 ? 0.0 : done / total;
    final today = DateTime.now().weekday;

    final todaysClasses = timetable
        .where((entry) => TimetableModel.dayNumber(entry.day) == today)
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FC),
      appBar: AppBar(
        title: const Text(
          'Study Time',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.blue[900],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: refreshDashboard,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: logout,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: refreshDashboard,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome!',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue[900],
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Plan your day. Improve your learning.',
                style: TextStyle(color: Colors.black54, fontSize: 15),
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blue[900]!, Colors.blue[600]!],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.format_quote,
                      color: Colors.white70,
                      size: 28,
                    ),
                    Text(
                      '"$currentQuote"',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  infoCard('Semester', semesterValue, Icons.school),
                  const SizedBox(width: 10),
                  infoCard('SAP ID', sapIdValue, Icons.badge),
                ],
              ),
              const SizedBox(height: 22),
              sectionTitle('Study Progress'),
              const SizedBox(height: 10),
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
                          const Text('Tasks completed'),
                          Text(
                            '$done / $total',
                            style: TextStyle(
                              color: Colors.blue[900],
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: progress,
                        minHeight: 9,
                        backgroundColor: Colors.blue[50],
                        color: Colors.blue[700],
                        borderRadius: BorderRadius.circular(10),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${(progress * 100).round()}% completed',
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              sectionTitle('Quick Actions'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              TimetableScreen(studentId: currentUser?.id),
                        ),
                      ),
                      icon: const Icon(Icons.calendar_month),
                      label: const Text('Timetable'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: showAiStudyPlan,
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text('AI Study Plan'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  sectionTitle('Today’s Tasks'),
                  TextButton.icon(
                    onPressed: currentUser?.id.isNotEmpty == true
                        ? addTaskDialog
                        : null,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Task'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (tasksError)
                const Text('Could not load tasks. Pull down to retry.')
              else if (tasks.isEmpty)
                const Text('No study tasks found in your account yet.')
              else
                ...tasks.map(taskCard),
              const SizedBox(height: 15),
              sectionTitle('Upcoming Classes Today'),
              const SizedBox(height: 10),
              if (timetableError)
                const Text('Could not load timetable. Pull down to retry.')
              else if (todaysClasses.isEmpty)
                const Text('No classes scheduled for today.')
              else
                ...todaysClasses.map(
                  (entry) => Card(
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 9),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.blue[50],
                        child: Icon(Icons.schedule, color: Colors.blue[800]),
                      ),
                      title: Text(
                        entry.subject,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text('${entry.startTime} - ${entry.endTime}'),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.blue[900],
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.blue[200],
        currentIndex: 0,
        onTap: (index) {
          if (index == 1 && currentUser != null) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ProfileScreen(userId: currentUser!.id),
              ),
            );
          }

          if (index == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TimetableScreen(studentId: currentUser?.id),
              ),
            );
          }

          if (index == 3) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SettingsScreen(userId: currentUser?.id ?? ''),
              ),
            );
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
          BottomNavigationBarItem(
            icon: Icon(Icons.schedule),
            label: 'Timetable',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
