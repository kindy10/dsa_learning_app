import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/topic_lesson.dart';
import 'package:flutter/material.dart';
import '../models/quiz_question.dart';
import '../models/topic_lesson.dart';
import '../repositories/curriculum_repository.dart';
import '../repositories/quiz_repository.dart';

/// Result wrapper indicating whether curriculum data came from Cloud Firestore
/// or fell back to bundled offline lessons.
class CurriculumFetchResult {
  final List<TopicLesson> lessons;
  final bool isOfflineFallback;

  const CurriculumFetchResult({
    required this.lessons,
    required this.isOfflineFallback,
  });
}

/// CurriculumRepository abstracts Cloud Firestore access for `topics/{topicId}`.
/// Implements a one-time auto-seeder when `topics` is empty and graceful
/// offline fallback to `TopicLessonsRepository.defaultLessons`.
class CurriculumRepository {
  final FirebaseFirestore _firestore;

  CurriculumRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Fetches all topics ordered by `order`.
  /// If Firestore has no documents yet, seeds the default 8 topics in a batch.
  Future<CurriculumFetchResult> fetchTopics() async {
    try {
      final snapshot =
          await _firestore.collection('topics').orderBy('order').get();

      if (snapshot.docs.isEmpty) {
        await _seedDefaultTopics();
        return const CurriculumFetchResult(
          lessons: TopicLessonsRepository.defaultLessons,
          isOfflineFallback: false,
        );
      }

      final lessons = snapshot.docs
          .map((doc) => TopicLesson.fromMap(doc.id, doc.data()))
          .toList();

      return CurriculumFetchResult(
        lessons: lessons,
        isOfflineFallback: false,
      );
    } catch (e) {
      debugPrint('CurriculumRepository fallback to local lessons: $e');
      return const CurriculumFetchResult(
        lessons: TopicLessonsRepository.defaultLessons,
        isOfflineFallback: true,
      );
    }
  }

  /// Writes all 8 default lessons to `topics/{id}` in a single atomic batch.
  Future<void> _seedDefaultTopics() async {
    final batch = _firestore.batch();
    final topicsCollection = _firestore.collection('topics');

    for (final lesson in TopicLessonsRepository.defaultLessons) {
      final docRef = topicsCollection.doc(lesson.id);
      batch.set(docRef, lesson.toMap());
    }

    await batch.commit();
    debugPrint(
      'Seeded ${TopicLessonsRepository.defaultLessons.length} topics to Firestore.',
    );
  }
}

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

    final results = await Future.wait([
      _curriculumRepository.fetchTopics(),
      _quizRepository.fetchQuizzes(),
    ]);

    final topicResult = results[0] as CurriculumFetchResult;
    final quizResult = results[1] as QuizFetchResult;

    _topics = topicResult.lessons;
    _quizzes = quizResult.questions;
    _isOfflineFallback =
        topicResult.isOfflineFallback || quizResult.isOfflineFallback;
    _isLoading = false;
    notifyListeners();
  }
}