import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/quiz_question.dart';
import '../providers/curriculum_provider.dart';
import '../providers/progress_provider.dart';
import '../widgets/offline_banner.dart';
import 'problem_list_screen.dart';

/// PracticeScreen provides a unified Practice hub with a Quizzes / Coding
/// mode switcher, Difficulty (Easy/Medium/Hard) & Topic filters, code-tracing
/// snippets, offline fallback feedback, and Firestore progress syncing.
class PracticeScreen extends StatefulWidget {
  final ProgressProvider progressProvider;
  final CurriculumProvider curriculumProvider;
  final String? initialTopicId;

  const PracticeScreen({
    super.key,
    required this.progressProvider,
    required this.curriculumProvider,
    this.initialTopicId,
  });

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  bool _showCodingTab = false; // false = Quizzes, true = Coding Challenges
  QuizDifficulty? _selectedDifficulty; // null = All levels
  late String _selectedTopicId; // 'all' or a specific topicId

  int _currentIndex = 0;
  int? _selectedOptionIndex;
  bool _hasSubmitted = false;
  bool _isCompleted = false;
  int _score = 0;

  @override
  void initState() {
    super.initState();
    _selectedTopicId = widget.initialTopicId ?? 'all';
  }

  List<QuizQuestion> _filterQuestions(List<QuizQuestion> all) {
    return all.where((q) {
      final matchesDiff =
          _selectedDifficulty == null || q.difficulty == _selectedDifficulty;
      final matchesTopic =
          _selectedTopicId == 'all' || q.topicId == _selectedTopicId;
      return matchesDiff && matchesTopic;
    }).toList();
  }

  void _applyFilter({
    QuizDifficulty? difficulty,
    bool updateDifficulty = false,
    String? topicId,
  }) {
    setState(() {
      if (updateDifficulty) _selectedDifficulty = difficulty;
      if (topicId != null) _selectedTopicId = topicId;
      _currentIndex = 0;
      _selectedOptionIndex = null;
      _hasSubmitted = false;
      _isCompleted = false;
      _score = 0;
    });
  }

  void _handleSubmit(List<QuizQuestion> questions) {
    if (_selectedOptionIndex == null || _hasSubmitted) return;

    final currentQuestion = questions[_currentIndex];
    setState(() {
      _hasSubmitted = true;
      if (_selectedOptionIndex == currentQuestion.correctIndex) {
        _score++;
      }
    });
  }

  void _handleNext(List<QuizQuestion> questions) {
    setState(() {
      if (_currentIndex + 1 < questions.length) {
        _currentIndex++;
        _selectedOptionIndex = null;
        _hasSubmitted = false;
      } else {
        _isCompleted = true;
        widget.progressProvider.recordQuizCompletion(
          score: _score,
          total: questions.length,
          difficultyLabel: _selectedDifficulty?.label ?? 'All',
          topicId: _selectedTopicId == 'all' ? null : _selectedTopicId,
        );
      }
    });
  }

  void _handleRestart() {
    setState(() {
      _currentIndex = 0;
      _selectedOptionIndex = null;
      _hasSubmitted = false;
      _isCompleted = false;
      _score = 0;
    });
  }

  Color _difficultyColor(QuizDifficulty diff) {
    switch (diff) {
      case QuizDifficulty.easy:
        return Colors.green.shade700;
      case QuizDifficulty.medium:
        return Colors.orange.shade800;
      case QuizDifficulty.hard:
        return Colors.red.shade700;
    }
  }

  Widget _buildModeSwitcher() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
      child: SizedBox(
        width: double.infinity,
        child: SegmentedButton<bool>(
          segments: const [
            ButtonSegment(
              value: false,
              icon: Icon(Icons.quiz_outlined, size: 18),
              label: Text('Quizzes'),
            ),
            ButtonSegment(
              value: true,
              icon: Icon(Icons.code_rounded, size: 18),
              label: Text('Coding'),
            ),
          ],
          selected: {_showCodingTab},
          showSelectedIcon: false,
          onSelectionChanged: (selection) {
            setState(() => _showCodingTab = selection.first);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isPushedRoute = widget.initialTopicId != null;

    if (!isPushedRoute && _showCodingTab) {
      return Column(
        children: [
          _buildModeSwitcher(),
          Expanded(
            child: ProblemListScreen(
              progressProvider: widget.progressProvider,
              curriculumProvider: widget.curriculumProvider,
              embedded: true,
            ),
          ),
        ],
      );
    }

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

        final questions = _filterQuestions(widget.curriculumProvider.quizzes);

        if (_isCompleted && questions.isNotEmpty) {
          return _buildCompletionView(questions.length);
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header & Best Score Badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isPushedRoute ? 'Topic Quiz' : 'Practice Quiz',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.softPurple,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Best: ${widget.progressProvider.bestQuizScorePercent}%',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryPurple,
                      ),
                    ),
                  ),
                ],
              ),

              if (widget.curriculumProvider.isOfflineFallback) ...[
                const SizedBox(height: 10),
                const OfflineBanner(),
              ],

              const SizedBox(height: 14),

              // 2. Difficulty Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip(
                      label: 'All Levels',
                      selected: _selectedDifficulty == null,
                      onTap: () => _applyFilter(
                        difficulty: null,
                        updateDifficulty: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ...QuizDifficulty.values.map(
                      (diff) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _buildFilterChip(
                          label: diff.label,
                          selected: _selectedDifficulty == diff,
                          accentColor: _difficultyColor(diff),
                          onTap: () => _applyFilter(
                            difficulty: diff,
                            updateDifficulty: true,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // 3. Topic Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip(
                      label: 'All Topics',
                      selected: _selectedTopicId == 'all',
                      onTap: () => _applyFilter(topicId: 'all'),
                    ),
                    const SizedBox(width: 8),
                    ...widget.curriculumProvider.topics.map(
                      (topic) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _buildFilterChip(
                          label: topic.title,
                          selected: _selectedTopicId == topic.id,
                          onTap: () => _applyFilter(topicId: topic.id),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              if (questions.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      children: [
                        const Text(
                          'No questions match this filter combination.',
                          style: TextStyle(color: AppTheme.textGrey),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () => _applyFilter(
                            difficulty: null,
                            updateDifficulty: true,
                            topicId: 'all',
                          ),
                          child: const Text('Reset Filters'),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                // 4. Progress Indicator
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Question ${_currentIndex + 1} of ${questions.length}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryPurple,
                      ),
                    ),
                    Text(
                      'Score: $_score',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textGrey,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: (_currentIndex + 1) / questions.length,
                    minHeight: 8,
                    backgroundColor: AppTheme.softPurple,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppTheme.primaryPurple,
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // 5. Question Card
                _buildQuestionCard(questions[_currentIndex]),

                const SizedBox(height: 16),

                // 6. Answer Options
                ...List.generate(
                  questions[_currentIndex].options.length,
                  (index) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildOptionCard(
                      index: index,
                      text: questions[_currentIndex].options[index],
                      correctIndex: questions[_currentIndex].correctIndex,
                    ),
                  ),
                ),

                // 7. Explanation Banner
                if (_hasSubmitted) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _selectedOptionIndex ==
                              questions[_currentIndex].correctIndex
                          ? Colors.green.shade50
                          : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _selectedOptionIndex ==
                                questions[_currentIndex].correctIndex
                            ? Colors.green.shade200
                            : Colors.red.shade200,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          _selectedOptionIndex ==
                                  questions[_currentIndex].correctIndex
                              ? Icons.check_circle_outline_rounded
                              : Icons.cancel_outlined,
                          color: _selectedOptionIndex ==
                                  questions[_currentIndex].correctIndex
                              ? Colors.green.shade700
                              : Colors.red.shade700,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            questions[_currentIndex].explanation,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: AppTheme.textDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 18),

                // 8. Submit / Next Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _selectedOptionIndex == null
                        ? null
                        : (_hasSubmitted
                            ? () => _handleNext(questions)
                            : () => _handleSubmit(questions)),
                    child: Text(
                      _hasSubmitted
                          ? (_currentIndex + 1 == questions.length
                              ? 'Finish Quiz'
                              : 'Next Question')
                          : 'Submit Answer',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );

    if (isPushedRoute) {
      return Scaffold(
        appBar: AppBar(title: const Text('Topic Assessment')),
        body: SafeArea(child: content),
      );
    }

    return Column(
      children: [
        _buildModeSwitcher(),
        Expanded(child: content),
      ],
    );
  }

  Widget _buildQuestionCard(QuizQuestion q) {
    final diffColor = _difficultyColor(q.difficulty);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: diffColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  q.difficulty.label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: diffColor,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.softPurple,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  q.questionTypeLabel,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryPurple,
                  ),
                ),
              ),
              Text(
                q.topic,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textGrey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            q.question,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
              height: 1.35,
            ),
          ),
          if (q.codeSnippet != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1B2E),
                borderRadius: BorderRadius.circular(12),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Text(
                  q.codeSnippet!,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    height: 1.45,
                    color: Color(0xFFE9E4FF),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    Color? accentColor,
    required VoidCallback onTap,
  }) {
    final activeColor = accentColor ?? AppTheme.primaryPurple;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? activeColor : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? activeColor : Colors.grey.shade300,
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

  Widget _buildOptionCard({
    required int index,
    required String text,
    required int correctIndex,
  }) {
    final bool isSelected = _selectedOptionIndex == index;
    final bool isCorrect = index == correctIndex;

    Color borderColor = Colors.grey.shade200;
    Color backgroundColor = Colors.white;
    Color circleColor = Colors.grey.shade300;
    IconData? trailingIcon;
    Color? trailingColor;

    if (!_hasSubmitted) {
      if (isSelected) {
        borderColor = AppTheme.primaryPurple;
        backgroundColor = AppTheme.softPurple.withValues(alpha: 0.5);
        circleColor = AppTheme.primaryPurple;
      }
    } else {
      if (isCorrect) {
        borderColor = Colors.green;
        backgroundColor = Colors.green.shade50;
        circleColor = Colors.green;
        trailingIcon = Icons.check_circle_rounded;
        trailingColor = Colors.green;
      } else if (isSelected && !isCorrect) {
        borderColor = Colors.red;
        backgroundColor = Colors.red.shade50;
        circleColor = Colors.red;
        trailingIcon = Icons.cancel_rounded;
        trailingColor = Colors.red;
      }
    }

    final String letter = String.fromCharCode(65 + index);

    return InkWell(
      onTap: _hasSubmitted
          ? null
          : () => setState(() => _selectedOptionIndex = index),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: borderColor,
            width: isSelected || (_hasSubmitted && isCorrect) ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected || (_hasSubmitted && isCorrect)
                    ? circleColor
                    : Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Text(
                letter,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isSelected || (_hasSubmitted && isCorrect)
                      ? Colors.white
                      : AppTheme.textDark,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textDark,
                ),
              ),
            ),
            if (trailingIcon != null)
              Icon(trailingIcon, color: trailingColor, size: 22),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletionView(int totalQuestions) {
    final int percentage = ((_score / totalQuestions) * 100).round();

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: AppTheme.softPurple,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    color: AppTheme.primaryPurple,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Quiz Completed!',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'You scored $_score out of $totalQuestions ($percentage%)',
                  style: const TextStyle(
                    fontSize: 16,
                    color: AppTheme.textGrey,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _handleRestart,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Try Again'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}