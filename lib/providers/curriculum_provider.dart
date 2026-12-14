import 'package:flutter/material.dart';
import '../models/topic_lesson.dart';
import '../repositories/curriculum_repository.dart';

/// CurriculumProvider manages the loaded DSA topic lessons and exposes
/// filtered views for Data Structures and Algorithms to the presentation layer.
class CurriculumProvider extends ChangeNotifier {
  final CurriculumRepository _repository;

  CurriculumProvider({CurriculumRepository? repository})
      : _repository = repository ?? CurriculumRepository();

  List<TopicLesson> _topics = [];
  bool _isLoading = true;
  bool _isOfflineFallback = false;

  List<TopicLesson> get topics => List.unmodifiable(_topics);
  bool get isLoading => _isLoading;
  bool get isOfflineFallback => _isOfflineFallback;

  List<TopicLesson> get dataStructures =>
      _topics.where((t) => t.category == 'Data Structures').toList();

  List<TopicLesson> get algorithms =>
      _topics.where((t) => t.category == 'Algorithms').toList();

  TopicLesson? getTopicById(String id) {
    for (final topic in _topics) {
      if (topic.id == id) return topic;
    }
    return null;
  }

  /// Loads topics from Firestore (or seeds/falls back to local lessons).
  Future<void> loadTopics() async {
    _isLoading = true;
    notifyListeners();

    final result = await _repository.fetchTopics();
    _topics = result.lessons;
    _isOfflineFallback = result.isOfflineFallback;
    _isLoading = false;
    notifyListeners();
  }
}