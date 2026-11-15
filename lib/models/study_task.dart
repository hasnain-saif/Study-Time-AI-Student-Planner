class StudyTask {
  final String title;
  final String subject;
  final String dueDate;
  final bool isCompleted;

  const StudyTask({
    required this.title,
    required this.subject,
    required this.dueDate,
    this.isCompleted = false,
  });
}
