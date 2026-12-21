import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/coding_problem.dart';
import '../providers/curriculum_provider.dart';
import '../providers/progress_provider.dart';
import '../widgets/offline_banner.dart';
import 'problem_workspace_screen.dart';

/// ProblemListScreen lists curated DSA coding challenges with per-problem
/// Solved/Attempted badges, Difficulty filters, and offline fallback feedback.
class ProblemListScreen extends StatefulWidget {
  final ProgressProvider progressProvider;
  final CurriculumProvider curriculumProvider;
  final String? initialTopicId;
  final bool embedded;

  const ProblemListScreen({
    super.key,
    required this.progressProvider,
    required this.curriculumProvider,
    this.initialTopicId,
    this.embedded = false,
  });

  @override
  State<ProblemListScreen> createState() => _ProblemListScreenState();
}

class _ProblemListScreenState extends State<ProblemListScreen> {
  ProblemDifficulty? _selectedDifficulty;

  Color _difficultyColor(ProblemDifficulty diff) {
    switch (diff) {
      case ProblemDifficulty.easy:
        return Colors.green.shade700;
      case ProblemDifficulty.medium:
        return Colors.orange.shade800;
      case ProblemDifficulty.hard:
        return Colors.red.shade700;
    }
  }

  Widget _buildStatusIcon(SubmissionStatus status) {
    switch (status) {
      case SubmissionStatus.solved:
        return Icon(
          Icons.check_circle_rounded,
          color: Colors.green.shade600,
          size: 24,
        );
      case SubmissionStatus.attempted:
        return Icon(
          Icons.pending_rounded,
          color: Colors.amber.shade700,
          size: 24,
        );
      case SubmissionStatus.unsolved:
        return Icon(
          Icons.radio_button_unchecked_rounded,
          color: Colors.grey.shade400,
          size: 24,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = ListenableBuilder(
      listenable: Listenable.merge([
        widget.curriculumProvider,
        widget.progressProvider,
      ]),
      builder: (context, _) {
        if (widget.curriculumProvider.isLoading) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.primaryPurple),
          );
        }

        final allForScope = widget.initialTopicId == null
            ? widget.curriculumProvider.problems
            : widget.curriculumProvider
                .getProblemsForTopic(widget.initialTopicId!);

        final filtered = allForScope.where((p) {
          return _selectedDifficulty == null ||
              p.difficulty == _selectedDifficulty;
        }).toList();

        final solvedInScope = allForScope
            .where(
              (p) =>
                  widget.progressProvider.statusForProblem(p.id) ==
                  SubmissionStatus.solved,
            )
            .length;

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, widget.embedded ? 8 : 20, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.curriculumProvider.isOfflineFallback) ...[
                const OfflineBanner(),
                const SizedBox(height: 12),
              ],

              // Solved progress summary card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.softPurple.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Coding Challenges',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$solvedInScope of ${allForScope.length} solved',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textGrey,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        allForScope.isEmpty
                            ? '0%'
                            : '${((solvedInScope / allForScope.length) * 100).round()}%',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryPurple,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Difficulty Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildDiffChip(
                      label: 'All',
                      selected: _selectedDifficulty == null,
                      onTap: () => setState(() => _selectedDifficulty = null),
                    ),
                    const SizedBox(width: 8),
                    ...ProblemDifficulty.values.map(
                      (diff) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _buildDiffChip(
                          label: diff.label,
                          selected: _selectedDifficulty == diff,
                          accentColor: _difficultyColor(diff),
                          onTap: () =>
                              setState(() => _selectedDifficulty = diff),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 36),
                  child: Center(
                    child: Text(
                      'No coding problems match this filter.',
                      style: TextStyle(color: AppTheme.textGrey),
                    ),
                  ),
                )
              else
                ...filtered.map((problem) {
                  final status =
                      widget.progressProvider.statusForProblem(problem.id);
                  final diffColor = _difficultyColor(problem.difficulty);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      margin: EdgeInsets.zero,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ProblemWorkspaceScreen(
                                problem: problem,
                                progressProvider: widget.progressProvider,
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              _buildStatusIcon(status),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      problem.title,
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.textDark,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: diffColor
                                                .withValues(alpha: 0.12),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            problem.difficulty.label,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: diffColor,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          problem.topicTitle,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textGrey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppTheme.textGrey,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );

    if (widget.embedded) return content;

    return Scaffold(
      appBar: AppBar(title: const Text('Coding Practice')),
      body: SafeArea(child: content),
    );
  }

  Widget _buildDiffChip({
    required String label,
    required bool selected,
    Color? accentColor,
    required VoidCallback onTap,
  }) {
    final active = accentColor ?? AppTheme.primaryPurple;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? active : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? active : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppTheme.textDark,
          ),
        ),
      ),
    );
  }
}