import 'package:flutter/material.dart';
import '../models/quiz_question.dart';
import '../models/topic_lesson.dart';
import '../repositories/curriculum_repository.dart';
import '../repositories/quiz_repository.dart';

/// CurriculumProvider manages the loaded DSA topic lessons and quiz questions,
/// exposing filtered views to the presentation layer.
class CurriculumProvider extends ChangeNotifier {
  final CurriculumRepository _curriculumRepository;
  final QuizRepository _quizRepository;

  CurriculumProvider({
    CurriculumRepository? curriculumRepository,
    QuizRepository? quizRepository,
  })  : _curriculumRepository = curriculumRepository ?? CurriculumRepository(),
        _quizRepository = quizRepository ?? QuizRepository();

  List<TopicLesson> _topics = [];
  List<QuizQuestion> _quizzes = [];
  bool _isLoading = true;
  bool _isOfflineFallback = false;

  List<TopicLesson> get topics => List.unmodifiable(_topics);
  List<QuizQuestion> get quizzes => List.unmodifiable(_quizzes);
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

  List<QuizQuestion> getQuizzesForTopic(String topicId) =>
      _quizzes.where((q) => q.topicId == topicId).toList();

  /// Loads both topics and quizzes from Firestore concurrently
  /// (with auto-seeding and offline fallback).
  Future<void> loadTopics() async {
    _isLoading = true;
    notifyListeners();

    final topicFuture = _curriculumRepository.fetchTopics();
    final quizFuture = _quizRepository.fetchQuizzes();

    final topicResult = await topicFuture;
    final quizResult = await quizFuture;

    _topics = topicResult.lessons;
    _quizzes = quizResult.questions;
    _isOfflineFallback =
        topicResult.isOfflineFallback || quizResult.isOfflineFallback;
    _isLoading = false;
    notifyListeners();
  }
}