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
/// It displays a live 4-step mastery checklist (Learn -> Visualize -> Quiz -> Code),
/// structured theory, Big-O tables, pros/cons, and multi-language reference code
/// (Python, Dart, C++).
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
  static const List<String> _languages = ['python', 'dart', 'cpp'];
  static const Map<String, String> _languageLabels = {
    'python': 'Python',
    'dart': 'Dart',
    'cpp': 'C++',
  };

  String _selectedLanguage = 'python';

  @override
  void initState() {
    super.initState();
    // Mark Step 1 (Learn) complete after the first frame renders
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.progressProvider.markTopicTheoryRead(widget.lesson.id);
    });
  }

  /// Records visualizer practice in Firestore and opens the interactive visualizer.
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
          bottom: const TabBar(
            labelColor: AppTheme.primaryPurple,
            unselectedLabelColor: AppTheme.textGrey,
            indicatorColor: AppTheme.primaryPurple,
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
            // Live 4-Step Mastery Checklist Banner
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
                return _buildMasteryChecklistBar(snapshot);
              },
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildOverviewTab(lesson),
                  _buildComplexityTab(lesson),
                  _buildCodeTab(lesson),
                ],
              ),
            ),
          ],
        ),
        // Sticky bottom action bar: Visualize, Quiz, and Coding Challenges
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () => _launchVisualizer(context),
                    icon: const Icon(
                      Icons.play_circle_outline_rounded,
                      size: 18,
                    ),
                    label: const Text(
                      'Visualize',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PracticeScreen(
                            progressProvider: widget.progressProvider,
                            curriculumProvider: widget.curriculumProvider,
                            initialTopicId: lesson.id,
                          ),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: AppTheme.primaryPurple),
                      foregroundColor: AppTheme.primaryPurple,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Quiz'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProblemListScreen(
                            progressProvider: widget.progressProvider,
                            curriculumProvider: widget.curriculumProvider,
                            initialTopicId: lesson.id,
                          ),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: AppTheme.primaryPurple),
                      foregroundColor: AppTheme.primaryPurple,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Code'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Displays the 4-step mastery loop checklist for this topic.
  Widget _buildMasteryChecklistBar(TopicMasterySnapshot snapshot) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: snapshot.isMastered
            ? Colors.green.shade50
            : AppTheme.softPurple.withValues(alpha: 0.45),
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildChecklistStep('Learn', snapshot.learnDone),
          _buildChecklistStep('Visualize', snapshot.visualizeDone),
          _buildChecklistStep('Quiz', snapshot.quizDone),
          _buildChecklistStep('Code', snapshot.codeDone),
        ],
      ),
    );
  }

  Widget _buildChecklistStep(String label, bool done) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 16,
          color: done ? Colors.green.shade700 : AppTheme.textGrey,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: done ? FontWeight.bold : FontWeight.w500,
            color: done ? Colors.green.shade800 : AppTheme.textGrey,
          ),
        ),
      ],
    );
  }

  /// Tab 1: Full explanation, key concepts, and real-world applications.
  Widget _buildOverviewTab(TopicLesson lesson) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.softPurple,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              lesson.category,
              style: const TextStyle(
                color: AppTheme.primaryPurple,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            lesson.summary,
            style: const TextStyle(
              fontSize: 15,
              height: 1.55,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 22),
          _buildSectionTitle('Key Concepts'),
          const SizedBox(height: 10),
          _buildBulletCard(
            items: lesson.keyConcepts,
            icon: Icons.lightbulb_outline_rounded,
            iconColor: AppTheme.primaryPurple,
          ),
          const SizedBox(height: 22),
          _buildSectionTitle('Real-World Applications'),
          const SizedBox(height: 10),
          _buildBulletCard(
            items: lesson.realWorldUses,
            icon: Icons.public_rounded,
            iconColor: Colors.teal,
          ),
        ],
      ),
    );
  }

  /// Tab 2: Big-O Time/Space table + Pros and Cons.
  Widget _buildComplexityTab(TopicLesson lesson) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Time Complexity'),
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
                  const TableRow(
                    decoration: BoxDecoration(color: AppTheme.softPurple),
                    children: [
                      _TableHeaderCell('Operation'),
                      _TableHeaderCell('Average'),
                      _TableHeaderCell('Worst'),
                    ],
                  ),
                  ...lesson.complexities.map(
                    (row) => TableRow(
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Colors.grey.shade200),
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
              color: AppTheme.softPurple.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Space Complexity',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
                Text(
                  lesson.spaceComplexity,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryPurple,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          _buildSectionTitle('Advantages'),
          const SizedBox(height: 10),
          _buildBulletCard(
            items: lesson.pros,
            icon: Icons.check_circle_outline_rounded,
            iconColor: Colors.green.shade700,
          ),
          const SizedBox(height: 20),
          _buildSectionTitle('Trade-offs & Limitations'),
          const SizedBox(height: 10),
          _buildBulletCard(
            items: lesson.cons,
            icon: Icons.warning_amber_rounded,
            iconColor: Colors.orange.shade800,
          ),
        ],
      ),
    );
  }

  /// Tab 3: Multi-language code viewer (Python, Dart, C++) matching Practice Coding.
  Widget _buildCodeTab(TopicLesson lesson) {
    final cleanTitle = lesson.codeTitle.replaceAll(
      RegExp(r'\s*\(Dart\)$', caseSensitive: false),
      '',
    );
    final activeLabel = _languageLabels[_selectedLanguage] ?? _selectedLanguage;
    final activeCode = lesson.snippetFor(_selectedLanguage);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('$cleanTitle ($activeLabel)'),
          const SizedBox(height: 12),

          // Language selector & Copy bar (matches ProblemWorkspaceScreen)
          Row(
            children: [
              DropdownButtonHideUnderline(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: DropdownButton<String>(
                    value: _selectedLanguage,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textDark,
                    ),
                    items: _languages
                        .map(
                          (lang) => DropdownMenuItem(
                            value: lang,
                            child: Text(_languageLabels[lang] ?? lang),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedLanguage = val);
                      }
                    },
                  ),
                ),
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

          // Dark syntax code card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1B2E),
              borderRadius: BorderRadius.circular(16),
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
          const Text(
            'Tip: Switch between Python, Dart, and C++ above, then tap Code below to practice implementing this pattern yourself.',
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textGrey,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: AppTheme.textDark,
      ),
    );
  }

  Widget _buildBulletCard({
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
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: AppTheme.textDark,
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
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: AppTheme.primaryPurple,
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
          color: isCode ? AppTheme.primaryPurple : AppTheme.textDark,
        ),
      ),
    );
  }
}