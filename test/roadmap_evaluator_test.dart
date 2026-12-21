import 'package:dsa_learning_app/models/coding_problem.dart';
import 'package:dsa_learning_app/models/roadmap_progress.dart';
import 'package:dsa_learning_app/models/topic_lesson.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const topics = TopicLessonsRepository.defaultLessons;
  const problems = DefaultProblemsRepository.defaultProblems;

  group('RoadmapEvaluator.groupIntoTiers', () {
    test('groups the 8 default lessons into 5 progressive dependency tiers', () {
      final tiers = RoadmapEvaluator.groupIntoTiers(topics);

      expect(tiers.length, 5);
      expect(tiers[0].map((t) => t.id), ['arrays']);
      expect(
        tiers[1].map((t) => t.id).toSet(),
        {'linked_list', 'stacks', 'sorting'},
      );
      expect(tiers[2].map((t) => t.id).toSet(), {'trees', 'searching'});
      expect(tiers[3].map((t) => t.id), ['graphs']);
      expect(tiers[4].map((t) => t.id), ['dp']);
    });

    test('handles cyclic prerequisites without infinite recursion', () {
      const a = TopicLesson(
        id: 'a',
        order: 1,
        title: 'A',
        subtitle: '',
        category: 'Algorithms',
        visualizerKey: 'a',
        prerequisites: ['b'],
        summary: '',
        keyConcepts: [],
        complexities: [],
        spaceComplexity: '',
        pros: [],
        cons: [],
        realWorldUses: [],
        codeTitle: '',
        codeSnippets: {'python': ''},
      );
      const b = TopicLesson(
        id: 'b',
        order: 2,
        title: 'B',
        subtitle: '',
        category: 'Algorithms',
        visualizerKey: 'b',
        prerequisites: ['a'],
        summary: '',
        keyConcepts: [],
        complexities: [],
        spaceComplexity: '',
        pros: [],
        cons: [],
        realWorldUses: [],
        codeTitle: '',
        codeSnippets: {'python': ''},
      );

      final tiers = RoadmapEvaluator.groupIntoTiers([a, b]);
      expect(tiers, isNotEmpty);
    });
  });

  group('RoadmapEvaluator.evaluateAll', () {
    test('only Arrays is unlocked initially; dependent topics are locked', () {
      final roadmap = RoadmapEvaluator.evaluateAll(
        topics: topics,
        problems: problems,
        readTopicIds: {},
        visualizedTopicIds: {},
        passedQuizTopicIds: {},
        submissions: {},
        dsProgress: {},
        algoProgress: {},
      );

      expect(roadmap['arrays']!.status, TopicRoadmapStatus.unlocked);
      expect(roadmap['linked_list']!.status, TopicRoadmapStatus.locked);
      expect(
        roadmap['linked_list']!.missingPrerequisiteTitles,
        contains('Arrays'),
      );
      expect(roadmap['dp']!.isLocked, isTrue);
    });

    test('Free Explore mode unlocks every topic regardless of prerequisites', () {
      final roadmap = RoadmapEvaluator.evaluateAll(
        topics: topics,
        problems: problems,
        readTopicIds: {},
        visualizedTopicIds: {},
        passedQuizTopicIds: {},
        submissions: {},
        dsProgress: {},
        algoProgress: {},
        freeExploreMode: true,
      );

      for (final snapshot in roadmap.values) {
        expect(snapshot.isLocked, isFalse);
      }
    });

    test('completing 2 steps in Arrays unlocks Linked List, Stacks, Sorting', () {
      final roadmap = RoadmapEvaluator.evaluateAll(
        topics: topics,
        problems: problems,
        readTopicIds: {'arrays'},
        visualizedTopicIds: {'arrays'},
        passedQuizTopicIds: {},
        submissions: {},
        dsProgress: {},
        algoProgress: {},
      );

      expect(roadmap['arrays']!.status, TopicRoadmapStatus.inProgress);
      expect(roadmap['arrays']!.completedSteps, 2);
      expect(roadmap['linked_list']!.isLocked, isFalse);
      expect(roadmap['stacks']!.isLocked, isFalse);
      expect(roadmap['sorting']!.isLocked, isFalse);
      expect(roadmap['trees']!.isLocked, isTrue);
    });

    test('passing a topic quiz satisfies its prerequisite requirement', () {
      final roadmap = RoadmapEvaluator.evaluateAll(
        topics: topics,
        problems: problems,
        readTopicIds: {},
        visualizedTopicIds: {},
        passedQuizTopicIds: {'arrays'},
        submissions: {},
        dsProgress: {},
        algoProgress: {},
      );

      expect(roadmap['linked_list']!.isLocked, isFalse);
    });

    test('completing all 4 steps marks a topic as mastered', () {
      final roadmap = RoadmapEvaluator.evaluateAll(
        topics: topics,
        problems: problems,
        readTopicIds: {'arrays'},
        visualizedTopicIds: {'arrays'},
        passedQuizTopicIds: {'arrays'},
        submissions: {
          'two_sum': const ProblemSubmission(
            problemId: 'two_sum',
            status: SubmissionStatus.solved,
            language: 'python',
            lastCode: 'def two_sum(nums, target): pass',
          ),
        },
        dsProgress: {},
        algoProgress: {},
      );

      expect(roadmap['arrays']!.status, TopicRoadmapStatus.mastered);
      expect(roadmap['arrays']!.completedSteps, 4);
      expect(roadmap['arrays']!.masteryPercent, 1.0);
    });
  });
}