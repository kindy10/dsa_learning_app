import 'package:dsa_learning_app/models/coding_problem.dart';
import 'package:dsa_learning_app/models/quiz_question.dart';
import 'package:dsa_learning_app/models/topic_lesson.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TopicLesson & TopicLessonsRepository', () {
    test('contains 8 ordered topics with unique IDs and 3 languages each', () {
      const lessons = TopicLessonsRepository.defaultLessons;
      expect(lessons.length, 8);
      expect(lessons.first.id, 'arrays');
      expect(lessons.last.id, 'dp');

      final ids = lessons.map((l) => l.id).toSet();
      expect(ids.length, lessons.length);

      for (final lesson in lessons) {
        expect(lesson.codeSnippets.containsKey('python'), isTrue);
        expect(lesson.codeSnippets.containsKey('dart'), isTrue);
        expect(lesson.codeSnippets.containsKey('cpp'), isTrue);
        expect(lesson.snippetFor('python').trim(), isNotEmpty);
        expect(lesson.snippetFor('dart').trim(), isNotEmpty);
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

    test('fromMap merges Python and C++ defaults for legacy Dart-only docs', () {
      final legacyMap = <String, dynamic>{
        'id': 'arrays',
        'order': 1,
        'title': 'Arrays',
        'category': 'Data Structures',
        'codeSnippet': 'void main() {}',
      };

      final restored = TopicLesson.fromMap('arrays', legacyMap);

      expect(restored.codeSnippets['dart'], 'void main() {}');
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
    test('contains 8 problems with starter templates and visible tests', () {
      const problems = DefaultProblemsRepository.defaultProblems;
      expect(problems.length, 8);

      final ids = problems.map((p) => p.id).toSet();
      expect(ids.length, problems.length);

      for (final p in problems) {
        expect(p.starterCode.containsKey('python'), isTrue);
        expect(p.starterCode.containsKey('dart'), isTrue);
        expect(p.starterCode.containsKey('cpp'), isTrue);
        expect(p.visibleTestCases, isNotEmpty);
        expect(p.editorial.solutionCode.trim(), isNotEmpty);
      }
    });

    test('CodingProblem and ProblemSubmission round-trip cleanly', () {
      final original = DefaultProblemsRepository.defaultProblems.first;
      final restored = CodingProblem.fromMap(original.id, original.toMap());

      expect(restored.id, original.id);
      expect(restored.title, original.title);
      expect(restored.difficulty, original.difficulty);
      expect(restored.testCases.length, original.testCases.length);
      expect(restored.editorial.timeComplexity, original.editorial.timeComplexity);

      const submission = ProblemSubmission(
        problemId: 'two_sum',
        status: SubmissionStatus.solved,
        language: 'python',
        lastCode: 'def two_sum(nums, target): return [0, 1]',
        runtimeMs: 42,
        attemptsCount: 2,
      );
      final restoredSub =
          ProblemSubmission.fromMap('two_sum', submission.toMap());

      expect(restoredSub.status, SubmissionStatus.solved);
      expect(restoredSub.language, 'python');
      expect(restoredSub.runtimeMs, 42);
      expect(restoredSub.attemptsCount, 2);
    });
  });
}