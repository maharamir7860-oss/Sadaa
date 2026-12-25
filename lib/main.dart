
import 'package:flutter/material.dart';

void main() {
  runApp(const SadaaApp());
}

class SadaaApp extends StatelessWidget {
  const SadaaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sadaa',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF101322),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B7CFF),
          brightness: Brightness.dark,
        ),
      ),
      home: const SadaaHome(),
    );
  }
}

class SadaaHome extends StatelessWidget {
  const SadaaHome({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.graphic_eq_rounded,
                    size: 90,
                    color: Color(0xFF9B8CFF),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'صدا',
                    style: TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'SADAA',
                    style: TextStyle(
                      fontSize: 18,
                      letterSpacing: 6,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 35),
                  const Text(
                    'السلام علیکم یار امیر!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'آپ کی ذاتی اسسٹنٹ صدا تیار ہو رہی ہے۔',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 35),
                  const CircularProgressIndicator(
                    color: Color(0xFF9B8CFF),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'ابتدائی ورژن',
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
