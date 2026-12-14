import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/coding_problem.dart';
import '../repositories/problem_repository.dart';

/// ProgressProvider manages the authenticated user's learning progress
/// and synchronizes every update with Cloud Firestore under `users/{uid}`.
class ProgressProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // True while fetching the user's document from Firestore on startup
  bool _isLoading = true;

  // User profile info
  String _userName = 'Student';

  // Default topic maps start at 0.0 (0%) for brand-new users
  Map<String, double> _dataStructuresProgress = {
    'Arrays': 0.0,
    'Linked List': 0.0,
    'Stacks': 0.0,
    'Trees': 0.0,
  };

  Map<String, double> _algorithmsProgress = {
    'Sorting': 0.0,
    'Searching': 0.0,
    'Graph Algorithms': 0.0,
    'Dynamic Programming': 0.0,
  };
  final ProblemRepository _problemRepository = ProblemRepository();
  Map<String, ProblemSubmission> _submissions = {};

  Map<String, ProblemSubmission> get submissions =>
      Map.unmodifiable(_submissions);

  int get solvedProblemsCount => _submissions.values
      .where((s) => s.status == SubmissionStatus.solved)
      .length;

  SubmissionStatus statusForProblem(String problemId) =>
      _submissions[problemId]?.status ?? SubmissionStatus.unsolved;

  bool hasSolvedTopicProblem(String topicId, List<CodingProblem> allProblems) {
    final topicProblemIds = allProblems
        .where((p) => p.topicId == topicId)
        .map((p) => p.id);
    return topicProblemIds
        .any((id) => statusForProblem(id) == SubmissionStatus.solved);
  }

  // Study counters (all start at 0 instead of fake defaults)
  int _completedLessons = 0;
  int _completedQuizzes = 0;
  int _totalLearningMinutes = 0;
  int _bestQuizScorePercent = 0;
  Set<String> _passedTopicQuizzes = {};

  int get bestQuizScorePercent => _bestQuizScorePercent;
  Set<String> get passedTopicQuizzes => Set.unmodifiable(_passedTopicQuizzes);

  // Most recently opened topic (empty until the user opens their first module)
  String _lastTopicTitle = '';
  String _lastTopicCategory = '';

  // --- Read-only getters exposed to the UI ---

  bool get isLoading => _isLoading;
  String get userName => _userName;

  Map<String, double> get dataStructuresProgress =>
      Map.unmodifiable(_dataStructuresProgress);

  Map<String, double> get algorithmsProgress =>
      Map.unmodifiable(_algorithmsProgress);

  int get completedLessons => _completedLessons;
  int get completedQuizzes => _completedQuizzes;
  String get lastTopicTitle => _lastTopicTitle;
  String get lastTopicCategory => _lastTopicCategory;

  /// Returns the progress (0.0 - 1.0) of the most recently visited topic.
  double get lastTopicProgress {
    return _dataStructuresProgress[_lastTopicTitle] ??
        _algorithmsProgress[_lastTopicTitle] ??
        0.0;
  }

  /// Calculates average completion across all 8 DSA topics.
  double get overallProgress {
    final allValues = [
      ..._dataStructuresProgress.values,
      ..._algorithmsProgress.values,
    ];
    if (allValues.isEmpty) return 0.0;
    final sum = allValues.reduce((a, b) => a + b);
    return sum / allValues.length;
  }

  /// Formats total learning minutes into a readable string like "0h 25m".
  String get formattedLearningTime {
    final int hours = _totalLearningMinutes ~/ 60;
    final int minutes = _totalLearningMinutes % 60;
    return '${hours}h ${minutes}m';
  }

  // --- Firestore Read & Write Methods ---

  /// Loads the currently signed-in user's progress document from Firestore.
  /// If this is their first login, creates a fresh document with 0% progress.
  Future<void> loadUserProgress() async {
    final User? user = _auth.currentUser;
    if (user == null) {
      _submissions = await _problemRepository.fetchUserSubmissions();
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final docRef = _firestore.collection('users').doc(user.uid);
      final snapshot = await docRef.get();

      if (snapshot.exists && snapshot.data() != null) {
        final data = snapshot.data()!;

        // Safely parse fields from Firestore (using fallbacks if any field is missing)
        _userName = (data['name'] as String?)?.isNotEmpty == true
            ? data['name'] as String
            : (user.displayName ?? 'Student');
        _completedLessons = (data['completedLessons'] as num?)?.toInt() ?? 0;
        _completedQuizzes = (data['completedQuizzes'] as num?)?.toInt() ?? 0;
        _totalLearningMinutes =
            (data['totalLearningMinutes'] as num?)?.toInt() ?? 0;
        _lastTopicTitle = (data['lastTopicTitle'] as String?) ?? '';
        _lastTopicCategory = (data['lastTopicCategory'] as String?) ?? '';
        _bestQuizScorePercent = (data['bestQuizScorePercent'] as num?)?.toInt() ?? 0;
        _passedTopicQuizzes = Set<String>.from(data['passedTopicQuizzes'] ?? const []);

        // Parse nested progress maps safely (Firestore may store 0 as int instead of double)
        if (data['dataStructuresProgress'] is Map) {
          final rawDs = data['dataStructuresProgress'] as Map;
          _dataStructuresProgress = {
            for (final key in _dataStructuresProgress.keys)
              key: (rawDs[key] as num?)?.toDouble() ?? 0.0,
          };
        }

        if (data['algorithmsProgress'] is Map) {
          final rawAlgo = data['algorithmsProgress'] as Map;
          _algorithmsProgress = {
            for (final key in _algorithmsProgress.keys)
              key: (rawAlgo[key] as num?)?.toDouble() ?? 0.0,
          };
        }
      } else {
        // First time this user has opened the app: initialize their Firestore document
        _userName = (user.displayName?.isNotEmpty == true)
            ? user.displayName!
            : 'Student';
        await _saveToFirestore();
      }
    } catch (e) {
      debugPrint('Error loading user progress from Firestore: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Writes the current in-memory state to `users/{uid}` in Cloud Firestore.
  /// SetOptions(merge: true) updates fields safely without wiping unrelated metadata.
  Future<void> _saveToFirestore() async {
    final User? user = _auth.currentUser;
    if (user == null) return;

    try {
      await _firestore.collection('users').doc(user.uid).set(
        {
          'name': _userName,
          'email': user.email ?? '',
          'completedLessons': _completedLessons,
          'completedQuizzes': _completedQuizzes,
          'totalLearningMinutes': _totalLearningMinutes,
          'bestQuizScorePercent': _bestQuizScorePercent,
          'passedTopicQuizzes': _passedTopicQuizzes.toList(),
          'lastTopicTitle': _lastTopicTitle,
          'lastTopicCategory': _lastTopicCategory,
          'dataStructuresProgress': _dataStructuresProgress,
          'algorithmsProgress': _algorithmsProgress,
          'updatedAt': FieldValue.serverTimestamp(),
          'solvedProblemsCount': solvedProblemsCount,
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('Error saving user progress to Firestore: $e');
    }
  }
  /// Saves a student's code attempt or accepted solution to Firestore
  /// (`users/{uid}/submissions/{problemId}`) and updates topic progress.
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
      if (_dataStructuresProgress.containsKey(problem.topicTitle)) {
        _dataStructuresProgress[problem.topicTitle] =
            (_dataStructuresProgress[problem.topicTitle]! + 0.30)
                .clamp(0.0, 1.0);
      } else if (_algorithmsProgress.containsKey(problem.topicTitle)) {
        _algorithmsProgress[problem.topicTitle] =
            (_algorithmsProgress[problem.topicTitle]! + 0.30)
                .clamp(0.0, 1.0);
      }
    }

    notifyListeners();
    await _problemRepository.saveSubmission(updated);
    await _saveToFirestore();
  }

  // --- User Learning Actions ---

  /// Called when a student opens an interactive visualizer or module.
  /// Updates UI immediately (optimistic update) and syncs to Firestore in the background.
  void recordTopicPractice({
    required String topic,
    required String category,
    double increment = 0.25,
  }) {
    _lastTopicTitle = topic;
    _lastTopicCategory = category;
    _totalLearningMinutes += 10;

    if (_dataStructuresProgress.containsKey(topic)) {
      final previous = _dataStructuresProgress[topic]!;
      final updated = (previous + increment).clamp(0.0, 1.0);
      _dataStructuresProgress[topic] = updated;

      if (previous < 1.0 && updated == 1.0) {
        _completedLessons++;
      }
    } else if (_algorithmsProgress.containsKey(topic)) {
      final previous = _algorithmsProgress[topic]!;
      final updated = (previous + increment).clamp(0.0, 1.0);
      _algorithmsProgress[topic] = updated;

      if (previous < 1.0 && updated == 1.0) {
        _completedLessons++;
      }
    }

    notifyListeners();
    _saveToFirestore();
  }

  /// Called when a student finishes a Practice quiz.
  /// Awards higher mastery boosts for Medium/Hard tiers and records passed topic IDs.
  void recordQuizCompletion({
    required int score,
    required int total,
    String difficultyLabel = 'All',
    String? topicId,
  }) {
    if (total == 0) return;
    _completedQuizzes++;
    _totalLearningMinutes += 15;

    final int percent = ((score / total) * 100).round();
    if (percent > _bestQuizScorePercent) {
      _bestQuizScorePercent = percent;
    }

    if (score / total >= 0.6) {
      if (topicId != null && topicId.isNotEmpty) {
        _passedTopicQuizzes.add(topicId);
      }

      final double boost = difficultyLabel == 'Hard'
          ? 0.25
          : (difficultyLabel == 'Medium' ? 0.18 : 0.12);

      for (final key in _dataStructuresProgress.keys) {
        _dataStructuresProgress[key] =
            (_dataStructuresProgress[key]! + boost).clamp(0.0, 1.0);
      }
      for (final key in _algorithmsProgress.keys) {
        _algorithmsProgress[key] =
            (_algorithmsProgress[key]! + boost).clamp(0.0, 1.0);
      }
    }

    notifyListeners();
    _saveToFirestore();
  }
}