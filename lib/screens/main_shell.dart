import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../providers/curriculum_provider.dart';
import '../providers/progress_provider.dart';
import 'home_screen.dart';
import 'modules_screen.dart';
import 'practice_screen.dart';
import 'progress_screen.dart';

/// MainShell holds the bottom navigation bar and shared Progress/Curriculum
/// providers so all four tabs stay synchronized across light and dark modes.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  final ProgressProvider _progressProvider = ProgressProvider();
  final CurriculumProvider _curriculumProvider = CurriculumProvider();

  @override
  void initState() {
    super.initState();
    _progressProvider.loadUserProgress();
    _curriculumProvider.loadTopics();
  }

  @override
  void dispose() {
    _progressProvider.dispose();
    _curriculumProvider.dispose();
    super.dispose();
  }

  void _switchTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.accent(context);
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
      ProgressScreen(
        progressProvider: _progressProvider,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _progressProvider,
          builder: (context, _) {
            if (_progressProvider.isLoading) {
              return Center(
                child: CircularProgressIndicator(color: accent),
              );
            }
            return screens[_currentIndex];
          },
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _switchTab,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: accent),
            label: 'Home',
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book, color: accent),
            label: 'Learn',
          ),
          NavigationDestination(
            icon: const Icon(Icons.quiz_outlined),
            selectedIcon: Icon(Icons.quiz, color: accent),
            label: 'Practice',
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: accent),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}