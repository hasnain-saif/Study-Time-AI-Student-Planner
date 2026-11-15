import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/timetable_screen.dart';

void main() {
  runApp(const StudyTimeApp());
}

class StudyTimeApp extends StatelessWidget {
  const StudyTimeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Study Time',
      debugShowCheckedModeBanner: false, // ✅ removes the debug banner
      theme: ThemeData(primarySwatch: Colors.blue),
      // Start with LoginScreen
      home: const LoginScreen(),
      routes: {
        '/login': (_) => const LoginScreen(),
        '/signup': (_) => SignupScreen(),
        '/home': (_) => const HomeScreen(),
        // Removed '/profile' route because it requires userId at runtime
        '/timetable': (_) => const TimetableScreen(),
      },
    );
  }
}
