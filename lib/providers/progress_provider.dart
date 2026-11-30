import 'package:flutter/material.dart';

/// ProgressProvider manages the user's global learning progress across the app.
/// Extending ChangeNotifier allows any screen wrapped in a ListenableBuilder
/// to rebuild automatically whenever progress changes.
class ProgressProvider extends ChangeNotifier {
  // Tracks completion percentage (0.0 to 1.0) for each Data Structures topic
  final Map<String, double> _dataStructuresProgress = {
    'Arrays': 0.50,
    'Linked List': 0.60,
    'Stacks': 0.20,
    'Trees': 0.10,
  };

  // Tracks completion percentage (0.0 to 1.0) for each Algorithms topic
  final Map<String, double> _algorithmsProgress = {
    'Sorting': 0.40,
    'Searching': 0.25,
    'Graph Algorithms': 0.10,
    'Dynamic Programming': 0.0,
  };

  // Global study counters
  int _completedLessons = 7;
  int _completedQuizzes = 3;
  int _totalLearningMinutes = 215; // e.g., 3h 35m

  // Tracks the most recently opened topic for the Home Screen's "Continue Learning" card
  String _lastTopicTitle = 'Linked List';
  String _lastTopicCategory = 'Data Structures';

  // --- Read-only getters exposed to the UI ---

  Map<String, double> get dataStructuresProgress =>
      Map.unmodifiable(_dataStructuresProgress);

  Map<String, double> get algorithmsProgress =>
      Map.unmodifiable(_algorithmsProgress);

  int get completedLessons => _completedLessons;
  int get completedQuizzes => _completedQuizzes;
  String get lastTopicTitle => _lastTopicTitle;
  String get lastTopicCategory => _lastTopicCategory;

  /// Returns the progress (0.0 - 1.0) of whichever topic the user last visited.
  double get lastTopicProgress {
    return _dataStructuresProgress[_lastTopicTitle] ??
        _algorithmsProgress[_lastTopicTitle] ??
        0.0;
  }

  /// Calculates the average completion across all 8 Data Structures & Algorithms topics.
  double get overallProgress {
    final allValues = [
      ..._dataStructuresProgress.values,
      ..._algorithmsProgress.values,
    ];
    final sum = allValues.reduce((a, b) => a + b);
    return sum / allValues.length;
  }

  /// Formats total minutes into a readable string like "3h 35m".
  String get formattedLearningTime {
    final int hours = _totalLearningMinutes ~/ 60;
    final int minutes = _totalLearningMinutes % 60;
    return '${hours}h ${minutes}m';
  }

  // --- State update methods ---

  /// Called when a student opens an interactive visualizer or module.
  /// Increments that topic's progress (capped at 1.0) and updates "Continue Learning".
  void recordTopicPractice({
    required String topic,
    required String category,
    double increment = 0.20,
  }) {
    _lastTopicTitle = topic;
    _lastTopicCategory = category;
    _totalLearningMinutes += 10; // Reward 10 minutes of active study

    if (_dataStructuresProgress.containsKey(topic)) {
      final previous = _dataStructuresProgress[topic]!;
      final updated = (previous + increment).clamp(0.0, 1.0);
      _dataStructuresProgress[topic] = updated;

      // Count as a newly completed lesson the first time a topic hits 100%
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

    // Notify all listening screens (HomeScreen & ProgressScreen) to rebuild
    notifyListeners();
  }

  /// Called when a student finishes a Practice quiz.
  /// Increments quiz count and boosts overall study time.
  void recordQuizCompletion({required int score, required int total}) {
    _completedQuizzes++;
    _totalLearningMinutes += 15;

    // Bonus: if the student scores 70%+, give a small mastery boost to Stacks & Sorting
    if (score / total >= 0.7) {
      _dataStructuresProgress['Stacks'] =
          (_dataStructuresProgress['Stacks']! + 0.15).clamp(0.0, 1.0);
      _algorithmsProgress['Sorting'] =
          (_algorithmsProgress['Sorting']! + 0.15).clamp(0.0, 1.0);
    }

    notifyListeners();
  }
}