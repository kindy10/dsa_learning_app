import 'coding_problem.dart';
import 'topic_lesson.dart';

/// Unlock and mastery status for a node on the DSA Skill Roadmap.
enum TopicRoadmapStatus {
  locked,
  unlocked,
  inProgress,
  mastered,
}

/// Captures the 4-step mastery loop state for a single DSA topic:
/// 1. Learn (read overview & Big-O rules)
/// 2. Visualize (launched interactive visualizer)
/// 3. Quiz (passed topic assessment)
/// 4. Code (solved a coding challenge for this topic)
class TopicMasterySnapshot {
  final TopicLesson lesson;
  final bool learnDone;
  final bool visualizeDone;
  final bool quizDone;
  final bool codeDone;
  final TopicRoadmapStatus status;
  final List<String> missingPrerequisiteTitles;

  const TopicMasterySnapshot({
    required this.lesson,
    required this.learnDone,
    required this.visualizeDone,
    required this.quizDone,
    required this.codeDone,
    required this.status,
    this.missingPrerequisiteTitles = const [],
  });

  int get completedSteps =>
      (learnDone ? 1 : 0) +
      (visualizeDone ? 1 : 0) +
      (quizDone ? 1 : 0) +
      (codeDone ? 1 : 0);

  double get masteryPercent => completedSteps / 4.0;

  bool get isLocked => status == TopicRoadmapStatus.locked;
  bool get isMastered => status == TopicRoadmapStatus.mastered;
}

/// Pure domain evaluator that computes roadmap status, unlock rules, and
/// dependency tiers directly from `TopicLesson.prerequisites`.
class RoadmapEvaluator {
  /// Evaluates mastery and unlock state for every topic in the curriculum.
  /// A prerequisite is satisfied once the student completes at least 2 of 4
  /// steps (e.g., Learn + Visualize) OR passes the topic's Quiz / Coding challenge.
  static Map<String, TopicMasterySnapshot> evaluateAll({
    required List<TopicLesson> topics,
    required List<CodingProblem> problems,
    required Set<String> readTopicIds,
    required Set<String> visualizedTopicIds,
    required Set<String> passedQuizTopicIds,
    required Map<String, ProblemSubmission> submissions,
    required Map<String, double> dsProgress,
    required Map<String, double> algoProgress,
    bool freeExploreMode = false,
  }) {
    final Map<String, TopicLesson> byId = {for (final t in topics) t.id: t};

    final Map<String, ({bool learn, bool vis, bool quiz, bool code})> raw = {};
    for (final topic in topics) {
      final legacyProgress =
          dsProgress[topic.title] ?? algoProgress[topic.title] ?? 0.0;

      final learnDone = readTopicIds.contains(topic.id) || legacyProgress > 0;
      final visualizeDone =
          visualizedTopicIds.contains(topic.id) || legacyProgress > 0;
      final quizDone = passedQuizTopicIds.contains(topic.id);
      final codeDone = problems
          .where((p) => p.topicId == topic.id)
          .any((p) => submissions[p.id]?.status == SubmissionStatus.solved);

      raw[topic.id] = (
        learn: learnDone,
        vis: visualizeDone,
        quiz: quizDone,
        code: codeDone,
      );
    }

    bool prereqSatisfied(String prereqId) {
      final r = raw[prereqId];
      if (r == null) return true;
      final count = (r.learn ? 1 : 0) +
          (r.vis ? 1 : 0) +
          (r.quiz ? 1 : 0) +
          (r.code ? 1 : 0);
      return count >= 2 || r.quiz || r.code;
    }

    final Map<String, TopicMasterySnapshot> snapshots = {};
    for (final topic in topics) {
      final r = raw[topic.id]!;
      final completedCount = (r.learn ? 1 : 0) +
          (r.vis ? 1 : 0) +
          (r.quiz ? 1 : 0) +
          (r.code ? 1 : 0);

      final missing = <String>[];
      if (!freeExploreMode) {
        for (final prereqId in topic.prerequisites) {
          if (!prereqSatisfied(prereqId)) {
            missing.add(byId[prereqId]?.title ?? prereqId);
          }
        }
      }

      final TopicRoadmapStatus status;
      if (missing.isNotEmpty) {
        status = TopicRoadmapStatus.locked;
      } else if (completedCount == 4) {
        status = TopicRoadmapStatus.mastered;
      } else if (completedCount > 0) {
        status = TopicRoadmapStatus.inProgress;
      } else {
        status = TopicRoadmapStatus.unlocked;
      }

      snapshots[topic.id] = TopicMasterySnapshot(
        lesson: topic,
        learnDone: r.learn,
        visualizeDone: r.vis,
        quizDone: r.quiz,
        codeDone: r.code,
        status: status,
        missingPrerequisiteTitles: missing,
      );
    }

    return snapshots;
  }

  /// Groups topics into ordered dependency tiers (Tier 0 = no prerequisites,
  /// Tier 1 = depends on Tier 0, etc.) so new Firestore topics place themselves
  /// automatically in the roadmap.
  static List<List<TopicLesson>> groupIntoTiers(List<TopicLesson> topics) {
    final Map<String, TopicLesson> byId = {for (final t in topics) t.id: t};
    final Map<String, int> depthMemo = {};

    int computeDepth(String id, Set<String> visiting) {
      if (depthMemo.containsKey(id)) return depthMemo[id]!;
      if (visiting.contains(id)) return 0; // Guard against cyclic metadata

      final topic = byId[id];
      if (topic == null || topic.prerequisites.isEmpty) {
        depthMemo[id] = 0;
        return 0;
      }

      visiting.add(id);
      int maxPrereqDepth = 0;
      for (final prereq in topic.prerequisites) {
        final d = computeDepth(prereq, visiting);
        if (d + 1 > maxPrereqDepth) maxPrereqDepth = d + 1;
      }
      visiting.remove(id);

      depthMemo[id] = maxPrereqDepth;
      return maxPrereqDepth;
    }

    final Map<int, List<TopicLesson>> tierMap = {};
    for (final topic in topics) {
      final depth = computeDepth(topic.id, <String>{});
      tierMap.putIfAbsent(depth, () => []).add(topic);
    }

    final sortedKeys = tierMap.keys.toList()..sort();
    return sortedKeys.map((k) => tierMap[k]!).toList();
  }
}