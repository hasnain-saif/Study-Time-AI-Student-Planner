import 'package:flutter/material.dart';
import '../models/timetable_model.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({Key? key}) : super(key: key);

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  final List<TimetableModel> timetable = [
    TimetableModel(
      id: '1',
      subject: 'Mathematics',
      day: 'Monday',
      startTime: '10:00 AM',
      endTime: '11:00 AM',
    ),
    TimetableModel(
      id: '2',
      subject: 'Computer Science',
      day: 'Tuesday',
      startTime: '01:00 PM',
      endTime: '02:00 PM',
    ),
    TimetableModel(
      id: '3',
      subject: 'Database Systems',
      day: 'Wednesday',
      startTime: '11:00 AM',
      endTime: '12:00 PM',
    ),
  ];

  void showAddOrUpdateDialog({TimetableModel? existing}) {
    final subjectController = TextEditingController(
      text: existing?.subject ?? '',
    );
    final dayController = TextEditingController(text: existing?.day ?? '');
    final startController = TextEditingController(
      text: existing?.startTime ?? '',
    );
    final endController = TextEditingController(text: existing?.endTime ?? '');

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(existing == null ? 'Add Timetable Entry' : 'Update Entry'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: subjectController,
                decoration: const InputDecoration(labelText: 'Subject'),
              ),
              TextField(
                controller: dayController,
                decoration: const InputDecoration(labelText: 'Day'),
              ),
              TextField(
                controller: startController,
                decoration: const InputDecoration(labelText: 'Start Time'),
              ),
              TextField(
                controller: endController,
                decoration: const InputDecoration(labelText: 'End Time'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final subject = subjectController.text.trim();
              final day = dayController.text.trim();
              final start = startController.text.trim();
              final end = endController.text.trim();

              if (subject.isEmpty ||
                  day.isEmpty ||
                  start.isEmpty ||
                  end.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please fill in all fields.')),
                );
                return;
              }

              setState(() {
                if (existing == null) {
                  timetable.add(
                    TimetableModel(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      subject: subject,
                      day: day,
                      startTime: start,
                      endTime: end,
                    ),
                  );
                } else {
                  final index = timetable.indexWhere(
                    (entry) => entry.id == existing.id,
                  );

                  if (index != -1) {
                    timetable[index] = TimetableModel(
                      id: existing.id,
                      subject: subject,
                      day: day,
                      startTime: start,
                      endTime: end,
                    );
                  }
                }
              });

              Navigator.pop(dialogContext);

              subjectController.dispose();
              dayController.dispose();
              startController.dispose();
              endController.dispose();
            },
            child: Text(existing == null ? 'Add' : 'Update'),
          ),
        ],
      ),
    );
  }

  void deleteEntry(TimetableModel entry) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Entry'),
        content: Text('Delete ${entry.subject} from the timetable?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                timetable.removeWhere((item) => item.id == entry.id);
              });
              Navigator.pop(dialogContext);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Widget timetableCard(TimetableModel entry) {
    return Card(
      elevation: 2,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          backgroundColor: Colors.blue.shade50,
          child: Icon(Icons.schedule, color: Colors.blue.shade900),
        ),
        title: Text(
          entry.subject,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text('${entry.day}\n${entry.startTime} - ${entry.endTime}'),
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              showAddOrUpdateDialog(existing: entry);
            } else if (value == 'delete') {
              deleteEntry(entry);
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FC),
      appBar: AppBar(
        title: const Text('My Timetable'),
        backgroundColor: Colors.blue.shade900,
        foregroundColor: Colors.white,
      ),
      body: timetable.isEmpty
          ? const Center(
              child: Text(
                'No timetable entries yet.\nTap + to add a class.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Your Weekly Classes',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue.shade900,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Manage your subjects and study schedule.',
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 18),
                ...timetable.map(timetableCard),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddOrUpdateDialog(),
        backgroundColor: Colors.blue.shade900,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Class'),
      ),
    );
  }
}
