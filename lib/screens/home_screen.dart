import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../providers/progress_provider.dart';

/// HomeScreen is the main dashboard of the DSA Learning App.
/// It listens to ProgressProvider via ListenableBuilder so overall progress
/// and "Continue Learning" update automatically whenever the user practices.
class HomeScreen extends StatelessWidget {
  /// Shared progress state passed down from MainShell.
  final ProgressProvider progressProvider;

  /// Callback to switch to the "Learn" tab (index 1).
  final VoidCallback onNavigateToLearn;

  /// Callback to switch to the "Profile" tab (index 3).
  final VoidCallback onNavigateToProfile;

  const HomeScreen({
    super.key,
    required this.progressProvider,
    required this.onNavigateToLearn,
    required this.onNavigateToProfile,
  });

  @override
  Widget build(BuildContext context) {
    // ListenableBuilder rebuilds only this screen whenever ProgressProvider notifies listeners
    return ListenableBuilder(
      listenable: progressProvider,
      builder: (context, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Top App Header ("DSA Learning" + clickable profile icon)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryPurple,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.code_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'DSA Learning',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark,
                        ),
                      ),
                    ],
                  ),
                  // Clickable profile avatar that redirects to the Profile tab
                  InkWell(
                    onTap: onNavigateToProfile,
                    customBorder: const CircleBorder(),
                    child: const CircleAvatar(
                      radius: 18,
                      backgroundColor: AppTheme.softPurple,
                      child: Icon(
                        Icons.person,
                        color: AppTheme.primaryPurple,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // 2. Welcome Message & Subtitle
              Text(
                'Welcome Back, ${progressProvider.userName}!',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Continue your learning journey.',
                style: TextStyle(
                  fontSize: 15,
                  color: AppTheme.textGrey,
                ),
              ),

              const SizedBox(height: 24),

              // 3. Live Overall Learning Progress Card
              _buildProgressCard(),

              const SizedBox(height: 24),

              // 4. Main Category Cards Section
              const Text(
                'Explore Topics',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _buildCategoryCard(
                      title: 'Data Structures',
                      subtitle: 'Lists, Stacks, Trees',
                      icon: Icons.account_tree_outlined,
                      onTap: onNavigateToLearn,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _buildCategoryCard(
                      title: 'Algorithms',
                      subtitle: 'Sorting & Searching',
                      icon: Icons.bar_chart_rounded,
                      onTap: onNavigateToLearn,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // 5. Dynamic "Continue Learning" Section
              const Text(
                'Continue Learning',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 12),
              _buildContinueLearningCard(),
            ],
          ),
        );
      },
    );
  }

  /// Builds the purple overall progress card using live data from ProgressProvider.
  Widget _buildProgressCard() {
    final double progressValue = progressProvider.overallProgress;
    final int percent = (progressValue * 100).round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.primaryPurple,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Overall Progress',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '$percent%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progressValue,
              minHeight: 8,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${progressProvider.completedLessons} lessons completed',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  /// Builds the Data Structures and Algorithms category cards.
  Widget _buildCategoryCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.softPurple,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: AppTheme.primaryPurple,
                  size: 26,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textGrey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Builds the "Continue Learning" card showing the user's most recently visited topic.
  Widget _buildContinueLearningCard() {
    //final int lastPercent = (progressProvider.lastTopicProgress * 100).round();
    final bool hasStarted = progressProvider.lastTopicTitle.isNotEmpty;
final String cardTitle =
    hasStarted ? progressProvider.lastTopicTitle : 'Start Your First Lesson';
final String cardSubtitle = hasStarted
    ? '${progressProvider.lastTopicCategory} • ${(progressProvider.lastTopicProgress * 100).round()}% completed'
    : 'Tap to explore Data Structures & Algorithms';
    return InkWell(
      onTap: onNavigateToLearn,
      borderRadius: BorderRadius.circular(16),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.softPurple,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.link_rounded,
                  color: AppTheme.primaryPurple,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cardTitle,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      cardSubtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textGrey,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: AppTheme.primaryPurple,
              ),
            ],
          ),
        ),
      ),
    );
  }
}