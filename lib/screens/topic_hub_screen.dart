import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme/app_theme.dart';
import '../models/roadmap_progress.dart';
import '../models/topic_lesson.dart';
import '../providers/curriculum_provider.dart';
import '../providers/progress_provider.dart';
import 'practice_screen.dart';
import 'problem_list_screen.dart';

/// TopicHubScreen is the full learning hub for a single DSA topic.
/// Supports adaptive Dark Mode, topic bookmarks, Python & C++ reference code,
/// a live 4-step mastery checklist, and a dynamic Next-Step action bar.
class TopicHubScreen extends StatefulWidget {
  final TopicLesson lesson;
  final ProgressProvider progressProvider;
  final CurriculumProvider curriculumProvider;
  final WidgetBuilder visualizerBuilder;

  const TopicHubScreen({
    super.key,
    required this.lesson,
    required this.progressProvider,
    required this.curriculumProvider,
    required this.visualizerBuilder,
  });

  @override
  State<TopicHubScreen> createState() => _TopicHubScreenState();
}

class _TopicHubScreenState extends State<TopicHubScreen> {
  static const List<String> _languages = ['python', 'cpp'];
  static const Map<String, String> _languageLabels = {
    'python': 'Python',
    'cpp': 'C++',
  };

  String _selectedLanguage = 'python';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.progressProvider.markTopicTheoryRead(widget.lesson.id);
    });
  }

  void _launchVisualizer(BuildContext context) {
    widget.progressProvider.recordTopicPractice(
      topic: widget.lesson.title,
      category: widget.lesson.category,
      topicId: widget.lesson.id,
    );
    Navigator.push(
      context,
      MaterialPageRoute(builder: widget.visualizerBuilder),
    );
  }

  void _launchQuiz(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PracticeScreen(
          progressProvider: widget.progressProvider,
          curriculumProvider: widget.curriculumProvider,
          initialTopicId: widget.lesson.id,
        ),
      ),
    );
  }

  void _launchCoding(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProblemListScreen(
          progressProvider: widget.progressProvider,
          curriculumProvider: widget.curriculumProvider,
          initialTopicId: widget.lesson.id,
        ),
      ),
    );
  }

  Future<void> _copyCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF1E1B2E),
          duration: const Duration(seconds: 2),
          content: Text(
            'Copied ${_languageLabels[_selectedLanguage]} example to clipboard.',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(lesson.title),
          actions: [
            ListenableBuilder(
              listenable: widget.progressProvider,
              builder: (context, _) {
                final saved =
                    widget.progressProvider.isTopicBookmarked(lesson.id);
                return IconButton(
                  tooltip: saved ? 'Remove bookmark' : 'Bookmark topic',
                  icon: Icon(
                    saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: saved ? AppTheme.accent(context) : null,
                  ),
                  onPressed: () =>
                      widget.progressProvider.toggleTopicBookmark(lesson.id),
                );
              },
            ),
          ],
          bottom: const TabBar(
            indicatorWeight: 3,
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Complexity'),
              Tab(text: 'Code'),
            ],
          ),
        ),
        body: Column(
          children: [
            ListenableBuilder(
              listenable: Listenable.merge([
                widget.progressProvider,
                widget.curriculumProvider,
              ]),
              builder: (context, _) {
                final roadmap = widget.progressProvider.evaluateRoadmap(
                  topics: widget.curriculumProvider.topics,
                  problems: widget.curriculumProvider.problems,
                );
                final snapshot = roadmap[lesson.id];
                if (snapshot == null) return const SizedBox.shrink();
                return _buildMasteryChecklistBar(context, snapshot);
              },
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildOverviewTab(context, lesson),
                  _buildComplexityTab(context, lesson),
                  _buildCodeTab(context, lesson),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: AppTheme.cardColor(context),
            border: Border(
              top: BorderSide(color: AppTheme.borderColor(context)),
            ),
          ),
          child: SafeArea(
            top: false,
            child: ListenableBuilder(
              listenable: Listenable.merge([
                widget.progressProvider,
                widget.curriculumProvider,
              ]),
              builder: (context, _) {
                final roadmap = widget.progressProvider.evaluateRoadmap(
                  topics: widget.curriculumProvider.topics,
                  problems: widget.curriculumProvider.problems,
                );
                return _buildNextStepActionBar(context, roadmap[lesson.id]);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNextStepActionBar(
    BuildContext context,
    TopicMasterySnapshot? snapshot,
  ) {
    final bool visDone = snapshot?.visualizeDone ?? false;
    final bool quizDone = snapshot?.quizDone ?? false;
    final bool codeDone = snapshot?.codeDone ?? false;

    final String nextStep = !visDone
        ? 'visualize'
        : (!quizDone ? 'quiz' : (!codeDone ? 'code' : 'none'));

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Row(
        children: [
          _buildActionButton(
            context: context,
            label: 'Visualize',
            isPrimary: nextStep == 'visualize' || nextStep == 'none',
            isDone: visDone,
            defaultIcon: Icons.play_circle_outline_rounded,
            onPressed: () => _launchVisualizer(context),
          ),
          const SizedBox(width: 8),
          _buildActionButton(
            context: context,
            label: 'Quiz',
            isPrimary: nextStep == 'quiz',
            isDone: quizDone,
            defaultIcon: Icons.quiz_outlined,
            onPressed: () => _launchQuiz(context),
          ),
          const SizedBox(width: 8),
          _buildActionButton(
            context: context,
            label: 'Code',
            isPrimary: nextStep == 'code',
            isDone: codeDone,
            defaultIcon: Icons.code_rounded,
            onPressed: () => _launchCoding(context),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required BuildContext context,
    required String label,
    required bool isPrimary,
    required bool isDone,
    required IconData defaultIcon,
    required VoidCallback onPressed,
  }) {
    final isDark = AppTheme.isDark(context);
    final accent = AppTheme.accent(context);
    final doneColor = isDark ? Colors.green.shade300 : Colors.green.shade700;

    final icon = Icon(
      isDone ? Icons.check_circle_rounded : defaultIcon,
      size: 17,
      color: isPrimary ? Colors.white : (isDone ? doneColor : accent),
    );

    if (isPrimary) {
      return Expanded(
        flex: 2,
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: icon,
          label: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      );
    }

    return Expanded(
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          side: BorderSide(
            color: isDone
                ? (isDark ? Colors.green.shade500 : Colors.green.shade400)
                : accent,
          ),
          foregroundColor: isDone ? doneColor : accent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isDone) ...[
              Icon(Icons.check_rounded, size: 14, color: doneColor),
              const SizedBox(width: 3),
            ],
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMasteryChecklistBar(
    BuildContext context,
    TopicMasterySnapshot snapshot,
  ) {
    final isDark = AppTheme.isDark(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: snapshot.isMastered
            ? (isDark
                ? Colors.green.shade900.withValues(alpha: 0.32)
                : Colors.green.shade50)
            : AppTheme.softAccent(context).withValues(
                alpha: isDark ? 0.7 : 0.45,
              ),
        border: Border(
          bottom: BorderSide(color: AppTheme.borderColor(context)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildChecklistStep(context, 'Learn', snapshot.learnDone),
          _buildChecklistStep(context, 'Visualize', snapshot.visualizeDone),
          _buildChecklistStep(context, 'Quiz', snapshot.quizDone),
          _buildChecklistStep(context, 'Code', snapshot.codeDone),
        ],
      ),
    );
  }

  Widget _buildChecklistStep(BuildContext context, String label, bool done) {
    final isDark = AppTheme.isDark(context);
    final doneColor = isDark ? Colors.green.shade300 : Colors.green.shade700;
    final doneTextColor =
        isDark ? Colors.green.shade200 : Colors.green.shade800;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 16,
          color: done ? doneColor : AppTheme.textSecondary(context),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: done ? FontWeight.bold : FontWeight.w500,
            color: done ? doneTextColor : AppTheme.textSecondary(context),
          ),
        ),
      ],
    );
  }

  Widget _buildOverviewTab(BuildContext context, TopicLesson lesson) {
    final isDark = AppTheme.isDark(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.softAccent(context),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              lesson.category,
              style: TextStyle(
                color: AppTheme.accent(context),
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            lesson.summary,
            style: TextStyle(
              fontSize: 15,
              height: 1.55,
              color: AppTheme.textPrimary(context),
            ),
          ),
          const SizedBox(height: 22),
          _buildSectionTitle(context, 'Key Concepts'),
          const SizedBox(height: 10),
          _buildBulletCard(
            context: context,
            items: lesson.keyConcepts,
            icon: Icons.lightbulb_outline_rounded,
            iconColor: AppTheme.accent(context),
          ),
          const SizedBox(height: 22),
          _buildSectionTitle(context, 'Real-World Applications'),
          const SizedBox(height: 10),
          _buildBulletCard(
            context: context,
            items: lesson.realWorldUses,
            icon: Icons.public_rounded,
            iconColor: isDark ? Colors.teal.shade300 : Colors.teal,
          ),
        ],
      ),
    );
  }

  Widget _buildComplexityTab(BuildContext context, TopicLesson lesson) {
    final isDark = AppTheme.isDark(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(context, 'Time Complexity'),
          const SizedBox(height: 10),
          Card(
            margin: EdgeInsets.zero,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Table(
                columnWidths: const {
                  0: FlexColumnWidth(2.2),
                  1: FlexColumnWidth(1.1),
                  2: FlexColumnWidth(1.1),
                },
                children: [
                  TableRow(
                    decoration: BoxDecoration(
                      color: AppTheme.softAccent(context),
                    ),
                    children: const [
                      _TableHeaderCell('Operation'),
                      _TableHeaderCell('Average'),
                      _TableHeaderCell('Worst'),
                    ],
                  ),
                  ...lesson.complexities.map(
                    (row) => TableRow(
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: AppTheme.borderColor(context)),
                        ),
                      ),
                      children: [
                        _TableDataCell(row.operation, isBold: true),
                        _TableDataCell(row.average, isCode: true),
                        _TableDataCell(row.worst, isCode: true),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.softAccent(context).withValues(
                alpha: isDark ? 0.85 : 0.55,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Space Complexity',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                Text(
                  lesson.spaceComplexity,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.accent(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          _buildSectionTitle(context, 'Advantages'),
          const SizedBox(height: 10),
          _buildBulletCard(
            context: context,
            items: lesson.pros,
            icon: Icons.check_circle_outline_rounded,
            iconColor: isDark ? Colors.green.shade300 : Colors.green.shade700,
          ),
          const SizedBox(height: 20),
          _buildSectionTitle(context, 'Trade-offs & Limitations'),
          const SizedBox(height: 10),
          _buildBulletCard(
            context: context,
            items: lesson.cons,
            icon: Icons.warning_amber_rounded,
            iconColor: isDark ? Colors.orange.shade300 : Colors.orange.shade800,
          ),
        ],
      ),
    );
  }

  Widget _buildCodeTab(BuildContext context, TopicLesson lesson) {
    final cleanTitle = lesson.codeTitle.replaceAll(
      RegExp(r'\s*\((Dart|Python|C\+\+)\)$', caseSensitive: false),
      '',
    );
    final activeLabel = _languageLabels[_selectedLanguage] ?? _selectedLanguage;
    final activeCode = lesson.snippetFor(_selectedLanguage);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(context, '$cleanTitle ($activeLabel)'),
          const SizedBox(height: 12),
          Row(
            children: [
              SegmentedButton<String>(
                segments: _languages
                    .map(
                      (lang) => ButtonSegment(
                        value: lang,
                        label: Text(_languageLabels[lang] ?? lang),
                      ),
                    )
                    .toList(),
                selected: {_selectedLanguage},
                showSelectedIcon: false,
                onSelectionChanged: (selection) {
                  setState(() => _selectedLanguage = selection.first);
                },
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _copyCode(activeCode),
                icon: const Icon(Icons.copy_rounded, size: 17),
                label: const Text('Copy'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1B2E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.darkBorder),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SelectableText(
                activeCode,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13,
                  height: 1.55,
                  color: Color(0xFFE9E4FF),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Tip: Switch between Python and C++ above, then follow the highlighted button below to complete your next mastery step.',
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary(context),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: AppTheme.textPrimary(context),
      ),
    );
  }

  Widget _buildBulletCard({
    required BuildContext context,
    required List<String> items,
    required IconData icon,
    required Color iconColor,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: List.generate(items.length, (index) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: index == items.length - 1 ? 0 : 12,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 18, color: iconColor),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      items[index],
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _TableHeaderCell extends StatelessWidget {
  final String text;
  const _TableHeaderCell(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: AppTheme.accent(context),
        ),
      ),
    );
  }
}

class _TableDataCell extends StatelessWidget {
  final String text;
  final bool isBold;
  final bool isCode;

  const _TableDataCell(
    this.text, {
    this.isBold = false,
    this.isCode = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: isBold ? FontWeight.w600 : FontWeight.normal,
          fontFamily: isCode ? 'monospace' : null,
          color: isCode
              ? AppTheme.accent(context)
              : AppTheme.textPrimary(context),
        ),
      ),
    );
  }
}