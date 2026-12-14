// Description: Main entry point for the NeuraHome app, initializing Firebase and managing routes.
import 'dart:async'; // ✅ Required for StreamSubscription
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'onboarding_screen.dart';
import 'firebase_test_page.dart';
import 'firebase_options.dart';
import 'login_page.dart';
import 'home_dashboard_page.dart';
import 'camera_feed_page.dart';
import 'security_logs_page.dart';
import 'settings_page.dart';
import 'animated_loading_screen.dart';
import 'chat_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final prefs = await SharedPreferences.getInstance();
  final seenOnboarding = prefs.getBool('seenOnboarding') ?? false;

  runApp(RootApp(seenOnboarding: seenOnboarding));
}

class RootApp extends StatelessWidget {
  final bool seenOnboarding;

  const RootApp({super.key, required this.seenOnboarding});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: AnimatedLoadingScreen(),
          );
        } else if (snapshot.hasData) {
          return const NeuraHomeApp();
        } else {
          final startRoute = seenOnboarding ? '/login' : '/onboarding';
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            initialRoute: startRoute,
            routes: {
              '/onboarding': (context) => const OnboardingScreen(),
              '/login': (context) => const LoginPage(),
            },
            home: seenOnboarding ? const LoginPage() : const OnboardingScreen(),
          );
        }
      },
    );
  }
}

class NeuraHomeApp extends StatefulWidget {
  const NeuraHomeApp({super.key});

  @override
  State<NeuraHomeApp> createState() => _NeuraHomeAppState();
}

class _NeuraHomeAppState extends State<NeuraHomeApp> {
  ThemeMode _themeMode = ThemeMode.light;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('isDarkTheme') ?? false;
    setState(() {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    });
  }

  Future<void> _toggleTheme(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkTheme', isDark);
    setState(() {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NeuraHome',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData.from(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ).copyWith(
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Colors.white,
          selectedItemColor: Colors.indigo,
          unselectedItemColor: Colors.grey,
        ),
      ),
      darkTheme: ThemeData.from(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ).copyWith(
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Color.fromARGB(255, 44, 44, 165),
          selectedItemColor: Colors.white,
          unselectedItemColor: Color.fromARGB(255, 12, 12, 12),
        ),
      ),
      routes: {
        '/login': (context) => const LoginPage(),
        '/onboarding': (context) => const OnboardingScreen(),
      },
      home: MainPage(
        isDarkTheme: _themeMode == ThemeMode.dark,
        toggleTheme: _toggleTheme,
      ),
    );
  }
}

class MainPage extends StatefulWidget {
  final bool isDarkTheme;
  final Function(bool) toggleTheme;

  const MainPage({
    super.key,
    required this.isDarkTheme,
    required this.toggleTheme,
  });

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _currentIndex = 0;

  List<Widget> get _pages => [
        const HomeDashboardPage(),
        const CameraFeedPage(),
        const SecurityLogsPage(),
        SettingsPage(
          isDarkTheme: widget.isDarkTheme,
          toggleTheme: widget.toggleTheme,
        ),
        const FirebaseTestPage(),
        const ChatScreen(),
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        backgroundColor:
            Theme.of(context).bottomNavigationBarTheme.backgroundColor,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Colors.black,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.videocam),
            label: 'Camera',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.security),
            label: 'Security Logs',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.cloud_done),
            label: 'Firebase Test',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat),
            label: 'Chat',
          ),
        ],
      ),
    );
  }
}
