import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'profile_screen.dart';
import 'timetable_screen.dart';
import 'settings_screen.dart';
import 'login_screen.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../data/mock_data.dart';
import 'ai_study_plan_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  UserModel? currentUser;
  bool isLoading = true;
  int _currentIndex = 0;

  String semesterValue = "5th Semester";
  String sapIdValue = "SAP-57029";
  String nameValue = "User";

  final Set<int> completedTasks = {};

  final List<String> quotes = [
    "Study hard, dream big!",
    "Success is built on consistency.",
    "One step at a time leads to success.",
    "Learning never exhausts the mind.",
    "Today's effort, tomorrow's achievement.",
  ];

  String currentQuote = "";

  @override
  void initState() {
    super.initState();
    loadUser();
  }

  Future<void> loadUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      nameValue = prefs.getString('name') ?? nameValue;
      semesterValue = prefs.getString('semester') ?? semesterValue;
      sapIdValue = prefs.getString('sapId') ?? sapIdValue;

      final userId = prefs.getString('userId');

      if (userId != null) {
        final user = await ApiService.getProfile(userId);

        if (user != null) {
          currentUser = user;

          if (user.name.isNotEmpty) {
            nameValue = user.name;
          }

          if (user.semester?.isNotEmpty == true) {
            semesterValue = user.semester!;
          }

          if (user.sapId?.isNotEmpty == true) {
            sapIdValue = user.sapId!;
          }
        }
      }
    } catch (e) {
      debugPrint('Load user error: $e');
    }

    if (!mounted) return;

    setState(() {
      currentQuote = (quotes.toList()..shuffle()).first;
      isLoading = false;
    });
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => LoginScreen()),
    );
  }

  void showAiStudyPlan() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AiStudyPlanScreen()),
    );
  }

  Widget sectionTitle(String title, {Widget? trailing}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: Colors.blue[900],
            ),
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget infoCard(String title, String value, IconData icon) {
    return Expanded(
      child: Card(
        elevation: 1,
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
                value,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget taskCard(int index) {
    final task = mockTasks[index];
    final isCompleted = completedTasks.contains(index);

    return Card(
      color: Colors.white,
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: CheckboxListTile(
        value: isCompleted,
        activeColor: Colors.blue[800],
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(
          task.title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            decoration: isCompleted ? TextDecoration.lineThrough : null,
            color: isCompleted ? Colors.grey : Colors.black87,
          ),
        ),
        subtitle: Text('${task.subject} • Due ${task.dueDate}'),
        onChanged: (value) {
          setState(() {
            if (value == true) {
              completedTasks.add(index);
            } else {
              completedTasks.remove(index);
            }
          });
        },
      ),
    );
  }

  Widget upcomingClass(String subject, String time) {
    return Card(
      color: Colors.white,
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 9),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue[50],
          child: Icon(Icons.schedule, color: Colors.blue[800]),
        ),
        title: Text(
          subject,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(time),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: Colors.blue[50],
        appBar: AppBar(
          title: const Text('Study Time'),
          backgroundColor: Colors.blue[900],
          foregroundColor: Colors.white,
        ),
        body: Center(child: CircularProgressIndicator(color: Colors.blue[900])),
      );
    }

    final totalTasks = mockTasks.length;
    final doneTasks = completedTasks.length;
    final progress = totalTasks == 0 ? 0.0 : doneTasks / totalTasks;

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
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: logout,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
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
              elevation: 1,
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
                          '$doneTasks / $totalTasks',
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
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => TimetableScreen()),
                      );
                    },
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

            sectionTitle('Today’s Tasks'),
            const SizedBox(height: 10),
            if (mockTasks.isEmpty)
              const Text('No tasks added yet.')
            else
              ...List.generate(mockTasks.length, taskCard),

            const SizedBox(height: 15),
            sectionTitle('Upcoming Classes Today'),
            const SizedBox(height: 10),
            upcomingClass('Mathematics', '10:00 AM - 11:00 AM'),
            upcomingClass('Physics', '1:00 PM - 2:00 PM'),
            upcomingClass('Computer Science', '3:00 PM - 4:00 PM'),
            const SizedBox(height: 20),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.blue[900],
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.blue[200],
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() => _currentIndex = index);

          switch (index) {
            case 0:
              break;
            case 1:
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProfileScreen(userId: currentUser?.id ?? '1'),
                ),
              );
              break;
            case 2:
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => TimetableScreen()),
              );
              break;
            case 3:
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SettingsScreen(userId: ''),
                ),
              );
              break;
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
