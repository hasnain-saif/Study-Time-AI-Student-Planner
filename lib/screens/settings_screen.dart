import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class SettingsScreen extends StatefulWidget {
  final String userId;
  const SettingsScreen({super.key, required this.userId});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final formKey = GlobalKey<FormState>();
  final oldPasswordController = TextEditingController();
  final newPasswordController = TextEditingController();
  bool isLoading = false;
  late String userId;

  @override
  void initState() { super.initState(); userId = widget.userId; loadUserId(); }
  Future<void> loadUserId() async {
    if (userId.isNotEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => userId = prefs.getString('userId') ?? '');
  }

  Future<void> updatePassword() async {
    if (!formKey.currentState!.validate()) return;
    if (userId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please log in again')));
      return;
    }
    setState(() => isLoading = true);
    try {
      await ApiService.updatePassword(userId: userId, oldPassword: oldPasswordController.text, newPassword: newPasswordController.text);
      oldPasswordController.clear(); newPasswordController.clear();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password updated successfully'), backgroundColor: Colors.green));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: Colors.red));
    } finally { if (mounted) setState(() => isLoading = false); }
  }

  @override
  void dispose() { oldPasswordController.dispose(); newPasswordController.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.blue[50], appBar: AppBar(title: const Text('Settings'), backgroundColor: Colors.blue[900], foregroundColor: Colors.white),
    body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Change Password', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blue[900])),
      const SizedBox(height: 16),
      Form(key: formKey, child: Column(children: [
        TextFormField(controller: oldPasswordController, obscureText: true, decoration: const InputDecoration(labelText: 'Current Password', prefixIcon: Icon(Icons.lock), filled: true, fillColor: Colors.white, border: OutlineInputBorder()), validator: (v) => v == null || v.isEmpty ? 'Enter current password' : null),
        const SizedBox(height: 16),
        TextFormField(controller: newPasswordController, obscureText: true, decoration: const InputDecoration(labelText: 'New Password', prefixIcon: Icon(Icons.lock_outline), filled: true, fillColor: Colors.white, border: OutlineInputBorder()), validator: (v) => v == null || v.length < 6 ? 'Password must be at least 6 characters' : null),
        const SizedBox(height: 20),
        SizedBox(width: double.infinity, height: 50, child: ElevatedButton(onPressed: isLoading ? null : updatePassword, child: isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('Update Password'))),
      ])),
    ])),
  );
}
