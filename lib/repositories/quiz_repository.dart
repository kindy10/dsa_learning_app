import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/quiz_question.dart';

/// Result wrapper indicating whether quiz questions came from Cloud Firestore
/// or fell back to the bundled offline bank.
class QuizFetchResult {
  final List<QuizQuestion> questions;
  final bool isOfflineFallback;

  const QuizFetchResult({
    required this.questions,
    required this.isOfflineFallback,
  });
}

/// QuizRepository abstracts Cloud Firestore access for `quizzes/{questionId}`.
/// Seeds `DefaultQuizzesRepository.defaultQuestions` automatically when empty
/// and falls back offline if the network is unreachable.
class QuizRepository {
  final FirebaseFirestore _firestore;

  QuizRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Fetches all quiz questions ordered by `order`.
  Future<QuizFetchResult> fetchQuizzes() async {
    try {
      final snapshot =
          await _firestore.collection('quizzes').orderBy('order').get();

      if (snapshot.docs.isEmpty) {
        await _seedDefaultQuizzes();
        return const QuizFetchResult(
          questions: DefaultQuizzesRepository.defaultQuestions,
          isOfflineFallback: false,
        );
      }

      final questions = snapshot.docs
          .map((doc) => QuizQuestion.fromMap(doc.id, doc.data()))
          .toList();

      return QuizFetchResult(
        questions: questions,
        isOfflineFallback: false,
      );
    } catch (e) {
      debugPrint('QuizRepository fallback to local questions: $e');
      return const QuizFetchResult(
        questions: DefaultQuizzesRepository.defaultQuestions,
        isOfflineFallback: true,
      );
    }
  }

  /// Writes all default questions to `quizzes/{id}` in a single atomic batch.
  Future<void> _seedDefaultQuizzes() async {
    final batch = _firestore.batch();
    final quizzesCollection = _firestore.collection('quizzes');

    for (final question in DefaultQuizzesRepository.defaultQuestions) {
      final docRef = quizzesCollection.doc(question.id);
      batch.set(docRef, question.toMap());
    }

    await batch.commit();
    debugPrint(
      'Seeded ${DefaultQuizzesRepository.defaultQuestions.length} quiz questions to Firestore.',
    );
  }
}