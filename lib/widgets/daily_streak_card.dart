import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../providers/progress_provider.dart';
import '../screens/cheat_sheet_screen.dart';

/// Displays the student's active daily study streak, circular daily goal ring,
/// best streak, and a quick shortcut to the Big-O & Pattern Cheat Sheet.
class DailyStreakCard extends StatelessWidget {
  final ProgressProvider progressProvider;

  const DailyStreakCard({
    super.key,
    required this.progressProvider,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: progressProvider,
      builder: (context, _) {
        final isDark = AppTheme.isDark(context);
        final streak = progressProvider.currentStreak;
        final longest = progressProvider.longestStreak;
        final todayCount = progressProvider.todayActivityCount;
        final goal = progressProvider.dailyGoal;
        final progress = progressProvider.dailyGoalProgress;
        final goalMet = progressProvider.isDailyGoalMet;

        final flameColor = streak > 0
            ? (isDark ? Colors.orange.shade300 : Colors.deepOrange.shade600)
            : AppTheme.textSecondary(context);
        final ringColor = goalMet
            ? (isDark ? Colors.green.shade300 : Colors.green.shade600)
            : AppTheme.accent(context);

        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Circular Daily Goal Ring
                SizedBox(
                  width: 58,
                  height: 58,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 58,
                        height: 58,
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 6,
                          backgroundColor: AppTheme.softAccent(context),
                          valueColor: AlwaysStoppedAnimation<Color>(ringColor),
                          strokeCap: StrokeCap.round,
                        ),
                      ),
                      goalMet
                          ? Icon(
                              Icons.check_rounded,
                              color: ringColor,
                              size: 26,
                            )
                          : Text(
                              '$todayCount/$goal',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary(context),
                              ),
                            ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),

                // Streak Text Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.local_fire_department_rounded,
                            size: 19,
                            color: flameColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            streak == 1 ? '1-Day Streak' : '$streak-Day Streak',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary(context),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        goalMet
                            ? 'Daily goal reached • Best: $longest days'
                            : 'Complete ${goal - todayCount} more today • Best: $longest d',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),

                // Cheat Sheet Shortcut
                IconButton.filledTonal(
                  tooltip: 'Big-O & Pattern Cheat Sheet',
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.softAccent(context),
                    foregroundColor: AppTheme.accent(context),
                  ),
                  icon: const Icon(Icons.table_chart_outlined, size: 20),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CheatSheetScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}