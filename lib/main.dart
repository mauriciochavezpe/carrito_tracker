import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'core/theme.dart';
import 'ui/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterForegroundTask.initCommunicationPort();
  runApp(const CarritoTrackerApp());
}

class CarritoTrackerApp extends StatelessWidget {
  const CarritoTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Carrito Tracker',
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      home: const SplashGate(),
    );
  }
}
