import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/roadmap_progress.dart';
import '../models/topic_lesson.dart';
import '../providers/curriculum_provider.dart';
import '../providers/progress_provider.dart';
import 'algo_visualizer_screen.dart';
import 'arrays_visualizer_screen.dart';
import 'dp_visualizer_screen.dart';
import 'ds_visualizer_screen.dart';
import 'graph_visualizer_screen.dart';
import 'searching_visualizer_screen.dart';
import 'stacks_visualizer_screen.dart';
import 'topic_hub_screen.dart';
import 'trees_visualizer_screen.dart';

/// ModulesScreen presents the NeetCode-style DSA Skill Roadmap grouped into
/// dependency tiers with live 4-step mastery indicators (Learn, Visualize,
/// Quiz, Code) and prerequisite unlock controls.
class ModulesScreen extends StatelessWidget {
  final ProgressProvider progressProvider;
  final CurriculumProvider curriculumProvider;

  const ModulesScreen({
    super.key,
    required this.progressProvider,
    required this.curriculumProvider,
  });

  static const List<String> _tierTitles = [
    'Tier 1 • Core Foundation',
    'Tier 2 • Linear Structures & Sorting',
    'Tier 3 • Trees & Binary Search',
    'Tier 4 • Graph Traversals',
    'Tier 5 • Dynamic Programming',
  ];

  WidgetBuilder? _visualizerForKey(String key) {
    switch (key) {
      case 'arrays':
        return (_) => const ArraysVisualizerScreen();
      case 'linked_list':
        return (_) => const DsVisualizerScreen();
      case 'stacks':
        return (_) => const StacksVisualizerScreen();
      case 'trees':
        return (_) => const TreesVisualizerScreen();
      case 'sorting':
        return (_) => const AlgoVisualizerScreen();
      case 'searching':
        return (_) => const SearchingVisualizerScreen();
      case 'graphs':
        return (_) => const GraphVisualizerScreen();
      case 'dp':
        return (_) => const DpVisualizerScreen();
      default:
        return null;
    }
  }

  IconData _iconForKey(String key) {
    switch (key) {
      case 'arrays':
        return Icons.view_column_rounded;
      case 'linked_list':
        return Icons.link_rounded;
      case 'stacks':
        return Icons.layers_rounded;
      case 'trees':
        return Icons.account_tree_rounded;
      case 'sorting':
        return Icons.bar_chart_rounded;
      case 'searching':
        return Icons.search_rounded;
      case 'graphs':
        return Icons.hub_rounded;
      case 'dp':
        return Icons.grid_on_rounded;
      default:
        return Icons.code_rounded;
    }
  }

  void _openTopic(BuildContext context, TopicMasterySnapshot snapshot) {
    if (snapshot.isLocked) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      final missingText = snapshot.missingPrerequisiteTitles.isEmpty
          ? 'the prerequisite topic'
          : snapshot.missingPrerequisiteTitles.join(' & ');

      if (messenger != null) {
        messenger
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: const Color(0xFF1E1B2E),
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              duration: const Duration(seconds: 4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              content: Text(
                'Complete 2+ steps in $missingText to unlock ${snapshot.lesson.title}.',
                style: const TextStyle(color: Colors.white),
              ),
              action: SnackBarAction(
                label: 'Free Explore',
                textColor: const Color(0xFFD8B4FE),
                onPressed: () => progressProvider.toggleFreeExploreMode(true),
              ),
            ),
          );
      } else {
        // Fallback dialog if no ScaffoldMessenger is found in the tree
        showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('${snapshot.lesson.title} is Locked'),
            content: Text(
              'Complete 2+ steps in $missingText to unlock this topic, or turn on Free Explore.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
              ElevatedButton(
                onPressed: () {
                  progressProvider.toggleFreeExploreMode(true);
                  Navigator.pop(ctx);
                },
                child: const Text('Enable Free Explore'),
              ),
            ],
          ),
        );
      }
      return;
    }

    final visualizerBuilder = _visualizerForKey(snapshot.lesson.visualizerKey);
    if (visualizerBuilder == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TopicHubScreen(
          lesson: snapshot.lesson,
          progressProvider: progressProvider,
          curriculumProvider: curriculumProvider,
          visualizerBuilder: visualizerBuilder,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([progressProvider, curriculumProvider]),
      builder: (context, _) {
        if (curriculumProvider.isLoading) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.primaryPurple),
          );
        }

        final topics = curriculumProvider.topics;
        final roadmap = progressProvider.evaluateRoadmap(
          topics: topics,
          problems: curriculumProvider.problems,
        );
        final tiers = RoadmapEvaluator.groupIntoTiers(topics);

        final int masteredCount =
            roadmap.values.where((s) => s.isMastered).length;
        final int totalStepsDone =
            roadmap.values.fold(0, (sum, s) => sum + s.completedSteps);
        final int totalStepsPossible = topics.length * 4;
        final double roadmapRatio = totalStepsPossible == 0
            ? 0
            : totalStepsDone / totalStepsPossible;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header
              const Text(
                'DSA Skill Roadmap',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Master each pattern: Learn → Visualize → Quiz → Code.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.textGrey,
                ),
              ),

              if (curriculumProvider.isOfflineFallback) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.cloud_off_rounded,
                        size: 16,
                        color: Colors.amber.shade900,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Offline mode: showing bundled curriculum.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.amber.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 18),

              // 2. Roadmap Summary & Free Explore Switch
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.softPurple.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$masteredCount of ${topics.length} Topics Mastered',
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textDark,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '$totalStepsDone / $totalStepsPossible mastery steps completed',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textGrey,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${(roadmapRatio * 100).round()}%',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryPurple,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: roadmapRatio,
                        minHeight: 7,
                        backgroundColor: Colors.white,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppTheme.primaryPurple,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Free Explore (unlock all nodes)',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textDark,
                          ),
                        ),
                        Switch.adaptive(
                          value: progressProvider.freeExploreMode,
                          activeTrackColor: AppTheme.primaryPurple,
                          onChanged: progressProvider.toggleFreeExploreMode,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // 3. Dependency Tiers with Vertical Flow Connectors
              ...List.generate(tiers.length, (tierIndex) {
                final tierTopics = tiers[tierIndex];
                final tierLabel = tierIndex < _tierTitles.length
                    ? _tierTitles[tierIndex]
                    : 'Tier ${tierIndex + 1}';

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryPurple.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            tierLabel,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryPurple,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...tierTopics.map((lesson) {
                      final snapshot = roadmap[lesson.id]!;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _buildRoadmapNodeCard(context, snapshot),
                      );
                    }),
                    if (tierIndex < tiers.length - 1)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            children: [
                              Container(
                                width: 2,
                                height: 14,
                                color: AppTheme.primaryPurple
                                    .withValues(alpha: 0.35),
                              ),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 20,
                                color: AppTheme.primaryPurple
                                    .withValues(alpha: 0.65),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRoadmapNodeCard(
    BuildContext context,
    TopicMasterySnapshot snapshot,
  ) {
    final lesson = snapshot.lesson;
    final bool locked = snapshot.isLocked;
    final bool mastered = snapshot.isMastered;

    final Color borderColor = mastered
        ? Colors.green.shade400
        : (locked
            ? Colors.grey.shade200
            : AppTheme.primaryPurple.withValues(alpha: 0.35));

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: locked ? Colors.grey.shade50 : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor, width: mastered ? 1.6 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openTopic(context, snapshot),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: locked
                          ? Colors.grey.shade200
                          : (mastered
                              ? Colors.green.shade50
                              : AppTheme.softPurple),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      locked
                          ? Icons.lock_outline_rounded
                          : _iconForKey(lesson.visualizerKey),
                      color: locked
                          ? Colors.grey.shade500
                          : (mastered
                              ? Colors.green.shade700
                              : AppTheme.primaryPurple),
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                lesson.title,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: locked
                                      ? AppTheme.textGrey
                                      : AppTheme.textDark,
                                ),
                              ),
                            ),
                            _buildStatusBadge(snapshot),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          lesson.subtitle,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.textGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (locked)
                Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 14,
                      color: Colors.grey.shade600,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Requires: ${snapshot.missingPrerequisiteTitles.join(', ')}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                  ],
                )
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _buildMiniStepPill('Learn', snapshot.learnDone),
                    _buildMiniStepPill('Visualize', snapshot.visualizeDone),
                    _buildMiniStepPill('Quiz', snapshot.quizDone),
                    _buildMiniStepPill('Code', snapshot.codeDone),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(TopicMasterySnapshot snapshot) {
    final (String label, Color bg, Color fg) = switch (snapshot.status) {
      TopicRoadmapStatus.mastered => (
          'MASTERED',
          Colors.green.shade100,
          Colors.green.shade800,
        ),
      TopicRoadmapStatus.inProgress => (
          '${snapshot.completedSteps}/4 STEPS',
          AppTheme.softPurple,
          AppTheme.primaryPurple,
        ),
      TopicRoadmapStatus.unlocked => (
          'READY',
          Colors.blue.shade50,
          Colors.blue.shade800,
        ),
      TopicRoadmapStatus.locked => (
          'LOCKED',
          Colors.grey.shade200,
          Colors.grey.shade600,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.bold,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildMiniStepPill(String label, bool done) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: done ? Colors.green.shade50 : AppTheme.backgroundLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: done ? Colors.green.shade300 : Colors.grey.shade200,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            done ? Icons.check_rounded : Icons.circle_outlined,
            size: 12,
            color: done ? Colors.green.shade700 : AppTheme.textGrey,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: done ? Colors.green.shade800 : AppTheme.textGrey,
            ),
          ),
        ],
      ),
    );
  }
}