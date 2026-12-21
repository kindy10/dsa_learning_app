import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/roadmap_progress.dart';
import '../models/topic_lesson.dart';
import '../providers/curriculum_provider.dart';
import '../providers/progress_provider.dart';
import '../widgets/offline_banner.dart';
import 'algo_visualizer_screen.dart';
import 'arrays_visualizer_screen.dart';
import 'cheat_sheet_screen.dart';
import 'dp_visualizer_screen.dart';
import 'ds_visualizer_screen.dart';
import 'graph_visualizer_screen.dart';
import 'searching_visualizer_screen.dart';
import 'stacks_visualizer_screen.dart';
import 'topic_hub_screen.dart';
import 'trees_visualizer_screen.dart';

/// ModulesScreen presents the DSA Skill Roadmap grouped into dependency tiers
/// with search, topic bookmarks, Cheat Sheet shortcut, adaptive Dark Mode
/// styling, live 4-step mastery pills, and prerequisite unlock controls.
class ModulesScreen extends StatefulWidget {
  final ProgressProvider progressProvider;
  final CurriculumProvider curriculumProvider;

  const ModulesScreen({
    super.key,
    required this.progressProvider,
    required this.curriculumProvider,
  });

  @override
  State<ModulesScreen> createState() => _ModulesScreenState();
}

class _ModulesScreenState extends State<ModulesScreen> {
  static const List<String> _tierTitles = [
    'Tier 1 • Core Foundation',
    'Tier 2 • Linear Structures & Sorting',
    'Tier 3 • Trees & Binary Search',
    'Tier 4 • Graph Traversals',
    'Tier 5 • Dynamic Programming',
  ];

  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  bool _bookmarkedOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matchesTopic(TopicLesson lesson) {
    if (_bookmarkedOnly &&
        !widget.progressProvider.isTopicBookmarked(lesson.id)) {
      return false;
    }
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return lesson.title.toLowerCase().contains(q) ||
        lesson.subtitle.toLowerCase().contains(q) ||
        lesson.category.toLowerCase().contains(q) ||
        lesson.keyConcepts.any((c) => c.toLowerCase().contains(q));
  }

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
                onPressed: () =>
                    widget.progressProvider.toggleFreeExploreMode(true),
              ),
            ),
          );
      } else {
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
                  widget.progressProvider.toggleFreeExploreMode(true);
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
          progressProvider: widget.progressProvider,
          curriculumProvider: widget.curriculumProvider,
          visualizerBuilder: visualizerBuilder,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppTheme.accent(context);
    final softAccent = AppTheme.softAccent(context);
    final textPrimary = AppTheme.textPrimary(context);
    final textSecondary = AppTheme.textSecondary(context);

    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.progressProvider,
        widget.curriculumProvider,
      ]),
      builder: (context, _) {
        if (widget.curriculumProvider.isLoading) {
          return Center(
            child: CircularProgressIndicator(color: accent),
          );
        }

        final topics = widget.curriculumProvider.topics;
        final roadmap = widget.progressProvider.evaluateRoadmap(
          topics: topics,
          problems: widget.curriculumProvider.problems,
        );
        final tiers = RoadmapEvaluator.groupIntoTiers(topics);

        final int masteredCount =
            roadmap.values.where((s) => s.isMastered).length;
        final int totalStepsDone =
            roadmap.values.fold(0, (sum, s) => sum + s.completedSteps);
        final int totalStepsPossible = topics.length * 4;
        final double roadmapRatio =
            totalStepsPossible == 0 ? 0 : totalStepsDone / totalStepsPossible;

        final filteredTierPairs = <({int index, List<TopicLesson> items})>[];
        for (int i = 0; i < tiers.length; i++) {
          final visible = tiers[i].where(_matchesTopic).toList();
          if (visible.isNotEmpty) {
            filteredTierPairs.add((index: i, items: visible));
          }
        }

        final savedCount = widget.progressProvider.bookmarkedTopicIds.length;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header + Cheat Sheet Shortcut
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DSA Skill Roadmap',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Learn → Visualize → Quiz → Code.',
                          style: TextStyle(fontSize: 14, color: textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Big-O & Pattern Cheat Sheet',
                    style: IconButton.styleFrom(
                      backgroundColor: softAccent,
                      foregroundColor: accent,
                    ),
                    icon: const Icon(Icons.table_chart_outlined),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CheatSheetScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),

              if (widget.curriculumProvider.isOfflineFallback) ...[
                const SizedBox(height: 12),
                const OfflineBanner(),
              ],

              const SizedBox(height: 16),

              // 2. Search Bar + Saved Filter Chip
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (val) => setState(() => _query = val.trim()),
                      decoration: InputDecoration(
                        hintText: 'Search topics (LIFO, BST, BFS...)',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                              ),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    selected: _bookmarkedOnly,
                    showCheckmark: false,
                    avatar: Icon(
                      _bookmarkedOnly
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      size: 16,
                      color: _bookmarkedOnly ? Colors.white : accent,
                    ),
                    label: Text(savedCount > 0 ? '$savedCount' : 'Saved'),
                    selectedColor: AppTheme.primaryPurple,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _bookmarkedOnly ? Colors.white : textPrimary,
                    ),
                    onSelected: (selected) =>
                        setState(() => _bookmarkedOnly = selected),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 3. Roadmap Summary & Free Explore Switch
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: softAccent.withValues(
                    alpha: AppTheme.isDark(context) ? 0.85 : 0.55,
                  ),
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
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.bold,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '$totalStepsDone / $totalStepsPossible mastery steps completed',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: textSecondary,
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
                            color: AppTheme.cardColor(context),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${(roadmapRatio * 100).round()}%',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: accent,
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
                        backgroundColor: AppTheme.cardColor(context),
                        valueColor: AlwaysStoppedAnimation<Color>(accent),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Free Explore (unlock all nodes)',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: textPrimary,
                          ),
                        ),
                        Switch.adaptive(
                          value: widget.progressProvider.freeExploreMode,
                          activeTrackColor: AppTheme.primaryPurple,
                          onChanged:
                              widget.progressProvider.toggleFreeExploreMode,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // 4. Filtered Empty State or Dependency Tiers
              if (filteredTierPairs.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 36),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          _bookmarkedOnly
                              ? Icons.bookmark_border_rounded
                              : Icons.search_off_rounded,
                          size: 40,
                          color: textSecondary,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _bookmarkedOnly && _query.isEmpty
                              ? 'No bookmarked topics yet.'
                              : 'No topics match your current filter.',
                          style: TextStyle(color: textSecondary),
                        ),
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _query = '';
                              _bookmarkedOnly = false;
                            });
                          },
                          child: const Text('Reset Filters'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...List.generate(filteredTierPairs.length, (listPos) {
                  final pair = filteredTierPairs[listPos];
                  final tierLabel = pair.index < _tierTitles.length
                      ? _tierTitles[pair.index]
                      : 'Tier ${pair.index + 1}';

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tierLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: accent,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...pair.items.map((lesson) {
                        final snapshot = roadmap[lesson.id]!;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _buildRoadmapNodeCard(context, snapshot),
                        );
                      }),
                      if (listPos < filteredTierPairs.length - 1)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                              children: [
                                Container(
                                  width: 2,
                                  height: 14,
                                  color: accent.withValues(alpha: 0.35),
                                ),
                                Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 20,
                                  color: accent.withValues(alpha: 0.65),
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
    final isDark = AppTheme.isDark(context);
    final accent = AppTheme.accent(context);
    final textPrimary = AppTheme.textPrimary(context);
    final textSecondary = AppTheme.textSecondary(context);

    final lesson = snapshot.lesson;
    final bool locked = snapshot.isLocked;
    final bool mastered = snapshot.isMastered;
    final bool bookmarked =
        widget.progressProvider.isTopicBookmarked(lesson.id);

    final Color cardBg = locked
        ? (isDark ? const Color(0xFF181624) : Colors.grey.shade50)
        : AppTheme.cardColor(context);

    final Color borderColor = mastered
        ? (isDark ? Colors.green.shade500 : Colors.green.shade400)
        : (locked
            ? AppTheme.borderColor(context)
            : accent.withValues(alpha: 0.35));

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: cardBg,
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
                          ? (isDark
                              ? const Color(0xFF262336)
                              : Colors.grey.shade200)
                          : (mastered
                              ? (isDark
                                  ? Colors.green.shade900
                                      .withValues(alpha: 0.35)
                                  : Colors.green.shade50)
                              : AppTheme.softAccent(context)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      locked
                          ? Icons.lock_outline_rounded
                          : _iconForKey(lesson.visualizerKey),
                      color: locked
                          ? textSecondary
                          : (mastered
                              ? (isDark
                                  ? Colors.green.shade300
                                  : Colors.green.shade700)
                              : accent),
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
                                  color: locked ? textSecondary : textPrimary,
                                ),
                              ),
                            ),
                            _buildStatusBadge(context, snapshot),
                            IconButton(
                              tooltip: bookmarked
                                  ? 'Remove bookmark'
                                  : 'Bookmark topic',
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.only(left: 4),
                              constraints: const BoxConstraints(),
                              icon: Icon(
                                bookmarked
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_border_rounded,
                                size: 20,
                                color: bookmarked ? accent : textSecondary,
                              ),
                              onPressed: () => widget.progressProvider
                                  .toggleTopicBookmark(lesson.id),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          lesson.subtitle,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: textSecondary,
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
                      color: textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Requires: ${snapshot.missingPrerequisiteTitles.join(', ')}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: textSecondary,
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
                    _buildMiniStepPill(context, 'Learn', snapshot.learnDone),
                    _buildMiniStepPill(
                      context,
                      'Visualize',
                      snapshot.visualizeDone,
                    ),
                    _buildMiniStepPill(context, 'Quiz', snapshot.quizDone),
                    _buildMiniStepPill(context, 'Code', snapshot.codeDone),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(
    BuildContext context,
    TopicMasterySnapshot snapshot,
  ) {
    final isDark = AppTheme.isDark(context);

    final (String label, Color bg, Color fg) = switch (snapshot.status) {
      TopicRoadmapStatus.mastered => (
          'MASTERED',
          isDark
              ? Colors.green.shade900.withValues(alpha: 0.45)
              : Colors.green.shade100,
          isDark ? Colors.green.shade200 : Colors.green.shade800,
        ),
      TopicRoadmapStatus.inProgress => (
          '${snapshot.completedSteps}/4 STEPS',
          AppTheme.softAccent(context),
          AppTheme.accent(context),
        ),
      TopicRoadmapStatus.unlocked => (
          'READY',
          isDark
              ? Colors.blue.shade900.withValues(alpha: 0.45)
              : Colors.blue.shade50,
          isDark ? Colors.blue.shade200 : Colors.blue.shade800,
        ),
      TopicRoadmapStatus.locked => (
          'LOCKED',
          isDark ? const Color(0xFF2B2740) : Colors.grey.shade200,
          AppTheme.textSecondary(context),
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

  Widget _buildMiniStepPill(BuildContext context, String label, bool done) {
    final isDark = AppTheme.isDark(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: done
            ? (isDark
                ? Colors.green.shade900.withValues(alpha: 0.3)
                : Colors.green.shade50)
            : AppTheme.bgColor(context),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: done
              ? (isDark ? Colors.green.shade600 : Colors.green.shade300)
              : AppTheme.borderColor(context),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            done ? Icons.check_rounded : Icons.circle_outlined,
            size: 12,
            color: done
                ? (isDark ? Colors.green.shade300 : Colors.green.shade700)
                : AppTheme.textSecondary(context),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: done
                  ? (isDark ? Colors.green.shade200 : Colors.green.shade800)
                  : AppTheme.textSecondary(context),
            ),
          ),
        ],
      ),
    );
  }
}