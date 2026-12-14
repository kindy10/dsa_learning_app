import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/coding_problem.dart';

typedef SubmissionMap = Map<String, ProblemSubmission>;

/// Result wrapper for problem catalog fetches.
class ProblemFetchResult {
  final List<CodingProblem> problems;
  final bool isOfflineFallback;

  const ProblemFetchResult({
    required this.problems,
    required this.isOfflineFallback,
  });
}

/// ProblemRepository manages Cloud Firestore persistence for:
/// 1. `problems/{problemId}` (public read + one-time auto-seeder + offline fallback)
/// 2. `users/{uid}/submissions/{problemId}` (private per-user drafts & solved state)
class ProblemRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  ProblemRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  /// Fetches all coding problems ordered by `order`.
  Future<ProblemFetchResult> fetchProblems() async {
    try {
      final snapshot =
          await _firestore.collection('problems').orderBy('order').get();

      if (snapshot.docs.isEmpty) {
        await _seedDefaultProblems();
        return const ProblemFetchResult(
          problems: DefaultProblemsRepository.defaultProblems,
          isOfflineFallback: false,
        );
      }

      final problems = snapshot.docs
          .map((doc) => CodingProblem.fromMap(doc.id, doc.data()))
          .toList();

      return ProblemFetchResult(
        problems: problems,
        isOfflineFallback: false,
      );
    } catch (e) {
      debugPrint('ProblemRepository fallback to local problems: $e');
      return const ProblemFetchResult(
        problems: DefaultProblemsRepository.defaultProblems,
        isOfflineFallback: true,
      );
    }
  }

  /// Writes all 8 default coding problems to `problems/{id}` in a single batch.
  Future<void> _seedDefaultProblems() async {
    final batch = _firestore.batch();
    final problemsCollection = _firestore.collection('problems');

    for (final problem in DefaultProblemsRepository.defaultProblems) {
      batch.set(problemsCollection.doc(problem.id), problem.toMap());
    }

    await batch.commit();
    debugPrint(
      'Seeded ${DefaultProblemsRepository.defaultProblems.length} coding problems to Firestore.',
    );
  }

  /// Loads all saved submissions for the currently signed-in student.
  Future<SubmissionMap> fetchUserSubmissions() async {
    final user = _auth.currentUser;
    if (user == null) return {};

    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('submissions')
          .get();

      final SubmissionMap result = {};
      for (final doc in snapshot.docs) {
        result[doc.id] = ProblemSubmission.fromMap(doc.id, doc.data());
      }
      return result;
    } catch (e) {
      debugPrint('Error loading user submissions: $e');
      return {};
    }
  }

  /// Persists a user's code draft and submission status to
  /// `users/{uid}/submissions/{problemId}`.
  Future<void> saveSubmission(ProblemSubmission submission) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('submissions')
          .doc(submission.problemId)
          .set({
        ...submission.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving submission: $e');
    }
  }
}