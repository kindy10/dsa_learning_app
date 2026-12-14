import 'package:flutter/material.dart';
import '../models/coding_problem.dart';
import '../models/quiz_question.dart';
import '../models/topic_lesson.dart';
import '../repositories/curriculum_repository.dart';
import '../repositories/problem_repository.dart';
import '../repositories/quiz_repository.dart';

/// CurriculumProvider manages the loaded DSA topic lessons, quiz questions,
/// and coding challenges, exposing filtered views to the presentation layer.
class CurriculumProvider extends ChangeNotifier {
  final CurriculumRepository _curriculumRepository;
  final QuizRepository _quizRepository;
  final ProblemRepository _problemRepository;

  CurriculumProvider({
    CurriculumRepository? curriculumRepository,
    QuizRepository? quizRepository,
    ProblemRepository? problemRepository,
  })  : _curriculumRepository = curriculumRepository ?? CurriculumRepository(),
        _quizRepository = quizRepository ?? QuizRepository(),
        _problemRepository = problemRepository ?? ProblemRepository();

  List<TopicLesson> _topics = [];
  List<QuizQuestion> _quizzes = [];
  List<CodingProblem> _problems = [];
  bool _isLoading = true;
  bool _isOfflineFallback = false;

  List<TopicLesson> get topics => List.unmodifiable(_topics);
  List<QuizQuestion> get quizzes => List.unmodifiable(_quizzes);
  List<CodingProblem> get problems => List.unmodifiable(_problems);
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

  List<CodingProblem> getProblemsForTopic(String topicId) =>
      _problems.where((p) => p.topicId == topicId).toList();

  /// Loads topics, quizzes, and coding problems from Firestore concurrently
  /// (with auto-seeding and offline fallback).
  Future<void> loadTopics() async {
    _isLoading = true;
    notifyListeners();

    final topicFuture = _curriculumRepository.fetchTopics();
    final quizFuture = _quizRepository.fetchQuizzes();
    final problemFuture = _problemRepository.fetchProblems();

    final topicResult = await topicFuture;
    final quizResult = await quizFuture;
    final problemResult = await problemFuture;

    _topics = topicResult.lessons;
    _quizzes = quizResult.questions;
    _problems = problemResult.problems;
    _isOfflineFallback = topicResult.isOfflineFallback ||
        quizResult.isOfflineFallback ||
        problemResult.isOfflineFallback;
    _isLoading = false;
    notifyListeners();
  }
}