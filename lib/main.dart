import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/theme/unhinged_colors.dart';
import 'routes/app_routes.dart';
import 'features/auth/screens/auth_check_screen.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MaskifyApp());
}

class MaskifyApp extends StatelessWidget {
  const MaskifyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Maskify',
      debugShowCheckedModeBanner: false,
      theme: UnhingedTheme.darkTheme(),
      home: const AuthCheckScreen(),
      routes: AppRoutes.routes,
    );
  }
}