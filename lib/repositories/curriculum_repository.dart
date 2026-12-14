import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/topic_lesson.dart';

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