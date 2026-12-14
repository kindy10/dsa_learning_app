import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../providers/curriculum_provider.dart';
import '../providers/progress_provider.dart';
import 'home_screen.dart';
import 'modules_screen.dart';
import 'practice_screen.dart';
import 'progress_screen.dart';

/// MainShell holds the bottom navigation bar and the shared ProgressProvider
/// and CurriculumProvider so all four tabs stay synchronized with Cloud Firestore.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // Tracks the active tab index (0 = Home, 1 = Learn, 2 = Practice, 3 = Profile)
  int _currentIndex = 0;

  // Shared state instances that live for the entire lifecycle of MainShell
  final ProgressProvider _progressProvider = ProgressProvider();
  final CurriculumProvider _curriculumProvider = CurriculumProvider();

  @override
  void initState() {
    super.initState();
    // Fetch user progress and DSA curriculum topics from Cloud Firestore on login
    _progressProvider.loadUserProgress();
    _curriculumProvider.loadTopics();
  }

  @override
  void dispose() {
    // Always dispose ChangeNotifiers when the owning widget is removed
    _progressProvider.dispose();
    _curriculumProvider.dispose();
    super.dispose();
  }

  /// Helper method to switch tabs programmatically from child screens.
  void _switchTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      HomeScreen(
        progressProvider: _progressProvider,
        onNavigateToLearn: () => _switchTab(1),
        onNavigateToProfile: () => _switchTab(3),
      ),
      ModulesScreen(
        progressProvider: _progressProvider,
        curriculumProvider: _curriculumProvider,
      ),
      PracticeScreen(
        progressProvider: _progressProvider,
        curriculumProvider: _curriculumProvider,
      ),
      ProgressScreen(progressProvider: _progressProvider),
    ];

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _progressProvider,
          builder: (context, _) {
            // Show a clean loading spinner while fetching the user's Firestore doc
            if (_progressProvider.isLoading) {
              return const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryPurple),
              );
            }
            return screens[_currentIndex];
          },
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _switchTab,
        backgroundColor: Colors.white,
        indicatorColor: AppTheme.softPurple,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: AppTheme.primaryPurple),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book, color: AppTheme.primaryPurple),
            label: 'Learn',
          ),
          NavigationDestination(
            icon: Icon(Icons.quiz_outlined),
            selectedIcon: Icon(Icons.quiz, color: AppTheme.primaryPurple),
            label: 'Practice',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: AppTheme.primaryPurple),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}