import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../providers/progress_provider.dart';
import 'home_screen.dart';
import 'modules_screen.dart';
import 'practice_screen.dart';
import 'progress_screen.dart';

/// MainShell is the root layout after the app launches.
/// It holds the bottom NavigationBar and switches between the 4 main tabs.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // Tracks the active tab index (0 = Home, 1 = Learn, 2 = Practice, 3 = Profile)
  int _currentIndex = 0;

  //Shared state instance that lives for the entire lifecycle of MainShell
  final ProgressProvider _progressProvider = ProgressProvider();

  @override
  void dispose(){
    //Always dispose ChangeNotifiers when the owning widget is removed
    _progressProvider.dispose();
    super.dispose();
  }
  @override
  void initState(){
    super.initState();
    //Fetch this user's saved progress from Cloud Firestore on login
    _progressProvider.loadUserProgress();
  }
  /// Helper method to switch tabs programmatically from child screens.
  void _switchTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Built inside build() so we can pass the _switchTab callback to HomeScreen
    final List<Widget> screens = [
      HomeScreen(
        progressProvider: _progressProvider,
        onNavigateToLearn: () => _switchTab(1),
        onNavigateToProfile: ()=> _switchTab(3),
        ),
       ModulesScreen(progressProvider: _progressProvider),
      //const Center(child: Text('Practice Quiz', style: TextStyle(fontSize: 20))),
       PracticeScreen(progressProvider: _progressProvider),
      //const Center(child: Text('My Progress', style: TextStyle(fontSize: 20))),
       ProgressScreen(progressProvider: _progressProvider)
    ];
    
    return Scaffold(
      body: SafeArea(
        // ListenableBuilder listens for loading completion from Firestore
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