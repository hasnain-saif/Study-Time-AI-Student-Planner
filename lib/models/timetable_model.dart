class TimetableModel {
  final String id;
  final String subject;
  final String day;
  final String startTime;
  final String endTime;

  TimetableModel({
    required this.id,
    required this.subject,
    required this.day,
    required this.startTime,
    required this.endTime,
  });

  factory TimetableModel.fromJson(Map<String, dynamic> json) {
    return TimetableModel(
      id: json['_id'] ?? json['id'] ?? '',
      subject: json['subject'] ?? '',
      day: json['day'] ?? '',
      startTime: json['startTime'] ?? '',
      endTime: json['endTime'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'subject': subject,
      'day': day,
      'startTime': startTime,
      'endTime': endTime,
    };
  }
}
