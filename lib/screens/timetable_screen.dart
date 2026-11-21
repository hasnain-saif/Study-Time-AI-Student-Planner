import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/timetable_model.dart';
import '../services/api_service.dart';

class TimetableScreen extends StatefulWidget {
  final String? studentId;
  const TimetableScreen({super.key, this.studentId});
  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  List<TimetableModel> timetable = [];
  bool loading = true;
  String studentId = '';
  static const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  @override
  void initState() { super.initState(); loadTimetable(); }

  Future<void> loadTimetable() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      studentId = widget.studentId ?? prefs.getString('userId') ?? '';
      if (studentId.isEmpty) throw Exception('Please log in again');
      timetable = await ApiService.getTimetable(studentId);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> showAddOrUpdateDialog({TimetableModel? existing}) async {
    final subject = TextEditingController(text: existing?.subject ?? '');
    final day = TextEditingController(text: existing?.day ?? 'Monday');
    final start = TextEditingController(text: existing?.startTime ?? '09:00 AM');
    final end = TextEditingController(text: existing?.endTime ?? '10:00 AM');
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: Text(existing == null ? 'Add Class' : 'Update Class'),
      content: Form(key: formKey, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: subject, decoration: const InputDecoration(labelText: 'Subject'), validator: (v) => v == null || v.trim().isEmpty ? 'Enter subject' : null),
        DropdownButtonFormField<String>(value: days.contains(day.text) ? day.text : 'Monday', decoration: const InputDecoration(labelText: 'Day'), items: days.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(), onChanged: (v) => day.text = v ?? 'Monday'),
        TextFormField(controller: start, decoration: const InputDecoration(labelText: 'Start time (e.g. 09:00 AM)'), validator: (v) => v == null || v.trim().isEmpty ? 'Enter start time' : null),
        TextFormField(controller: end, decoration: const InputDecoration(labelText: 'End time (e.g. 10:00 AM)'), validator: (v) => v == null || v.trim().isEmpty ? 'Enter end time' : null),
      ]))),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')), ElevatedButton(onPressed: () { if (formKey.currentState!.validate()) Navigator.pop(dialogContext, true); }, child: Text(existing == null ? 'Add' : 'Save'))],
    ));
    if (saved == true) {
      final entry = TimetableModel(id: existing?.id ?? '', subject: subject.text.trim(), day: day.text, startTime: start.text.trim(), endTime: end.text.trim());
      try {
        if (existing == null) { await ApiService.addTimetable(entry, studentId); }
        else { await ApiService.updateTimetable(entry, studentId); }
        await loadTimetable();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(existing == null ? 'Class added' : 'Class updated')));
      } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')))); }
    }
    subject.dispose(); day.dispose(); start.dispose(); end.dispose();
  }

  Future<void> deleteEntry(TimetableModel entry) async {
    final confirmed = await showDialog<bool>(context: context, builder: (c) => AlertDialog(title: const Text('Delete Class'), content: Text('Delete ${entry.subject}?'), actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')), ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete'))]));
    if (confirmed != true) return;
    try { await ApiService.deleteTimetable(entry.id); await loadTimetable(); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')))); }
  }

  Widget timetableCard(TimetableModel entry) => Card(color: Colors.white, elevation: 2, margin: const EdgeInsets.only(bottom: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), child: ListTile(
    contentPadding: const EdgeInsets.all(12), leading: CircleAvatar(backgroundColor: Colors.blue.shade50, child: Icon(Icons.schedule, color: Colors.blue.shade900)),
    title: Text(entry.subject, style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Padding(padding: const EdgeInsets.only(top: 6), child: Text('${entry.day}\n${entry.startTime} - ${entry.endTime}')), isThreeLine: true,
    trailing: PopupMenuButton<String>(onSelected: (v) { if (v == 'edit') showAddOrUpdateDialog(existing: entry); if (v == 'delete') deleteEntry(entry); }, itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit')), PopupMenuItem(value: 'delete', child: Text('Delete'))]),
  ));

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF3F6FC), appBar: AppBar(title: const Text('My Timetable'), backgroundColor: Colors.blue.shade900, foregroundColor: Colors.white, actions: [IconButton(onPressed: () { setState(() => loading = true); loadTimetable(); }, icon: const Icon(Icons.refresh))]),
    body: loading ? const Center(child: CircularProgressIndicator()) : timetable.isEmpty ? const Center(child: Text('No timetable entries yet.\nTap + to add a class.', textAlign: TextAlign.center, style: TextStyle(fontSize: 17))) : RefreshIndicator(onRefresh: loadTimetable, child: ListView(padding: const EdgeInsets.all(16), children: [Text('Your Weekly Classes', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: Colors.blue.shade900)), const SizedBox(height: 6), const Text('Manage your subjects and study schedule.', style: TextStyle(color: Colors.black54)), const SizedBox(height: 18), ...timetable.map(timetableCard)])),
    floatingActionButton: FloatingActionButton.extended(onPressed: studentId.isEmpty ? null : () => showAddOrUpdateDialog(), backgroundColor: Colors.blue.shade900, foregroundColor: Colors.white, icon: const Icon(Icons.add), label: const Text('Add Class')),
  );
}
