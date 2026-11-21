import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import 'home_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final nameCtrl = TextEditingController();
  final fatherCtrl = TextEditingController();
  final sapCtrl = TextEditingController();
  final semCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  bool loading = false;

  Future<void> signup() async {
    final name = nameCtrl.text.trim();
    final father = fatherCtrl.text.trim();
    final sap = sapCtrl.text.trim();
    final semester = semCtrl.text.trim();
    final email = emailCtrl.text.trim();
    final password = passCtrl.text;
    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name, email and password are required')));
      return;
    }
    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password must be at least 6 characters')));
      return;
    }
    setState(() => loading = true);
    try {
      final user = await ApiService.signup(name: name, fatherName: father, sapId: sap, semester: semester, email: email, password: password);
      if (user == null || user.id.isEmpty) throw Exception('Signup failed');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('userId', user.id);
      await prefs.setString('name', name);
      await prefs.setString('email', email);
      await prefs.setString('fatherName', father);
      await prefs.setString('sapId', sap);
      await prefs.setString('semester', semester);
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const HomeScreen()), (route) => false);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    nameCtrl.dispose(); fatherCtrl.dispose(); sapCtrl.dispose(); semCtrl.dispose(); emailCtrl.dispose(); passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Study Time - Signup')),
    body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(children: [
      TextField(controller: nameCtrl, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Name')),
      TextField(controller: fatherCtrl, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Father Name')),
      TextField(controller: sapCtrl, decoration: const InputDecoration(labelText: 'SAP ID')),
      TextField(controller: semCtrl, decoration: const InputDecoration(labelText: 'Semester')),
      TextField(controller: emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
      TextField(controller: passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Password (minimum 6 characters)')),
      const SizedBox(height: 20),
      SizedBox(width: double.infinity, child: ElevatedButton(onPressed: loading ? null : signup, child: loading ? const CircularProgressIndicator() : const Text('Create Account'))),
    ])),
  );
}
