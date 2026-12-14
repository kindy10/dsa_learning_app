import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/topic_lesson.dart';
import '../providers/curriculum_provider.dart';
import '../providers/progress_provider.dart';
import 'practice_screen.dart';
import 'problem_list_screen.dart';

/// TopicHubScreen is the full learning hub for a single DSA topic.
/// It gives students structured theory, Big-O tables, pros/cons, and
/// reference code, with direct actions to Visualize, take the Topic Quiz,
/// or solve Coding Challenges.
class TopicHubScreen extends StatelessWidget {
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

  /// Records topic practice in Firestore and opens the interactive visualizer.
  void _launchVisualizer(BuildContext context) {
    progressProvider.recordTopicPractice(
      topic: lesson.title,
      category: lesson.category,
    );
    Navigator.push(
      context,
      MaterialPageRoute(builder: visualizerBuilder),
    );
  }

  @override
  Widget build(BuildContext context) {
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
        body: TabBarView(
          children: [
            _buildOverviewTab(),
            _buildComplexityTab(),
            _buildCodeTab(),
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
                    icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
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
                            progressProvider: progressProvider,
                            curriculumProvider: curriculumProvider,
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
                            progressProvider: progressProvider,
                            curriculumProvider: curriculumProvider,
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

  /// Tab 1: Full explanation, key concepts, and real-world applications.
  Widget _buildOverviewTab() {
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
  Widget _buildComplexityTab() {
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

  /// Tab 3: Clean dark code block showing the core implementation template.
  Widget _buildCodeTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(lesson.codeTitle),
          const SizedBox(height: 12),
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
                lesson.codeSnippet,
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
            'Tip: Study the implementation above, then launch the Visualizer, take the Quiz, or solve a Coding Challenge below.',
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