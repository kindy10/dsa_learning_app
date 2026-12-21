import 'package:dsa_learning_app/models/coding_problem.dart';
import 'package:dsa_learning_app/models/quiz_question.dart';
import 'package:dsa_learning_app/models/topic_lesson.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TopicLesson & TopicLessonsRepository', () {
    test('contains 8 ordered topics with unique IDs and Python/C++ only', () {
      const lessons = TopicLessonsRepository.defaultLessons;
      expect(lessons.length, 8);
      expect(lessons.first.id, 'arrays');
      expect(lessons.last.id, 'dp');

      final ids = lessons.map((l) => l.id).toSet();
      expect(ids.length, lessons.length);

      for (final lesson in lessons) {
        expect(lesson.codeSnippets.containsKey('python'), isTrue);
        expect(lesson.codeSnippets.containsKey('cpp'), isTrue);
        expect(lesson.codeSnippets.containsKey('dart'), isFalse);
        expect(lesson.snippetFor('python').trim(), isNotEmpty);
        expect(lesson.snippetFor('cpp').trim(), isNotEmpty);
      }
    });

    test('toMap and fromMap preserve all lesson fields', () {
      final original = TopicLessonsRepository.defaultLessons.first;
      final restored = TopicLesson.fromMap(original.id, original.toMap());

      expect(restored.id, original.id);
      expect(restored.order, original.order);
      expect(restored.title, original.title);
      expect(restored.visualizerKey, original.visualizerKey);
      expect(restored.prerequisites, original.prerequisites);
      expect(restored.complexities.length, original.complexities.length);
      expect(restored.codeSnippets['python'], original.codeSnippets['python']);
      expect(restored.codeSnippets['cpp'], original.codeSnippets['cpp']);
    });

    test('fromMap strips legacy Dart snippets and restores Python/C++', () {
      final legacyMap = <String, dynamic>{
        'id': 'arrays',
        'order': 1,
        'title': 'Arrays',
        'category': 'Data Structures',
        'codeSnippets': {'dart': 'void main() {}'},
      };

      final restored = TopicLesson.fromMap('arrays', legacyMap);

      expect(restored.codeSnippets.containsKey('dart'), isFalse);
      expect(restored.codeSnippets.containsKey('python'), isTrue);
      expect(restored.codeSnippets.containsKey('cpp'), isTrue);
    });
  });

  group('QuizQuestion & DefaultQuizzesRepository', () {
    test('contains 16 valid questions with unique IDs and valid answers', () {
      const questions = DefaultQuizzesRepository.defaultQuestions;
      expect(questions.length, 16);

      final ids = questions.map((q) => q.id).toSet();
      expect(ids.length, questions.length);

      for (final q in questions) {
        expect(q.options.length, greaterThanOrEqualTo(2));
        expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation.trim(), isNotEmpty);
      }
    });

    test('toMap and fromMap preserve difficulty, type, and code snippet', () {
      final codeTrace = DefaultQuizzesRepository.defaultQuestions
          .firstWhere((q) => q.codeSnippet != null);
      final restored = QuizQuestion.fromMap(codeTrace.id, codeTrace.toMap());

      expect(restored.id, codeTrace.id);
      expect(restored.topicId, codeTrace.topicId);
      expect(restored.difficulty, codeTrace.difficulty);
      expect(restored.questionType, codeTrace.questionType);
      expect(restored.codeSnippet, codeTrace.codeSnippet);
      expect(restored.correctIndex, codeTrace.correctIndex);
    });
  });

  group('CodingProblem & ProblemSubmission', () {
    test('contains 8 problems with Python/C++ starter and editorial code', () {
      const problems = DefaultProblemsRepository.defaultProblems;
      expect(problems.length, 8);

      final ids = problems.map((p) => p.id).toSet();
      expect(ids.length, problems.length);

      for (final p in problems) {
        expect(p.starterCode.containsKey('python'), isTrue);
        expect(p.starterCode.containsKey('cpp'), isTrue);
        expect(p.starterCode.containsKey('dart'), isFalse);
        expect(p.editorial.solutionCodes.containsKey('python'), isTrue);
        expect(p.editorial.solutionCodes.containsKey('cpp'), isTrue);
        expect(p.editorial.solutionCodes.containsKey('dart'), isFalse);
        expect(p.visibleTestCases, isNotEmpty);
      }
    });

    test('CodingProblem and ProblemSubmission normalize legacy Dart records', () {
      final original = DefaultProblemsRepository.defaultProblems.first;
      final restored = CodingProblem.fromMap(original.id, original.toMap());

      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.difficulty, original.difficulty);
      expect(restored.testCases.length, original.testCases.length);
      expect(restored.editorial.solutionFor('cpp'), isNotEmpty);

      final legacySubmission = ProblemSubmission.fromMap('two_sum', {
        'problemId': 'two_sum',
        'status': 'solved',
        'language': 'dart',
        'lastCode': 'List<int> twoSum(...) {}',
        'runtimeMs': 42,
        'attemptsCount': 2,
      });

      expect(legacySubmission.status, SubmissionStatus.solved);
      expect(legacySubmission.language, 'python');
      expect(legacySubmission.runtimeMs, 42);
      expect(legacySubmission.attemptsCount, 2);
    });
  });
}