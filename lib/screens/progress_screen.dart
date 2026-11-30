import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Simple immutable model representing a single topic's completion percentage.
class _TopicProgress {
  final String title;
  final double progress; // Value between 0.0 and 1.0 (e.g., 0.85 = 85%)

  const _TopicProgress({
    required this.title,
    required this.progress,
  });
}

/// ProgressScreen (Profile tab) lets students monitor their overall
/// completion, key study statistics, and topic-by-topic mastery.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  // Sample progress data for Data Structures topics
  static const List<_TopicProgress> _dataStructuresProgress = [
    _TopicProgress(title: 'Arrays', progress: 1.0),
    _TopicProgress(title: 'Linked List', progress: 0.80),
    _TopicProgress(title: 'Stacks', progress: 0.70),
    _TopicProgress(title: 'Trees', progress: 0.50),
  ];

  // Sample progress data for Algorithms topics
  static const List<_TopicProgress> _algorithmsProgress = [
    _TopicProgress(title: 'Sorting (Bubble Sort)', progress: 0.90),
    _TopicProgress(title: 'Searching', progress: 0.75),
    _TopicProgress(title: 'Graph Algorithms', progress: 0.45),
    _TopicProgress(title: 'Dynamic Programming', progress: 0.30),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Page Title
          const Text(
            'My Progress',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Keep up the great work!',
            style: TextStyle(
              fontSize: 15,
              color: AppTheme.textGrey,
            ),
          ),

          const SizedBox(height: 22),

          // 2. Overall Progress Card (75% Circular Indicator)
          _buildOverallProgressCard(),

          const SizedBox(height: 20),

          // 3. Statistics Cards Row (Lessons, Quizzes, Learning Time)
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  icon: Icons.menu_book_rounded,
                  value: '15',
                  label: 'Completed\nLessons',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.quiz_rounded,
                  value: '8',
                  label: 'Completed\nQuizzes',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.access_time_rounded,
                  value: '12h 30m',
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
          _buildTopicProgressCard(_dataStructuresProgress),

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
          _buildTopicProgressCard(_algorithmsProgress),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  /// Builds the main purple hero card displaying a 75% circular progress ring.
  Widget _buildOverallProgressCard() {
    const double overallProgress = 0.75; // 75% overall completion

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.primaryPurple,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          // Circular progress ring with "75%" centered inside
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
                const Center(
                  child: Text(
                    '75%',
                    style: TextStyle(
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

          // Motivating summary text
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Overall Progress',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'You have completed 75% of the DSA curriculum. Almost there!',
                  style: TextStyle(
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

  /// Builds a grouped card listing each topic with its linear progress bar.
  Widget _buildTopicProgressCard(List<_TopicProgress> topics) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: List.generate(topics.length, (index) {
            final topic = topics[index];
            final int percent = (topic.progress * 100).round();

            return Padding(
              // Add spacing below every item except the last one
              padding: EdgeInsets.only(
                bottom: index == topics.length - 1 ? 0 : 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        topic.title,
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
                      value: topic.progress,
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