import 'package:flutter/material.dart';

import 'screens/SplashScreen.dart';


void main() {
  runApp(const DevOpsManager());
}

class DevOpsManager extends StatelessWidget {
  const DevOpsManager({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "DevOps Manager",
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: "Poppins",
      ),
      home: const SplashScreen(),
    );
  }
}