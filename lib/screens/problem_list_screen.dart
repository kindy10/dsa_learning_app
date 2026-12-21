import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/coding_problem.dart';
import '../providers/curriculum_provider.dart';
import '../providers/progress_provider.dart';
import '../widgets/offline_banner.dart';
import 'problem_workspace_screen.dart';

/// ProblemListScreen lists curated DSA coding challenges with search,
/// revision bookmarks, Solved/Attempted badges, Difficulty filters,
/// adaptive Dark Mode styling, and offline fallback feedback.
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
  final TextEditingController _searchController = TextEditingController();
  ProblemDifficulty? _selectedDifficulty;
  bool _bookmarkedOnly = false;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Color _difficultyColor(ProblemDifficulty diff, bool isDark) {
    switch (diff) {
      case ProblemDifficulty.easy:
        return isDark ? Colors.green.shade300 : Colors.green.shade700;
      case ProblemDifficulty.medium:
        return isDark ? Colors.orange.shade300 : Colors.orange.shade800;
      case ProblemDifficulty.hard:
        return isDark ? Colors.red.shade300 : Colors.red.shade700;
    }
  }

  Widget _buildStatusIcon(SubmissionStatus status, bool isDark) {
    switch (status) {
      case SubmissionStatus.solved:
        return Icon(
          Icons.check_circle_rounded,
          color: isDark ? Colors.green.shade300 : Colors.green.shade600,
          size: 24,
        );
      case SubmissionStatus.attempted:
        return Icon(
          Icons.pending_rounded,
          color: isDark ? Colors.amber.shade300 : Colors.amber.shade700,
          size: 24,
        );
      case SubmissionStatus.unsolved:
        return Icon(
          Icons.radio_button_unchecked_rounded,
          color: isDark ? Colors.grey.shade600 : Colors.grey.shade400,
          size: 24,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final accent = AppTheme.accent(context);
    final softAccent = AppTheme.softAccent(context);
    final textPrimary = AppTheme.textPrimary(context);
    final textSecondary = AppTheme.textSecondary(context);

    final content = ListenableBuilder(
      listenable: Listenable.merge([
        widget.curriculumProvider,
        widget.progressProvider,
      ]),
      builder: (context, _) {
        if (widget.curriculumProvider.isLoading) {
          return Center(
            child: CircularProgressIndicator(color: accent),
          );
        }

        final allForScope = widget.initialTopicId == null
            ? widget.curriculumProvider.problems
            : widget.curriculumProvider
                .getProblemsForTopic(widget.initialTopicId!);

        final q = _query.toLowerCase();
        final filtered = allForScope.where((p) {
          final matchesDiff = _selectedDifficulty == null ||
              p.difficulty == _selectedDifficulty;
          final matchesBookmark = !_bookmarkedOnly ||
              widget.progressProvider.isProblemBookmarked(p.id);
          final matchesQuery = q.isEmpty ||
              p.title.toLowerCase().contains(q) ||
              p.topicTitle.toLowerCase().contains(q) ||
              p.difficulty.label.toLowerCase().contains(q);
          return matchesDiff && matchesBookmark && matchesQuery;
        }).toList();

        final solvedInScope = allForScope
            .where(
              (p) =>
                  widget.progressProvider.statusForProblem(p.id) ==
                  SubmissionStatus.solved,
            )
            .length;
        final savedInScope = allForScope
            .where((p) => widget.progressProvider.isProblemBookmarked(p.id))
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
                  color: softAccent.withValues(alpha: isDark ? 0.85 : 0.55),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Coding Challenges',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$solvedInScope of ${allForScope.length} solved',
                          style: TextStyle(fontSize: 13, color: textSecondary),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.cardColor(context),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        allForScope.isEmpty
                            ? '0%'
                            : '${((solvedInScope / allForScope.length) * 100).round()}%',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Search bar
              TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _query = val.trim()),
                decoration: InputDecoration(
                  hintText: 'Search problems (Two Sum, Trees, Medium...)',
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

              const SizedBox(height: 12),

              // Difficulty & Saved Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildDiffChip(
                      context: context,
                      label: 'All',
                      selected: _selectedDifficulty == null && !_bookmarkedOnly,
                      onTap: () => setState(() {
                        _selectedDifficulty = null;
                        _bookmarkedOnly = false;
                      }),
                    ),
                    const SizedBox(width: 8),
                    ...ProblemDifficulty.values.map(
                      (diff) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _buildDiffChip(
                          context: context,
                          label: diff.label,
                          selected: _selectedDifficulty == diff,
                          accentColor: _difficultyColor(diff, isDark),
                          onTap: () => setState(() {
                            _selectedDifficulty =
                                _selectedDifficulty == diff ? null : diff;
                          }),
                        ),
                      ),
                    ),
                    _buildDiffChip(
                      context: context,
                      label: savedInScope > 0 ? 'Saved ($savedInScope)' : 'Saved',
                      icon: _bookmarkedOnly
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      selected: _bookmarkedOnly,
                      onTap: () =>
                          setState(() => _bookmarkedOnly = !_bookmarkedOnly),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 36),
                  child: Center(
                    child: Column(
                      children: [
                        Text(
                          _bookmarkedOnly && _query.isEmpty
                              ? 'No bookmarked problems yet.'
                              : 'No coding problems match this filter.',
                          style: TextStyle(color: textSecondary),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _query = '';
                              _selectedDifficulty = null;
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
                ...filtered.map((problem) {
                  final status =
                      widget.progressProvider.statusForProblem(problem.id);
                  final diffColor = _difficultyColor(problem.difficulty, isDark);
                  final bookmarked =
                      widget.progressProvider.isProblemBookmarked(problem.id);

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
                                allProblems: widget.curriculumProvider.problems,
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              _buildStatusIcon(status, isDark),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      problem.title,
                                      style: TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.bold,
                                        color: textPrimary,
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
                                                .withValues(alpha: 0.14),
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
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: bookmarked
                                    ? 'Remove bookmark'
                                    : 'Bookmark problem',
                                icon: Icon(
                                  bookmarked
                                      ? Icons.bookmark_rounded
                                      : Icons.bookmark_border_rounded,
                                  size: 20,
                                  color: bookmarked ? accent : textSecondary,
                                ),
                                onPressed: () => widget.progressProvider
                                    .toggleProblemBookmark(problem.id),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: textSecondary,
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
    required BuildContext context,
    required String label,
    required bool selected,
    Color? accentColor,
    IconData? icon,
    required VoidCallback onTap,
  }) {
    final active = accentColor ?? AppTheme.primaryPurple;
    final fgUnselected = AppTheme.textPrimary(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? active : AppTheme.cardColor(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? active : AppTheme.borderColor(context),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: selected ? Colors.white : AppTheme.accent(context),
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : fgUnselected,
              ),
            ),
          ],
        ),
      ),
    );
  }
}