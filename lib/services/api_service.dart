import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/user_model.dart';
import '../models/timetable_model.dart';

class ApiService {
  // <-- Your backend IP
  static const String baseUrl = "http://192.168.0.108:3000";

  // ---------------- SIGNUP ----------------
  static Future<UserModel?> signup({
    required String name,
    required String fatherName,
    required String sapId,
    required String semester,
    required String email,
    required String password,
  }) async {
    final url = Uri.parse('$baseUrl/signup'.trim());
    final body = {
      'name': name.trim(),
      'fatherName': fatherName.trim(),
      'sapId': sapId.trim(),
      'semester': semester.trim(),
      'email': email.trim(),
      'password': password.trim(),
    };

    try {
      final resp = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final userJson = data['user'];
        return UserModel.fromJson(userJson);
      } else {
        print("Signup failed: ${resp.statusCode} ${resp.body}");
        return null;
      }
    } catch (e) {
      print("Signup error: $e");
      return null;
    }
  }

  // ---------------- LOGIN ----------------
  static Future<UserModel?> login({
    required String email,
    required String password,
  }) async {
    final url = Uri.parse('$baseUrl/login'.trim());
    final body = {'email': email.trim(), 'password': password.trim()};

    try {
      final resp = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final userJson = data['user'];
        return UserModel.fromJson(userJson);
      } else {
        print("Login failed: ${resp.statusCode} ${resp.body}");
        return null;
      }
    } catch (e) {
      print("Login error: $e");
      return null;
    }
  }

  // ---------------- PROFILE ----------------
  static Future<UserModel?> getProfile(String userId) async {
    final url = Uri.parse('$baseUrl/profile/$userId'.trim());

    try {
      final resp = await http.get(url);

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        return UserModel.fromJson(data);
      } else {
        print("GetProfile failed: ${resp.statusCode} ${resp.body}");
        return null;
      }
    } catch (e) {
      print("GetProfile error: $e");
      return null;
    }
  }

  // ---------------- UPDATE PASSWORD ----------------
  static Future<bool> updatePassword({
    required String userId,
    required String oldPassword,
    required String newPassword,
  }) async {
    final url = Uri.parse('$baseUrl/update-password/$userId');

    try {
      final resp = await http.put(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'oldPassword': oldPassword, 'newPassword': newPassword}),
      );

      if (resp.statusCode == 200) {
        return true;
      } else {
        print("Update password failed: ${resp.statusCode} ${resp.body}");
        return false;
      }
    } catch (e) {
      print("Update password error: $e");
      return false;
    }
  }

  // ---------------- TIMETABLE ----------------

  // Get all timetable entries
  static Future<List<TimetableModel>> getTimetable() async {
    final url = Uri.parse('$baseUrl/timetable'.trim());

    try {
      final resp = await http.get(url);

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as List;
        return data.map((e) => TimetableModel.fromJson(e)).toList();
      } else {
        print("GetTimetable failed: ${resp.statusCode} ${resp.body}");
        return [];
      }
    } catch (e) {
      print("GetTimetable error: $e");
      return [];
    }
  }

  // Add entry
  static Future<TimetableModel?> addTimetable(TimetableModel entry) async {
    final url = Uri.parse('$baseUrl/timetable'.trim());

    try {
      final resp = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(entry.toJson()),
      );

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final entryJson = data['entry'] ?? data;
        return TimetableModel.fromJson(entryJson);
      } else {
        print("AddTimetable failed: ${resp.statusCode} ${resp.body}");
        return null;
      }
    } catch (e) {
      print("AddTimetable error: $e");
      return null;
    }
  }

  // Update entry
  static Future<TimetableModel?> updateTimetable(TimetableModel entry) async {
    final url = Uri.parse('$baseUrl/timetable/${entry.id}'.trim());

    try {
      final resp = await http.put(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(entry.toJson()),
      );

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final updated = data['updated'] ?? data;
        return TimetableModel.fromJson(updated);
      } else {
        print("UpdateTimetable failed: ${resp.statusCode} ${resp.body}");
        return null;
      }
    } catch (e) {
      print("UpdateTimetable error: $e");
      return null;
    }
  }

  // Delete entry by id
  static Future<bool> deleteTimetable(String id) async {
    final url = Uri.parse('$baseUrl/timetable/$id'.trim());

    try {
      final resp = await http.delete(url);
      return resp.statusCode == 200;
    } catch (e) {
      print("DeleteTimetable error: $e");
      return false;
    }
  }
}
