import 'package:flutter/material.dart';

class AiStudyPlanScreen extends StatefulWidget {
  const AiStudyPlanScreen({super.key});

  @override
  State<AiStudyPlanScreen> createState() => _AiStudyPlanScreenState();
}

class _AiStudyPlanScreenState extends State<AiStudyPlanScreen> {
  final List<String> subjects = [
    'Mathematics',
    'Computer Science',
    'Database Systems',
    'Artificial Intelligence',
    'Flutter Development',
  ];

  final Set<String> selectedSubjects = {
    'Mathematics',
    'Computer Science',
    'Artificial Intelligence',
  };

  int dailyMinutes = 120;
  bool planGenerated = false;
  final Set<int> completedItems = {};

  List<Map<String, dynamic>> get studyPlan {
    final selected = subjects
        .where((subject) => selectedSubjects.contains(subject))
        .toList();

    if (selected.isEmpty) return [];

    final baseMinutes = dailyMinutes ~/ selected.length;
    final extraMinutes = dailyMinutes % selected.length;

    return List.generate(selected.length, (index) {
      return {
        'subject': selected[index],
        'minutes': baseMinutes + (index < extraMinutes ? 1 : 0),
      };
    });
  }

  void generatePlan() {
    if (selectedSubjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one subject.')),
      );
      return;
    }

    setState(() {
      completedItems.clear();
      planGenerated = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final completedCount = completedItems.length;
    final totalItems = studyPlan.length;
    final progress = totalItems == 0 ? 0.0 : completedCount / totalItems;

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
                  'Choose your subjects and daily study time '
                  'to create a study schedule.',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          const Text(
            '1. Select Subjects',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),

          Card(
            color: Colors.white,
            child: Column(
              children: subjects.map((subject) {
                return CheckboxListTile(
                  title: Text(subject),
                  value: selectedSubjects.contains(subject),
                  activeColor: Colors.deepPurple,
                  onChanged: (checked) {
                    setState(() {
                      if (checked == true) {
                        selectedSubjects.add(subject);
                      } else {
                        selectedSubjects.remove(subject);
                      }
                      planGenerated = false;
                    });
                  },
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 20),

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
                value: dailyMinutes,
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
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      dailyMinutes = value;
                      planGenerated = false;
                    });
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 20),

          SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: generatePlan,
              icon: const Icon(Icons.auto_awesome),
              label: const Text(
                'Generate My Study Plan',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
              ),
            ),
          ),

          if (planGenerated) ...[
            const SizedBox(height: 28),
            const Text(
              '3. Your Daily Study Schedule',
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
            ...List.generate(studyPlan.length, (index) {
              final item = studyPlan[index];
              final isCompleted = completedItems.contains(index);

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
                    item['subject'] as String,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      decoration: isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  subtitle: Text('${item['minutes']} minutes'),
                  onChanged: (checked) {
                    setState(() {
                      if (checked == true) {
                        completedItems.add(index);
                      } else {
                        completedItems.remove(index);
                      }
                    });
                  },
                ),
              );
            }),
            const SizedBox(height: 12),
            const Text(
              'Prototype note: this schedule uses predefined subjects '
              'and a simple time-allocation rule. Live AI integration '
              'will be added in a later phase.',
              style: TextStyle(color: Colors.black54, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}
