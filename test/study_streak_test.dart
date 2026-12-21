import 'package:dsa_learning_app/models/study_streak.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StudyStreakCalculator day math', () {
    test('formatDayKey pads single-digit months and days', () {
      expect(
        StudyStreakCalculator.formatDayKey(DateTime(2026, 3, 5)),
        '2026-03-05',
      );
    });

    test('daysBetween handles leap years and DST transition dates cleanly', () {
      expect(StudyStreakCalculator.daysBetween('2024-02-29', '2024-03-01'), 1);
      expect(StudyStreakCalculator.daysBetween('2026-03-08', '2026-03-09'), 1);
      expect(StudyStreakCalculator.daysBetween('2026-11-01', '2026-11-02'), 1);
      expect(StudyStreakCalculator.daysBetween('2026-12-20', '2026-12-21'), 1);
    });

    test('parseDayKey rejects malformed or out-of-range strings', () {
      expect(StudyStreakCalculator.parseDayKey('bad-date'), isNull);
      expect(StudyStreakCalculator.parseDayKey('2026-13-01'), isNull);
      expect(StudyStreakCalculator.parseDayKey('2026-00-10'), isNull);
      expect(StudyStreakCalculator.parseDayKey('2026-1-5'), isNull);
    });
  });

  group('StudyStreakCalculator.recordActivity', () {
    test('starts streak at 1 on first activity', () {
      final next = StudyStreakCalculator.recordActivity(
        const StudyStreakSnapshot(),
        DateTime(2026, 12, 21),
      );

      expect(next.currentStreak, 1);
      expect(next.longestStreak, 1);
      expect(next.todayCount, 1);
      expect(next.lastActiveDate, '2026-12-21');
    });

    test('increments todayCount without double-counting same-day streak', () {
      const initial = StudyStreakSnapshot(
        currentStreak: 3,
        longestStreak: 5,
        lastActiveDate: '2026-12-21',
        todayCount: 1,
      );

      final next = StudyStreakCalculator.recordActivity(
        initial,
        DateTime(2026, 12, 21, 22, 30),
      );

      expect(next.currentStreak, 3);
      expect(next.longestStreak, 5);
      expect(next.todayCount, 2);
    });

    test('extends streak and resets todayCount on consecutive calendar day', () {
      const initial = StudyStreakSnapshot(
        currentStreak: 4,
        longestStreak: 4,
        lastActiveDate: '2026-12-20',
        todayCount: 3,
      );

      final next = StudyStreakCalculator.recordActivity(
        initial,
        DateTime(2026, 12, 21),
      );

      expect(next.currentStreak, 5);
      expect(next.longestStreak, 5);
      expect(next.todayCount, 1);
      expect(next.lastActiveDate, '2026-12-21');
    });

    test('resets currentStreak to 1 after missing a full day while keeping longest', () {
      const initial = StudyStreakSnapshot(
        currentStreak: 7,
        longestStreak: 7,
        lastActiveDate: '2026-12-19',
        todayCount: 2,
      );

      final next = StudyStreakCalculator.recordActivity(
        initial,
        DateTime(2026, 12, 21),
      );

      expect(next.currentStreak, 1);
      expect(next.longestStreak, 7);
      expect(next.todayCount, 1);
    });

    test('does not corrupt streak if device clock moves backward', () {
      const initial = StudyStreakSnapshot(
        currentStreak: 3,
        longestStreak: 3,
        lastActiveDate: '2026-12-22',
        todayCount: 1,
      );

      final next = StudyStreakCalculator.recordActivity(
        initial,
        DateTime(2026, 12, 21),
      );

      expect(next.currentStreak, 3);
      expect(next.todayCount, 2);
    });
  });

  group('StudyStreakSnapshot effective state & serialization', () {
    test('effectiveStreak drops to 0 when stale and dailyGoal progress clamps', () {
      const stale = StudyStreakSnapshot(
        currentStreak: 6,
        longestStreak: 6,
        lastActiveDate: '2026-12-18',
        todayCount: 2,
        dailyGoal: 2,
      );
      expect(stale.effectiveStreak(DateTime(2026, 12, 21)), 0);
      expect(stale.effectiveTodayCount(DateTime(2026, 12, 21)), 0);
      expect(stale.isDailyGoalMet(DateTime(2026, 12, 21)), isFalse);

      const met = StudyStreakSnapshot(
        currentStreak: 6,
        longestStreak: 6,
        lastActiveDate: '2026-12-21',
        todayCount: 4,
        dailyGoal: 2,
      );
      expect(met.effectiveStreak(DateTime(2026, 12, 21)), 6);
      expect(met.goalProgress(DateTime(2026, 12, 21)), 1.0);
      expect(met.isDailyGoalMet(DateTime(2026, 12, 21)), isTrue);
    });

    test('fromMap clamps out-of-range values and round-trips via toMap', () {
      final parsed = StudyStreakCalculator.fromMap({
        'currentStreak': -2,
        'longestStreak': 10,
        'lastActiveDate': '2026-12-21',
        'todayActivityCount': -1,
        'dailyGoal': 25,
      });

      expect(parsed.currentStreak, 0);
      expect(parsed.longestStreak, 10);
      expect(parsed.todayCount, 0);
      expect(parsed.dailyGoal, 10);

      final roundTripped = StudyStreakCalculator.fromMap(parsed.toMap());
      expect(roundTripped.lastActiveDate, '2026-12-21');
      expect(roundTripped.dailyGoal, 10);
    });
  });
}