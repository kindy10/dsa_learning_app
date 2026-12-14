import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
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

/// ModulesScreen displays Data Structures and Algorithms loaded from
/// Cloud Firestore (via CurriculumProvider) with live progress indicators.
class ModulesScreen extends StatelessWidget {
  final ProgressProvider progressProvider;
  final CurriculumProvider curriculumProvider;

  const ModulesScreen({
    super.key,
    required this.progressProvider,
    required this.curriculumProvider,
  });

  /// Maps a Firestore `visualizerKey` to its interactive Flutter screen.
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

  /// Maps a `visualizerKey` to a clean Material icon.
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

        final dsTopics = curriculumProvider.dataStructures;
        final algoTopics = curriculumProvider.algorithms;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Page Header
              const Text(
                'Learning Modules',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Choose what you want to learn.',
                style: TextStyle(
                  fontSize: 15,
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

              const SizedBox(height: 24),

              // 2. Data Structures Section
              const Text(
                'Data Structures',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 12),
              ...dsTopics.map(
                (lesson) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildLessonCard(
                    context: context,
                    lesson: lesson,
                    progress:
                        progressProvider.dataStructuresProgress[lesson.title] ??
                            0.0,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // 3. Algorithms Section
              const Text(
                'Algorithms',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 12),
              ...algoTopics.map(
                (lesson) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildLessonCard(
                    context: context,
                    lesson: lesson,
                    progress:
                        progressProvider.algorithmsProgress[lesson.title] ??
                            0.0,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLessonCard({
    required BuildContext context,
    required TopicLesson lesson,
    required double progress,
  }) {
    final int percent = (progress * 100).round();

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          final visualizerBuilder = _visualizerForKey(lesson.visualizerKey);
          if (visualizerBuilder != null) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TopicHubScreen( curriculumProvider:curriculumProvider ,
                  lesson: lesson,
                  progressProvider: progressProvider,
                  visualizerBuilder: visualizerBuilder,
                ),
              ),
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.softPurple,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _iconForKey(lesson.visualizerKey),
                  color: AppTheme.primaryPurple,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lesson.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lesson.subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textGrey,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: AppTheme.softPurple,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppTheme.primaryPurple,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$percent%',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryPurple,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}