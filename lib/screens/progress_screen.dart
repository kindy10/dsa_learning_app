import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../providers/progress_provider.dart';
import 'cheat_sheet_screen.dart';

/// ProgressScreen serves as the student's Profile & Analytics tab with synced
/// Dark Mode toggle, Daily Study Goal picker, Big-O Cheat Sheet shortcut,
/// topic mastery breakdown, and Sign Out action.
class ProgressScreen extends StatelessWidget {
  final ProgressProvider progressProvider;

  const ProgressScreen({
    super.key,
    required this.progressProvider,
  });

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text(
          'Your progress, drafts, bookmarks, and theme preference are saved to your account. Sign out now?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await FirebaseAuth.instance.signOut();
    AppTheme.themeMode.value = ThemeMode.light;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: progressProvider,
      builder: (context, _) {
        final isDark = AppTheme.isDark(context);
        final accent = AppTheme.accent(context);
        final softAccent = AppTheme.softAccent(context);
        final textPrimary = AppTheme.textPrimary(context);
        final textSecondary = AppTheme.textSecondary(context);
        final userEmail = FirebaseAuth.instance.currentUser?.email ?? '';
        final overallPercent = (progressProvider.overallProgress * 100).round();
        final bookmarkCount = progressProvider.bookmarkedTopicIds.length +
            progressProvider.bookmarkedProblemIds.length;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Profile & Progress',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 16),

              // 1. User Profile Header Card
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: softAccent,
                        child: Text(
                          progressProvider.userName.isNotEmpty
                              ? progressProvider.userName[0].toUpperCase()
                              : 'L',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              progressProvider.userName,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: textPrimary,
                              ),
                            ),
                            if (userEmail.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                userEmail,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: softAccent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$overallPercent%',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // 2. Learning Stats Summary Grid
              GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2.15,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildMetricTile(
                    context,
                    'Current Streak',
                    '${progressProvider.currentStreak}d (Best ${progressProvider.longestStreak}d)',
                    Icons.local_fire_department_rounded,
                    isDark
                        ? Colors.orange.shade300
                        : Colors.deepOrange.shade600,
                  ),
                  _buildMetricTile(
                    context,
                    'Best Quiz Score',
                    '${progressProvider.bestQuizScorePercent}%',
                    Icons.emoji_events_outlined,
                    accent,
                  ),
                  _buildMetricTile(
                    context,
                    'Problems Solved',
                    '${progressProvider.solvedProblemsCount}',
                    Icons.code_rounded,
                    isDark ? Colors.green.shade300 : Colors.green.shade700,
                  ),
                  _buildMetricTile(
                    context,
                    'Study Time',
                    progressProvider.formattedLearningTime,
                    Icons.timer_outlined,
                    isDark ? Colors.teal.shade300 : Colors.teal.shade700,
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // 3. Study Preferences & Tools
              Text(
                'Study Preferences',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwitchListTile.adaptive(
                      secondary: Icon(
                        progressProvider.isDarkMode
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_outlined,
                        color: accent,
                      ),
                      title: Text(
                        'Dark Mode',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'Synced to your account across devices',
                        style: TextStyle(fontSize: 12, color: textSecondary),
                      ),
                      value: progressProvider.isDarkMode,
                      activeTrackColor: AppTheme.primaryPurple,
                      onChanged: progressProvider.toggleDarkMode,
                    ),
                    Divider(height: 1, color: AppTheme.borderColor(context)),
                    ListTile(
                      leading: Icon(Icons.flag_outlined, color: accent),
                      title: Text(
                        'Daily Study Goal',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        '${progressProvider.todayActivityCount}/${progressProvider.dailyGoal} today • $bookmarkCount bookmarked',
                        style: TextStyle(fontSize: 12, color: textSecondary),
                      ),
                      trailing: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: progressProvider.dailyGoal,
                          dropdownColor: AppTheme.cardColor(context),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: textPrimary,
                          ),
                          items: const [1, 2, 3, 5, 8]
                              .map(
                                (g) => DropdownMenuItem(
                                  value: g,
                                  child: Text('$g / day'),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) progressProvider.setDailyGoal(val);
                          },
                        ),
                      ),
                    ),
                    Divider(height: 1, color: AppTheme.borderColor(context)),
                    ListTile(
                      leading: Icon(Icons.table_chart_outlined, color: accent),
                      title: Text(
                        'Big-O & Pattern Cheat Sheet',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'Complexity matrix & Python / C++ interview cues',
                        style: TextStyle(fontSize: 12, color: textSecondary),
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: textSecondary,
                      ),
                      onTap: () {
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

              const SizedBox(height: 20),

              // 4. Mastery Breakdown
              Text(
                'Topic Mastery',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildProgressSection(
                        context,
                        'Data Structures',
                        progressProvider.dataStructuresProgress,
                        accent,
                      ),
                      const SizedBox(height: 14),
                      _buildProgressSection(
                        context,
                        'Algorithms',
                        progressProvider.algorithmsProgress,
                        isDark ? Colors.teal.shade300 : Colors.teal.shade700,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // 5. Sign Out Button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _confirmSignOut(context),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text(
                    'Sign Out',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    foregroundColor:
                        isDark ? Colors.red.shade300 : Colors.red.shade700,
                    side: BorderSide(
                      color: isDark ? Colors.red.shade400 : Colors.red.shade300,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMetricTile(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressSection(
    BuildContext context,
    String heading,
    Map<String, double> entries,
    Color barColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          heading,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.bold,
            color: barColor,
          ),
        ),
        const SizedBox(height: 8),
        ...entries.entries.map((e) {
          final pct = (e.value * 100).round();
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      e.key,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    Text(
                      '$pct%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: e.value,
                    minHeight: 6,
                    backgroundColor: barColor.withValues(alpha: 0.16),
                    valueColor: AlwaysStoppedAnimation<Color>(barColor),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}