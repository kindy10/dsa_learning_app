import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../providers/progress_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// ProgressScreen (Profile tab) displays live overall completion,
/// study statistics, and topic-by-topic mastery from ProgressProvider.
class ProgressScreen extends StatelessWidget {
  /// Shared progress state passed down from MainShell.
  final ProgressProvider progressProvider;

  const ProgressScreen({
    super.key,
    required this.progressProvider,
  });

  @override
  Widget build(BuildContext context) {
    // Rebuilds automatically whenever ProgressProvider notifies listeners
    return ListenableBuilder(
      listenable: progressProvider,
      builder: (context, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Page Title & Logout Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'My Progress',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Log Out',
                    icon: const Icon(
                      Icons.logout_rounded,
                      color: AppTheme.primaryPurple,
                    ),
                    onPressed: () async {
                      // Signing out triggers the StreamBuilder in main.dart
                      // and automatically returns the user to AuthScreen
                      await FirebaseAuth.instance.signOut();
                    },
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // 2. Live Overall Progress Card (Circular Ring)
              _buildOverallProgressCard(),

              const SizedBox(height: 20),

              // 3. Live Statistics Cards Row (Lessons, Quizzes, Total Time)
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      icon: Icons.menu_book_rounded,
                      value: '${progressProvider.completedLessons}',
                      label: 'Completed\nLessons',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      icon: Icons.quiz_rounded,
                      value: '${progressProvider.completedQuizzes}',
                      label: 'Completed\nQuizzes',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      icon: Icons.access_time_rounded,
                      value: progressProvider.formattedLearningTime,
                      label: 'Total\nTime',
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // 4. Data Structures Progress Section
              const Text(
                'Data Structures Progress',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 12),
              _buildTopicProgressCard(progressProvider.dataStructuresProgress),

              const SizedBox(height: 24),

              // 5. Algorithms Progress Section
              const Text(
                'Algorithms Progress',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 12),
              _buildTopicProgressCard(progressProvider.algorithmsProgress),

              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  /// Builds the main purple hero card displaying the live circular progress ring.
  Widget _buildOverallProgressCard() {
    final double overallProgress = progressProvider.overallProgress;
    final int percent = (overallProgress * 100).round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.primaryPurple,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 76,
            height: 76,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: overallProgress,
                  strokeWidth: 8,
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  strokeCap: StrokeCap.round,
                ),
                Center(
                  child: Text(
                    '$percent%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Overall Progress',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'You have completed $percent% of the DSA curriculum. Keep going!',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Builds a compact white statistic card with a soft-purple icon badge.
  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.softPurple,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: AppTheme.primaryPurple,
                size: 20,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.textGrey,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds a grouped card listing each topic from a map with its linear progress bar.
  Widget _buildTopicProgressCard(Map<String, double> topicsMap) {
    final entries = topicsMap.entries.toList();

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: List.generate(entries.length, (index) {
            final entry = entries[index];
            final int percent = (entry.value * 100).round();

            return Padding(
              padding: EdgeInsets.only(
                bottom: index == entries.length - 1 ? 0 : 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        entry.key,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textDark,
                        ),
                      ),
                      Text(
                        '$percent%',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryPurple,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: entry.value,
                      minHeight: 8,
                      backgroundColor: AppTheme.softPurple,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppTheme.primaryPurple,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}