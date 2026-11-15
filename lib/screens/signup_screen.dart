import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../models/user_model.dart';
import 'home_screen.dart';

class SignupScreen extends StatefulWidget {
  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController nameCtrl = TextEditingController();
  final TextEditingController fatherCtrl = TextEditingController();
  final TextEditingController sapCtrl = TextEditingController();
  final TextEditingController semCtrl = TextEditingController();
  final TextEditingController emailCtrl = TextEditingController();
  final TextEditingController passCtrl = TextEditingController();
  bool loading = false;

  void _signup() async {
    final name = nameCtrl.text.trim();
    final father = fatherCtrl.text.trim();
    final sap = sapCtrl.text.trim();
    final sem = semCtrl.text.trim();
    final email = emailCtrl.text.trim();
    final password = passCtrl.text.trim();

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      Fluttertoast.showToast(msg: "Please fill name, email and password");
      return;
    }

    setState(() => loading = true);
    final UserModel? user = await ApiService.signup(
      name: name,
      fatherName: father,
      sapId: sap,
      semester: sem,
      email: email,
      password: password,
    );
    setState(() => loading = false);

    if (user != null && user.id.isNotEmpty) {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('userId', user.id);

      Fluttertoast.showToast(msg: "Signup successful");
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => HomeScreen()));
    } else {
      Fluttertoast.showToast(msg: "Signup failed (maybe email exists)");
    }
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    fatherCtrl.dispose();
    sapCtrl.dispose();
    semCtrl.dispose();
    emailCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Study Time - Signup'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(controller: nameCtrl, decoration: InputDecoration(labelText: 'Name')),
            SizedBox(height: 8),
            TextField(controller: fatherCtrl, decoration: InputDecoration(labelText: 'Father Name')),
            SizedBox(height: 8),
            TextField(controller: sapCtrl, decoration: InputDecoration(labelText: 'SAP ID')),
            SizedBox(height: 8),
            TextField(controller: semCtrl, decoration: InputDecoration(labelText: 'Semester')),
            SizedBox(height: 8),
            TextField(controller: emailCtrl, decoration: InputDecoration(labelText: 'Email')),
            SizedBox(height: 8),
            TextField(controller: passCtrl, decoration: InputDecoration(labelText: 'Password'), obscureText: true),
            SizedBox(height: 16),
            loading
                ? CircularProgressIndicator()
                : ElevatedButton(onPressed: _signup, child: Text('Signup')),
          ],
        ),
      ),
    );
  }
}
