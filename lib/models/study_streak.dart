import 'dart:math' as math;

/// Immutable snapshot of a student's daily study streak and goal progress.
class StudyStreakSnapshot {
  final int currentStreak;
  final int longestStreak;
  final String? lastActiveDate; // Local calendar date formatted as 'YYYY-MM-DD'
  final int todayCount;
  final int dailyGoal; // Target number of study actions per day (1..10)

  const StudyStreakSnapshot({
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.lastActiveDate,
    this.todayCount = 0,
    this.dailyGoal = 2,
  });

  /// Effective streak displayed right now: drops to 0 if the student missed
  /// at least one full calendar day before `now`.
  int effectiveStreak(DateTime now) {
    final last = lastActiveDate;
    if (last == null || currentStreak <= 0) return 0;

    final todayKey = StudyStreakCalculator.formatDayKey(now);
    final diff = StudyStreakCalculator.daysBetween(last, todayKey);
    if (diff == null) return 0;
    return diff <= 1 ? currentStreak : 0;
  }

  /// Activity count specifically for `now`'s calendar day (resets visually to 0
  /// on a new day before the student logs their first action).
  int effectiveTodayCount(DateTime now) {
    final todayKey = StudyStreakCalculator.formatDayKey(now);
    return lastActiveDate == todayKey ? todayCount : 0;
  }

  bool isActiveToday(DateTime now) => effectiveTodayCount(now) > 0;

  bool isDailyGoalMet(DateTime now) =>
      effectiveTodayCount(now) >= math.max(1, dailyGoal);

  double goalProgress(DateTime now) {
    if (dailyGoal <= 0) return 1.0;
    return (effectiveTodayCount(now) / dailyGoal).clamp(0.0, 1.0);
  }

  StudyStreakSnapshot copyWith({
    int? currentStreak,
    int? longestStreak,
    String? lastActiveDate,
    int? todayCount,
    int? dailyGoal,
  }) {
    return StudyStreakSnapshot(
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      lastActiveDate: lastActiveDate ?? this.lastActiveDate,
      todayCount: todayCount ?? this.todayCount,
      dailyGoal: dailyGoal ?? this.dailyGoal,
    );
  }

  Map<String, dynamic> toMap() => {
        'currentStreak': currentStreak,
        'longestStreak': longestStreak,
        'lastActiveDate': lastActiveDate,
        'todayActivityCount': todayCount,
        'dailyGoal': dailyGoal,
      };
}

/// DST-safe date arithmetic for tracking daily streaks across local days.
class StudyStreakCalculator {
  static final RegExp _dayPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// Formats a local `DateTime` as `'YYYY-MM-DD'`.
  static String formatDayKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Parses a `'YYYY-MM-DD'` key into UTC midnight so daylight saving time
  /// shifts cannot cause 23-hour/25-hour off-by-one bugs.
  static DateTime? parseDayKey(String raw) {
    if (!_dayPattern.hasMatch(raw)) return null;
    final parts = raw.split('-');
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    return DateTime.utc(year, month, day);
  }

  /// Signed calendar-day difference (`toKey - fromKey`), or `null` if invalid.
  static int? daysBetween(String fromKey, String toKey) {
    final from = parseDayKey(fromKey);
    final to = parseDayKey(toKey);
    if (from == null || to == null) return null;
    return to.difference(from).inDays;
  }

  /// Reconstructs a `StudyStreakSnapshot` safely from a Firestore `users/{uid}` doc.
  static StudyStreakSnapshot fromMap(Map<String, dynamic> data) {
    final rawGoal = (data['dailyGoal'] as num?)?.toInt() ?? 2;
    return StudyStreakSnapshot(
      currentStreak: math.max(0, (data['currentStreak'] as num?)?.toInt() ?? 0),
      longestStreak: math.max(0, (data['longestStreak'] as num?)?.toInt() ?? 0),
      lastActiveDate: data['lastActiveDate'] as String?,
      todayCount:
          math.max(0, (data['todayActivityCount'] as num?)?.toInt() ?? 0),
      dailyGoal: rawGoal.clamp(1, 10),
    );
  }

  /// Records one learning action (reading a topic, launching a visualizer,
  /// finishing a quiz, or submitting code) and returns the updated snapshot.
  static StudyStreakSnapshot recordActivity(
    StudyStreakSnapshot current,
    DateTime now,
  ) {
    final todayKey = formatDayKey(now);
    final last = current.lastActiveDate;

    if (last == null) {
      return current.copyWith(
        currentStreak: 1,
        longestStreak: math.max(1, current.longestStreak),
        lastActiveDate: todayKey,
        todayCount: 1,
      );
    }

    final diff = daysBetween(last, todayKey);
    if (diff == null || diff > 1) {
      // Missed at least one full calendar day -> reset streak to 1.
      return current.copyWith(
        currentStreak: 1,
        longestStreak: math.max(1, current.longestStreak),
        lastActiveDate: todayKey,
        todayCount: 1,
      );
    }

    if (diff == 0 || diff < 0) {
      // Same calendar day (or device clock rolled backward) -> increment today's count safely.
      final ensuredStreak = math.max(1, current.currentStreak);
      return current.copyWith(
        currentStreak: ensuredStreak,
        longestStreak: math.max(ensuredStreak, current.longestStreak),
        todayCount: current.todayCount + 1,
      );
    }

    // Consecutive day (diff == 1) -> extend streak!
    final nextStreak = current.currentStreak + 1;
    return current.copyWith(
      currentStreak: nextStreak,
      longestStreak: math.max(nextStreak, current.longestStreak),
      lastActiveDate: todayKey,
      todayCount: 1,
    );
  }
}