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
  final List<String> subjects = [
    'Mathematics',
    'Computer Science',
    'Database Systems',
    'Artificial Intelligence',
    'Flutter Development',
  ];

  Set<String> selectedSubjects = {
    'Mathematics',
    'Computer Science',
    'Artificial Intelligence',
  };

  int dailyMinutes = 120;
  bool planGenerated = false;
  bool isGenerating = false;
  bool isLoaded = false;

  Set<int> completedItems = {};

  List<Map<String, dynamic>> generatedPlan = [];
  String aiAdvice = '';

  String storagePrefix = 'ai_study_plan_guest_';

  @override
  void initState() {
    super.initState();
    _loadPlan();
  }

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

    if (!mounted) return;

    setState(() {
      if (savedSubjects != null) {
        selectedSubjects = savedSubjects.toSet();
      }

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
  }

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

  Future<void> generatePlan() async {
    if (selectedSubjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one subject.')),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();

    final studentId = prefs.getString('userId');

    if (studentId == null || studentId.isEmpty) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please login again.')));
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

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('AI study plan generated successfully!')),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isGenerating = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('AI generation failed: $e')));
    }
  }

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
                  'to create an AI-powered study schedule.',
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

                  onChanged: isGenerating
                      ? null
                      : (checked) async {
                          setState(() {
                            if (checked == true) {
                              selectedSubjects.add(subject);
                            } else {
                              selectedSubjects.remove(subject);
                            }

                            planGenerated = false;
                            completedItems.clear();
                          });

                          await _savePlan();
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

          SizedBox(
            height: 50,

            child: ElevatedButton.icon(
              onPressed: isGenerating ? null : generatePlan,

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
