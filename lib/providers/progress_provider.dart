import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/coding_problem.dart';
import '../models/roadmap_progress.dart';
import '../models/study_streak.dart';
import '../models/topic_lesson.dart';
import '../repositories/problem_repository.dart';

/// ProgressProvider manages all persistent user learning state synced with
/// Cloud Firestore (`users/{uid}` and `users/{uid}/submissions/{problemId}`),
/// including profile display info, theme preference, bookmarks, daily study
/// streak/goal, topic progress, quiz scores, coding drafts, submissions, and
/// the 4-step DSA Skill Roadmap mastery state.
class ProgressProvider extends ChangeNotifier {
  static const Map<String, String> _defaultTopicTitles = {
    'arrays': 'Arrays',
    'linked_list': 'Linked List',
    'stacks': 'Stacks',
    'trees': 'Trees',
    'sorting': 'Sorting',
    'searching': 'Searching',
    'graphs': 'Graph Algorithms',
    'dp': 'Dynamic Programming',
  };

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final ProblemRepository _problemRepository;

  ProgressProvider({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    ProblemRepository? problemRepository,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _problemRepository = problemRepository ?? ProblemRepository();

  bool _isLoading = true;
  String _userName = 'Learner';
  bool _isDarkMode = false;
  int _completedLessons = 0;
  int _completedQuizzes = 0;
  int _bestQuizScorePercent = 0;
  int _totalLearningMinutes = 0;
  String _lastTopicTitle = 'Arrays';
  String _lastTopicCategory = 'Data Structures';
  bool _freeExploreMode = false;

  StudyStreakSnapshot _studyStreak = const StudyStreakSnapshot();
  Set<String> _passedTopicQuizzes = {};
  Set<String> _readTopicIds = {};
  Set<String> _visualizedTopicIds = {};
  Set<String> _bookmarkedTopicIds = {};
  Set<String> _bookmarkedProblemIds = {};
  Map<String, ProblemSubmission> _submissions = {};

  final Map<String, double> _dataStructuresProgress = {
    'Arrays': 0.0,
    'Linked List': 0.0,
    'Stacks': 0.0,
    'Trees': 0.0,
  };

  final Map<String, double> _algorithmsProgress = {
    'Sorting': 0.0,
    'Searching': 0.0,
    'Graph Algorithms': 0.0,
    'Dynamic Programming': 0.0,
  };

  // ==================== GETTERS ====================

  bool get isLoading => _isLoading;
  bool get isDarkMode => _isDarkMode;

  /// Display name shown on HomeScreen (Firestore `name` -> Auth displayName -> email prefix).
  String get userName {
    if (_userName.trim().isNotEmpty) return _userName.trim();
    final user = _auth.currentUser;
    if (user?.displayName != null && user!.displayName!.trim().isNotEmpty) {
      return user.displayName!.trim();
    }
    if (user?.email != null && user!.email!.contains('@')) {
      return user.email!.split('@').first;
    }
    return 'Learner';
  }

  int get completedLessons => _completedLessons;
  int get completedQuizzes => _completedQuizzes;
  int get bestQuizScorePercent => _bestQuizScorePercent;
  int get totalLearningMinutes => _totalLearningMinutes;
  String get lastTopicTitle => _lastTopicTitle;
  String get lastTopicCategory => _lastTopicCategory;
  bool get freeExploreMode => _freeExploreMode;

  // Daily Study Streak & Goal getters
  StudyStreakSnapshot get studyStreak => _studyStreak;
  int get currentStreak => _studyStreak.effectiveStreak(DateTime.now());
  int get longestStreak => _studyStreak.longestStreak;
  int get todayActivityCount =>
      _studyStreak.effectiveTodayCount(DateTime.now());
  int get dailyGoal => _studyStreak.dailyGoal;
  double get dailyGoalProgress => _studyStreak.goalProgress(DateTime.now());
  bool get isDailyGoalMet => _studyStreak.isDailyGoalMet(DateTime.now());

  /// Completion ratio (0.0 - 1.0) for the student's most recently practiced topic.
  double get lastTopicProgress {
    return _dataStructuresProgress[_lastTopicTitle] ??
        _algorithmsProgress[_lastTopicTitle] ??
        0.0;
  }

  Set<String> get passedTopicQuizzes => Set.unmodifiable(_passedTopicQuizzes);
  Set<String> get readTopicIds => Set.unmodifiable(_readTopicIds);
  Set<String> get visualizedTopicIds => Set.unmodifiable(_visualizedTopicIds);
  Set<String> get bookmarkedTopicIds => Set.unmodifiable(_bookmarkedTopicIds);
  Set<String> get bookmarkedProblemIds =>
      Set.unmodifiable(_bookmarkedProblemIds);
  Map<String, ProblemSubmission> get submissions =>
      Map.unmodifiable(_submissions);

  Map<String, double> get dataStructuresProgress =>
      Map.unmodifiable(_dataStructuresProgress);

  Map<String, double> get algorithmsProgress =>
      Map.unmodifiable(_algorithmsProgress);

  int get solvedProblemsCount => _submissions.values
      .where((s) => s.status == SubmissionStatus.solved)
      .length;

  /// Average completion ratio (0.0 - 1.0) across all 8 core DSA modules.
  double get overallProgress {
    final allValues = [
      ..._dataStructuresProgress.values,
      ..._algorithmsProgress.values,
    ];
    if (allValues.isEmpty) return 0.0;
    final total = allValues.reduce((a, b) => a + b);
    return (total / allValues.length).clamp(0.0, 1.0);
  }

  /// Human-readable total learning duration (e.g., "1h 25m" or "40m").
  String get formattedLearningTime {
    final int hours = _totalLearningMinutes ~/ 60;
    final int minutes = _totalLearningMinutes % 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }

  bool isTopicBookmarked(String topicId) =>
      _bookmarkedTopicIds.contains(topicId);

  bool isProblemBookmarked(String problemId) =>
      _bookmarkedProblemIds.contains(problemId);

  SubmissionStatus statusForProblem(String problemId) =>
      _submissions[problemId]?.status ?? SubmissionStatus.unsolved;

  bool hasSolvedTopicProblem(String topicId, List<CodingProblem> allProblems) {
    final topicProblemIds =
        allProblems.where((p) => p.topicId == topicId).map((p) => p.id);
    return topicProblemIds
        .any((id) => statusForProblem(id) == SubmissionStatus.solved);
  }

  // ==================== FIRESTORE SYNC ====================

  String _resolveAuthName(User user) {
    final displayName = user.displayName?.trim() ?? '';
    if (displayName.isNotEmpty) return displayName;
    final email = user.email ?? '';
    if (email.contains('@')) return email.split('@').first;
    return 'Learner';
  }

  void _syncThemeNotifier() {
    AppTheme.themeMode.value =
        _isDarkMode ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> loadUserProgress() async {
    final user = _auth.currentUser;
    if (user == null) {
      _isDarkMode = false;
      _syncThemeNotifier();
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();

      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        final savedName = (data['name'] as String?)?.trim() ?? '';
        _userName = savedName.isNotEmpty ? savedName : _resolveAuthName(user);
        _isDarkMode = (data['isDarkMode'] as bool?) ?? false;
        _syncThemeNotifier();

        _completedLessons = (data['completedLessons'] as num?)?.toInt() ?? 0;
        _completedQuizzes = (data['completedQuizzes'] as num?)?.toInt() ?? 0;
        _bestQuizScorePercent =
            (data['bestQuizScorePercent'] as num?)?.toInt() ?? 0;
        _totalLearningMinutes =
            (data['totalLearningMinutes'] as num?)?.toInt() ?? 0;
        _lastTopicTitle = (data['lastTopicTitle'] as String?) ?? 'Arrays';
        _lastTopicCategory =
            (data['lastTopicCategory'] as String?) ?? 'Data Structures';

        _studyStreak = StudyStreakCalculator.fromMap(data);
        _passedTopicQuizzes =
            Set<String>.from(data['passedTopicQuizzes'] ?? const []);
        _readTopicIds = Set<String>.from(data['readTopicIds'] ?? const []);
        _visualizedTopicIds =
            Set<String>.from(data['visualizedTopicIds'] ?? const []);
        _bookmarkedTopicIds =
            Set<String>.from(data['bookmarkedTopicIds'] ?? const []);
        _bookmarkedProblemIds =
            Set<String>.from(data['bookmarkedProblemIds'] ?? const []);

        final dsMap = data['dataStructuresProgress'];
        if (dsMap is Map) {
          dsMap.forEach((key, value) {
            if (value is num) {
              _dataStructuresProgress[key.toString()] =
                  value.toDouble().clamp(0.0, 1.0);
            }
          });
        }

        final algoMap = data['algorithmsProgress'];
        if (algoMap is Map) {
          algoMap.forEach((key, value) {
            if (value is num) {
              _algorithmsProgress[key.toString()] =
                  value.toDouble().clamp(0.0, 1.0);
            }
          });
        }
      } else {
        _userName = _resolveAuthName(user);
        await _saveToFirestore();
      }

      _submissions = await _problemRepository.fetchUserSubmissions();
    } catch (e) {
      debugPrint('Error loading user progress from Firestore: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _saveToFirestore() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await _firestore.collection('users').doc(user.uid).set({
        'name': userName,
        'email': user.email ?? '',
        'isDarkMode': _isDarkMode,
        'completedLessons': _completedLessons,
        'completedQuizzes': _completedQuizzes,
        'bestQuizScorePercent': _bestQuizScorePercent,
        'solvedProblemsCount': solvedProblemsCount,
        'totalLearningMinutes': _totalLearningMinutes,
        'lastTopicTitle': _lastTopicTitle,
        'lastTopicCategory': _lastTopicCategory,
        'dataStructuresProgress': _dataStructuresProgress,
        'algorithmsProgress': _algorithmsProgress,
        'passedTopicQuizzes': _passedTopicQuizzes.toList(),
        'readTopicIds': _readTopicIds.toList(),
        'visualizedTopicIds': _visualizedTopicIds.toList(),
        'bookmarkedTopicIds': _bookmarkedTopicIds.toList(),
        'bookmarkedProblemIds': _bookmarkedProblemIds.toList(),
        ..._studyStreak.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving user progress to Firestore: $e');
    }
  }

  void _recordStreakActivity() {
    _studyStreak =
        StudyStreakCalculator.recordActivity(_studyStreak, DateTime.now());
  }

  // ==================== PREFERENCES & BOOKMARKS ====================

  /// Toggles Light/Dark theme across the whole app and persists to Firestore.
  void toggleDarkMode(bool enabled) {
    if (_isDarkMode == enabled) return;
    _isDarkMode = enabled;
    _syncThemeNotifier();
    notifyListeners();
    _saveToFirestore();
  }

  /// Updates the student's daily study activity goal (clamped to 1..10).
  void setDailyGoal(int goal) {
    final safeGoal = goal.clamp(1, 10);
    if (_studyStreak.dailyGoal == safeGoal) return;
    _studyStreak = _studyStreak.copyWith(dailyGoal: safeGoal);
    notifyListeners();
    _saveToFirestore();
  }

  /// Saves or removes a topic from the student's revision bookmarks.
  void toggleTopicBookmark(String topicId) {
    if (_bookmarkedTopicIds.contains(topicId)) {
      _bookmarkedTopicIds.remove(topicId);
    } else {
      _bookmarkedTopicIds.add(topicId);
    }
    notifyListeners();
    _saveToFirestore();
  }

  /// Saves or removes a coding problem from the student's revision bookmarks.
  void toggleProblemBookmark(String problemId) {
    if (_bookmarkedProblemIds.contains(problemId)) {
      _bookmarkedProblemIds.remove(problemId);
    } else {
      _bookmarkedProblemIds.add(problemId);
    }
    notifyListeners();
    _saveToFirestore();
  }

  // ==================== LEARNING ACTIONS ====================

  void toggleFreeExploreMode(bool enabled) {
    if (_freeExploreMode == enabled) return;
    _freeExploreMode = enabled;
    notifyListeners();
  }

  /// Marks Step 1 (Learn) complete when a student opens a topic's hub.
  void markTopicTheoryRead(String topicId) {
    if (_readTopicIds.contains(topicId)) return;
    _readTopicIds.add(topicId);
    _recordStreakActivity();
    notifyListeners();
    _saveToFirestore();
  }

  /// Marks Step 2 (Visualize) complete and boosts topic mastery in Firestore.
  void recordTopicPractice({
    required String topic,
    required String category,
    String? topicId,
  }) {
    _completedLessons++;
    _totalLearningMinutes += 10;
    _lastTopicTitle = topic;
    _lastTopicCategory = category;

    if (topicId != null && topicId.isNotEmpty) {
      _visualizedTopicIds.add(topicId);
    }

    if (category == 'Data Structures') {
      final current = _dataStructuresProgress[topic] ?? 0.0;
      _dataStructuresProgress[topic] = (current + 0.25).clamp(0.0, 1.0);
    } else if (category == 'Algorithms') {
      final current = _algorithmsProgress[topic] ?? 0.0;
      _algorithmsProgress[topic] = (current + 0.25).clamp(0.0, 1.0);
    }

    _recordStreakActivity();
    notifyListeners();
    _saveToFirestore();
  }

  /// Marks Step 3 (Quiz) progress when a student finishes a Practice quiz.
  /// Credits only the tested topic when `topicId` is provided; awards a smaller
  /// across-the-board boost only for mixed "All Topics" quizzes.
  void recordQuizCompletion({
    required int score,
    required int total,
    String difficultyLabel = 'All',
    String? topicId,
    String? topicTitle,
  }) {
    if (total == 0) return;
    _completedQuizzes++;
    _totalLearningMinutes += 15;

    final int percent = ((score / total) * 100).round();
    if (percent > _bestQuizScorePercent) {
      _bestQuizScorePercent = percent;
    }

    if (score / total >= 0.6) {
      final double boost = difficultyLabel == 'Hard'
          ? 0.25
          : (difficultyLabel == 'Medium' ? 0.18 : 0.12);

      if (topicId != null && topicId.isNotEmpty) {
        _passedTopicQuizzes.add(topicId);
        final resolvedTitle = (topicTitle != null && topicTitle.isNotEmpty)
            ? topicTitle
            : _defaultTopicTitles[topicId];

        if (resolvedTitle != null) {
          _lastTopicTitle = resolvedTitle;
          if (_dataStructuresProgress.containsKey(resolvedTitle)) {
            _lastTopicCategory = 'Data Structures';
            _dataStructuresProgress[resolvedTitle] =
                (_dataStructuresProgress[resolvedTitle]! + boost)
                    .clamp(0.0, 1.0);
          } else if (_algorithmsProgress.containsKey(resolvedTitle)) {
            _lastTopicCategory = 'Algorithms';
            _algorithmsProgress[resolvedTitle] =
                (_algorithmsProgress[resolvedTitle]! + boost).clamp(0.0, 1.0);
          }
        }
      } else {
        final double mixedBoost = boost * 0.5;
        for (final key in _dataStructuresProgress.keys) {
          _dataStructuresProgress[key] =
              (_dataStructuresProgress[key]! + mixedBoost).clamp(0.0, 1.0);
        }
        for (final key in _algorithmsProgress.keys) {
          _algorithmsProgress[key] =
              (_algorithmsProgress[key]! + mixedBoost).clamp(0.0, 1.0);
        }
      }
    }

    _recordStreakActivity();
    notifyListeners();
    _saveToFirestore();
  }

  /// Auto-saves a student's work-in-progress code draft without incrementing
  /// `attemptsCount` or downgrading a previously solved problem.
  Future<void> saveCodeDraft({
    required CodingProblem problem,
    required String language,
    required String code,
    bool notify = true,
  }) async {
    final existing = _submissions[problem.id];
    if (existing != null &&
        existing.language == language &&
        existing.lastCode == code) {
      return;
    }

    final updated = ProblemSubmission(
      problemId: problem.id,
      status: existing?.status ?? SubmissionStatus.unsolved,
      language: language,
      lastCode: code,
      runtimeMs: existing?.runtimeMs ?? 0,
      attemptsCount: existing?.attemptsCount ?? 0,
    );

    _submissions[problem.id] = updated;
    if (notify) notifyListeners();
    await _problemRepository.saveSubmission(updated);
  }

  /// Marks Step 4 (Code) progress by saving the student's code submission and
  /// verdict to `users/{uid}/submissions/{problemId}`.
  Future<void> recordProblemSubmission({
    required CodingProblem problem,
    required String language,
    required String code,
    required bool accepted,
    required int runtimeMs,
  }) async {
    final existing = _submissions[problem.id];
    final alreadySolved = existing?.status == SubmissionStatus.solved;

    final nextStatus = (accepted || alreadySolved)
        ? SubmissionStatus.solved
        : SubmissionStatus.attempted;

    final updated = ProblemSubmission(
      problemId: problem.id,
      status: nextStatus,
      language: language,
      lastCode: code,
      runtimeMs: accepted ? runtimeMs : (existing?.runtimeMs ?? runtimeMs),
      attemptsCount: (existing?.attemptsCount ?? 0) + 1,
    );

    _submissions[problem.id] = updated;

    if (accepted && !alreadySolved) {
      _totalLearningMinutes += 20;
      _lastTopicTitle = problem.topicTitle;

      if (_dataStructuresProgress.containsKey(problem.topicTitle)) {
        _lastTopicCategory = 'Data Structures';
        _dataStructuresProgress[problem.topicTitle] =
            (_dataStructuresProgress[problem.topicTitle]! + 0.30)
                .clamp(0.0, 1.0);
      } else if (_algorithmsProgress.containsKey(problem.topicTitle)) {
        _lastTopicCategory = 'Algorithms';
        _algorithmsProgress[problem.topicTitle] =
            (_algorithmsProgress[problem.topicTitle]! + 0.30).clamp(0.0, 1.0);
      }
    }

    _recordStreakActivity();
    notifyListeners();
    await _problemRepository.saveSubmission(updated);
    await _saveToFirestore();
  }

  /// Evaluates the 4-step mastery & prerequisite unlock state for every topic
  /// on the DSA Skill Roadmap.
  Map<String, TopicMasterySnapshot> evaluateRoadmap({
    required List<TopicLesson> topics,
    required List<CodingProblem> problems,
  }) {
    return RoadmapEvaluator.evaluateAll(
      topics: topics,
      problems: problems,
      readTopicIds: _readTopicIds,
      visualizedTopicIds: _visualizedTopicIds,
      passedQuizTopicIds: _passedTopicQuizzes,
      submissions: _submissions,
      dsProgress: _dataStructuresProgress,
      algoProgress: _algorithmsProgress,
      freeExploreMode: _freeExploreMode,
    );
  }
}