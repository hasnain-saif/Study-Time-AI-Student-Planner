class TimetableModel {
  final String id;
  final String subject;
  final String day;
  final String startTime;
  final String endTime;
  final String? location;

  const TimetableModel({
    required this.id,
    required this.subject,
    required this.day,
    required this.startTime,
    required this.endTime,
    this.location,
  });

  factory TimetableModel.fromJson(Map<String, dynamic> json) {
    const days = <int, String>{
      1: 'Monday', 2: 'Tuesday', 3: 'Wednesday', 4: 'Thursday',
      5: 'Friday', 6: 'Saturday', 7: 'Sunday',
    };
    final rawDay = json['day_of_week'] ?? json['day'] ?? '';
    final dayNumber = int.tryParse(rawDay.toString());
    return TimetableModel(
      id: (json['id'] ?? json['timetable_id'] ?? json['_id'] ?? '').toString(),
      subject: (json['title'] ?? json['subject'] ?? '').toString(),
      day: dayNumber == null ? rawDay.toString() : (days[dayNumber] ?? rawDay.toString()),
      startTime: _displayTime(json['start_time'] ?? json['startTime']),
      endTime: _displayTime(json['end_time'] ?? json['endTime']),
      location: json['location']?.toString(),
    );
  }

  static String _displayTime(dynamic value) {
    if (value == null) return '';
    final text = value.toString();
    final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(text);
    if (match == null) return text;
    final hour = int.parse(match.group(1)!);
    final minute = match.group(2)!;
    final suffix = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    return '$displayHour:$minute $suffix';
  }

  static int dayNumber(String day) {
    const days = <String, int>{
      'monday': 1, 'tuesday': 2, 'wednesday': 3, 'thursday': 4,
      'friday': 5, 'saturday': 6, 'sunday': 7,
    };
    return days[day.trim().toLowerCase()] ?? 1;
  }

  static String toDatabaseTime(String value) {
    final text = value.trim().toUpperCase();
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)?$').firstMatch(text);
    if (match == null) return text;
    var hour = int.parse(match.group(1)!);
    final minute = match.group(2)!;
    final suffix = match.group(3);
    if (suffix == 'PM' && hour != 12) hour += 12;
    if (suffix == 'AM' && hour == 12) hour = 0;
    return '${hour.toString().padLeft(2, '0')}:$minute:00';
  }

  Map<String, dynamic> toApiJson(String studentId) => {
    'student_id': int.tryParse(studentId) ?? studentId,
    'title': subject,
    'day_of_week': dayNumber(day),
    'start_time': toDatabaseTime(startTime),
    'end_time': toDatabaseTime(endTime),
    'location': location,
  };
}
