import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';

class ProfileScreen extends StatefulWidget {
  final String userId;

  const ProfileScreen({super.key, required this.userId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  UserModel? user;
  bool loading = true;

  String fatherName = '';
  String sapId = '';
  String semester = '';

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();

    fatherName = prefs.getString('fatherName') ?? '';
    sapId = prefs.getString('sapId') ?? '';
    semester = prefs.getString('semester') ?? '';

    final savedName = prefs.getString('name') ?? 'Student';
    final savedEmail = prefs.getString('email') ?? '';

    user = UserModel(
      id: widget.userId,
      name: savedName,
      email: savedEmail,
      fatherName: fatherName,
      sapId: sapId,
      semester: semester,
    );

    try {
      final serverUser = await ApiService.getProfile(widget.userId);

      if (serverUser != null) {
        // Use actual server/database values
        fatherName = serverUser.fatherName;
        sapId = serverUser.sapId;
        semester = serverUser.semester;

        user = serverUser;

        // Update local saved values
        await prefs.setString('name', serverUser.name);
        await prefs.setString('email', serverUser.email);
        await prefs.setString('fatherName', fatherName);
        await prefs.setString('sapId', sapId);
        await prefs.setString('semester', semester);
      }
    } catch (e) {
      debugPrint('Profile API error: $e');
    }

    if (mounted) {
      setState(() {
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = user?.name.isNotEmpty == true ? user!.name : 'Student';

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FC),
      appBar: AppBar(
        title: const Text('My Profile'),
        backgroundColor: Colors.blue.shade900,
        foregroundColor: Colors.white,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadProfile,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const SizedBox(height: 15),
                  CircleAvatar(
                    radius: 55,
                    backgroundColor: Colors.blue.shade100,
                    child: Icon(
                      Icons.person,
                      size: 60,
                      color: Colors.blue.shade900,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Center(
                    child: Text(
                      name,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade900,
                      ),
                    ),
                  ),
                  const Center(child: Text('Student Profile')),
                  const SizedBox(height: 25),
                  Card(
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          _item(Icons.person, 'Name', name),
                          const Divider(),
                          _item(
                            Icons.badge,
                            'SAP ID',
                            sapId.isEmpty ? 'Not provided' : sapId,
                          ),
                          const Divider(),
                          _item(
                            Icons.school,
                            'Semester',
                            semester.isEmpty ? 'Not provided' : semester,
                          ),
                          const Divider(),
                          _item(
                            Icons.email,
                            'Email',
                            user?.email ?? 'Not available',
                          ),
                          const Divider(),
                          _item(
                            Icons.family_restroom,
                            'Father Name',
                            fatherName.isEmpty ? 'Not provided' : fatherName,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _item(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue.shade800),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: Colors.black54, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
