class StudyTask {
  final String id;
  final String title;
  final String subject;
  final String dueDate;
  final bool isCompleted;

  const StudyTask({
    this.id = '',
    required this.title,
    required this.subject,
    required this.dueDate,
    this.isCompleted = false,
  });

  factory StudyTask.fromJson(Map<String, dynamic> json) {
    final rawDate = json['due_date'];
    String date = '';
    if (rawDate != null) {
      date = rawDate.toString().split('T').first;
    }
    return StudyTask(
      id: (json['id'] ?? json['task_id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      subject: (json['subject_name'] ?? json['subject'] ?? json['subject_id'] ?? 'General').toString(),
      dueDate: date,
      isCompleted: (json['status'] ?? '').toString().toLowerCase() == 'completed',
    );
  }
}
