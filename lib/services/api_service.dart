import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/user_model.dart';
import '../models/timetable_model.dart';
import '../models/study_task.dart';

class ApiService {
  static const String baseUrl =
      'https://study-time-ai-student-planner-theta.vercel.app';

  static const Duration _timeout = Duration(seconds: 25);

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
  };

  static dynamic _decode(http.Response response) {
    if (response.body.isEmpty) return <String, dynamic>{};
    return jsonDecode(response.body);
  }

  static String _message(dynamic data, String fallback) {
    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }
    return fallback;
  }

  // =========================
  // STUDENT SIGNUP
  // =========================

  static Future<UserModel?> signup({
    required String name,
    required String fatherName,
    required String sapId,
    required String semester,
    required String email,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/signup'),
            headers: _headers,
            body: jsonEncode({
              'full_name': name.trim(),
              'father_name': fatherName.trim(),
              'sap_id': sapId.trim(),
              'semester': semester.trim(),
              'email': email.trim(),
              'password': password,
            }),
          )
          .timeout(_timeout);

      final data = _decode(response);

      if (response.statusCode == 201 && data is Map && data['student'] is Map) {
        return UserModel.fromJson({
          ...data['student'],
          'fatherName': fatherName,
          'sapId': sapId,
          'semester': semester,
        });
      }

      throw Exception(_message(data, 'Signup failed (${response.statusCode})'));
    } catch (e) {
      throw Exception(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  // =========================
  // STUDENT LOGIN
  // =========================

  static Future<UserModel?> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/login'),
            headers: _headers,
            body: jsonEncode({'email': email.trim(), 'password': password}),
          )
          .timeout(_timeout);

      final data = _decode(response);

      if (response.statusCode == 200 && data is Map && data['student'] is Map) {
        return UserModel.fromJson(data['student']);
      }

      throw Exception(_message(data, 'Login failed (${response.statusCode})'));
    } catch (e) {
      throw Exception(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  // =========================
  // GET STUDENT PROFILE
  // =========================

  static Future<UserModel?> getProfile(String userId) async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/profile/$userId'))
          .timeout(_timeout);

      final data = _decode(response);

      if (response.statusCode == 200 && data is Map) {
        return UserModel.fromJson(
          data['student'] is Map ? data['student'] : data,
        );
      }

      throw Exception(
        _message(data, 'Could not load profile (${response.statusCode})'),
      );
    } catch (e) {
      throw Exception(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  // =========================
  // UPDATE PASSWORD
  // =========================

  static Future<bool> updatePassword({
    required String userId,
    required String oldPassword,
    required String newPassword,
  }) async {
    final response = await http
        .put(
          Uri.parse('$baseUrl/update-password/$userId'),
          headers: _headers,
          body: jsonEncode({
            'oldPassword': oldPassword,
            'newPassword': newPassword,
          }),
        )
        .timeout(_timeout);

    final data = _decode(response);

    if (response.statusCode != 200) {
      throw Exception(_message(data, 'Password update failed'));
    }

    return true;
  }

  // =========================
  // GET STUDY TASKS
  // =========================

  static Future<List<StudyTask>> getTasks(String studentId) async {
    final response = await http
        .get(Uri.parse('$baseUrl/tasks/$studentId'))
        .timeout(_timeout);

    final data = _decode(response);

    if (response.statusCode != 200) {
      throw Exception(_message(data, 'Could not load tasks'));
    }

    final list = data is Map ? data['tasks'] : data;

    if (list is! List) return [];

    return list
        .map((item) => StudyTask.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  // =========================
  // ADD STUDY TASK
  // =========================

  static Future<String> addTask({
    required String studentId,
    required String title,
    String? description,
    String? dueDate,
    int? durationMinutes,
    String priority = 'Medium',
    int? subjectId,
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/tasks'),
          headers: _headers,
          body: jsonEncode({
            'student_id': int.tryParse(studentId) ?? studentId,
            'subject_id': subjectId,
            'title': title,
            'description': description,
            'due_date': dueDate,
            'duration_minutes': durationMinutes,
            'priority': priority,
          }),
        )
        .timeout(_timeout);

    final data = _decode(response);

    if (response.statusCode != 201) {
      throw Exception(_message(data, 'Could not add task'));
    }

    return (data['task_id'] ?? '').toString();
  }

  // =========================
  // UPDATE TASK STATUS
  // =========================

  static Future<void> updateTaskStatus(String taskId, bool completed) async {
    final response = await http
        .put(
          Uri.parse('$baseUrl/tasks/$taskId/status'),
          headers: _headers,
          body: jsonEncode({'status': completed ? 'Completed' : 'Pending'}),
        )
        .timeout(_timeout);

    final data = _decode(response);

    if (response.statusCode != 200) {
      throw Exception(_message(data, 'Could not update task'));
    }
  }

  // =========================
  // DELETE STUDY TASK
  // =========================

  static Future<void> deleteTask(String taskId) async {
    final response = await http
        .delete(Uri.parse('$baseUrl/tasks/$taskId'))
        .timeout(_timeout);

    final data = _decode(response);

    if (response.statusCode != 200) {
      throw Exception(_message(data, 'Could not delete task'));
    }
  }

  // ==================================================
  // STUDENT COURSES / SUBJECTS
  // ==================================================

  // GET STUDENT COURSES
  static Future<List<Map<String, dynamic>>> getSubjects(
    String studentId,
  ) async {
    final response = await http
        .get(Uri.parse('$baseUrl/subjects/$studentId'))
        .timeout(_timeout);

    final data = _decode(response);

    if (response.statusCode != 200) {
      throw Exception(_message(data, 'Could not load your courses'));
    }

    final list = data is Map ? data['subjects'] : data;

    if (list is! List) return [];

    return list.map((item) {
      final subject = Map<String, dynamic>.from(item);

      return {
        ...subject,
        'id': subject['id'] ?? subject['subject_id'],
        'subject_name': subject['subject_name']?.toString() ?? '',
      };
    }).toList();
  }

  // ADD STUDENT COURSE
  static Future<String> addSubject({
    required String studentId,
    required String subjectName,
    String color = 'blue',
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/subjects'),
          headers: _headers,
          body: jsonEncode({
            'student_id': int.tryParse(studentId) ?? studentId,
            'subject_name': subjectName.trim(),
            'color': color,
          }),
        )
        .timeout(_timeout);

    final data = _decode(response);

    if (response.statusCode != 201) {
      throw Exception(_message(data, 'Could not add course'));
    }

    return (data['subject_id'] ?? data['id'] ?? '').toString();
  }

  // UPDATE STUDENT COURSE
  static Future<void> updateSubject({
    required String subjectId,
    required String studentId,
    required String subjectName,
    String color = 'blue',
  }) async {
    final response = await http
        .put(
          Uri.parse('$baseUrl/subjects/$subjectId'),
          headers: _headers,
          body: jsonEncode({
            'student_id': int.tryParse(studentId) ?? studentId,
            'subject_name': subjectName.trim(),
            'color': color,
          }),
        )
        .timeout(_timeout);

    final data = _decode(response);

    if (response.statusCode != 200) {
      throw Exception(_message(data, 'Could not update course'));
    }
  }

  // DELETE STUDENT COURSE
  static Future<void> deleteSubject({
    required String subjectId,
    required String studentId,
  }) async {
    final response = await http
        .delete(
          Uri.parse('$baseUrl/subjects/$subjectId'),
          headers: _headers,
          body: jsonEncode({
            'student_id': int.tryParse(studentId) ?? studentId,
          }),
        )
        .timeout(_timeout);

    final data = _decode(response);

    if (response.statusCode != 200) {
      throw Exception(_message(data, 'Could not delete course'));
    }
  }

  // =========================
  // GET TIMETABLE
  // =========================

  static Future<List<TimetableModel>> getTimetable(String studentId) async {
    final response = await http
        .get(Uri.parse('$baseUrl/timetable/$studentId'))
        .timeout(_timeout);

    final data = _decode(response);

    if (response.statusCode != 200) {
      throw Exception(_message(data, 'Could not load timetable'));
    }

    final list = data is Map ? data['timetable'] : data;

    if (list is! List) return [];

    return list
        .map((item) => TimetableModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  // =========================
  // ADD TIMETABLE
  // =========================

  static Future<String> addTimetable(
    TimetableModel entry,
    String studentId,
  ) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/timetable'),
          headers: _headers,
          body: jsonEncode(entry.toApiJson(studentId)),
        )
        .timeout(_timeout);

    final data = _decode(response);

    if (response.statusCode != 201) {
      throw Exception(_message(data, 'Could not add timetable entry'));
    }

    return (data['timetable_id'] ?? '').toString();
  }

  // =========================
  // UPDATE TIMETABLE
  // =========================

  static Future<void> updateTimetable(
    TimetableModel entry,
    String studentId,
  ) async {
    final payload = entry.toApiJson(studentId)..remove('student_id');

    final response = await http
        .put(
          Uri.parse('$baseUrl/timetable/${entry.id}'),
          headers: _headers,
          body: jsonEncode(payload),
        )
        .timeout(_timeout);

    final data = _decode(response);

    if (response.statusCode != 200) {
      throw Exception(_message(data, 'Could not update timetable entry'));
    }
  }

  // =========================
  // DELETE TIMETABLE
  // =========================

  static Future<void> deleteTimetable(String id) async {
    final response = await http
        .delete(Uri.parse('$baseUrl/timetable/$id'))
        .timeout(_timeout);

    final data = _decode(response);

    if (response.statusCode != 200) {
      throw Exception(_message(data, 'Could not delete timetable entry'));
    }
  }

  // =========================
  // GENERATE AI STUDY PLAN
  // =========================

  static Future<Map<String, dynamic>> generateAiStudyPlan({
    required String studentId,
    required List<String> selectedSubjects,
    required int dailyMinutes,
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/ai-study-plan/generate/$studentId'),
          headers: _headers,
          body: jsonEncode({
            'selectedSubjects': selectedSubjects,
            'dailyMinutes': dailyMinutes,
          }),
        )
        .timeout(const Duration(seconds: 90));

    final data = _decode(response);

    if (response.statusCode != 200 || data is! Map) {
      throw Exception(_message(data, 'AI study plan generation failed'));
    }

    if (data['studyPlan'] is! Map) {
      throw Exception('Invalid AI study plan response');
    }

    return Map<String, dynamic>.from(data['studyPlan']);
  }
}
