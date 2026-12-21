import 'dart:math';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/quiz_question.dart';
import '../providers/curriculum_provider.dart';
import '../providers/progress_provider.dart';
import '../widgets/offline_banner.dart';
import 'problem_list_screen.dart';

class _QuizSessionItem {
  final QuizQuestion question;
  final List<String> options;
  final int correctIndex;

  const _QuizSessionItem({
    required this.question,
    required this.options,
    required this.correctIndex,
  });
}

class _MissedAttempt {
  final QuizQuestion question;
  final String selectedAnswer;
  final String correctAnswer;

  const _MissedAttempt({
    required this.question,
    required this.selectedAnswer,
    required this.correctAnswer,
  });
}

/// PracticeScreen provides a unified Dark Mode–ready Practice hub with
/// Quizzes / Coding switching, Difficulty & Topic filters, Python/C++ snippet
/// toggle, Shuffle mode, Review Missed Answers, and Retry Missed Only.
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
  static final RegExp _positionalOptionPattern = RegExp(
    r'\b(all of the above|none of the above|both [a-d] and [a-d])\b',
    caseSensitive: false,
  );

  final Random _random = Random();

  bool _showCodingTab = false;
  bool _shuffleEnabled = true;
  bool _retryMissedMode = false;
  String _codeLanguage = 'python';
  QuizDifficulty? _selectedDifficulty;
  late String _selectedTopicId;

  String _cachedFilterKey = '';
  List<_QuizSessionItem> _deck = [];
  final List<_MissedAttempt> _missedAttempts = [];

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

  List<_QuizSessionItem> _buildDeck(List<QuizQuestion> source) {
    final ordered = List<QuizQuestion>.from(source);
    if (_shuffleEnabled) {
      ordered.shuffle(_random);
    }

    return ordered.map((q) {
      final hasPositionalRef = q.options.any(
        (opt) => _positionalOptionPattern.hasMatch(opt),
      );
      if (!_shuffleEnabled || hasPositionalRef) {
        return _QuizSessionItem(
          question: q,
          options: q.options,
          correctIndex: q.correctIndex,
        );
      }

      final indices = List<int>.generate(q.options.length, (i) => i)
        ..shuffle(_random);
      return _QuizSessionItem(
        question: q,
        options: indices.map((i) => q.options[i]).toList(),
        correctIndex: indices.indexOf(q.correctIndex),
      );
    }).toList();
  }

  void _resetSessionWithDeck(List<QuizQuestion> source, {required String key}) {
    _cachedFilterKey = key;
    _deck = _buildDeck(source);
    _missedAttempts.clear();
    _currentIndex = 0;
    _selectedOptionIndex = null;
    _hasSubmitted = false;
    _isCompleted = false;
    _score = 0;
  }

  void _applyFilter({
    QuizDifficulty? difficulty,
    bool updateDifficulty = false,
    String? topicId,
  }) {
    setState(() {
      if (updateDifficulty) _selectedDifficulty = difficulty;
      if (topicId != null) _selectedTopicId = topicId;
      _retryMissedMode = false;
      _cachedFilterKey = '';
      _deck = [];
      _missedAttempts.clear();
      _currentIndex = 0;
      _selectedOptionIndex = null;
      _hasSubmitted = false;
      _isCompleted = false;
      _score = 0;
    });
  }

  void _toggleShuffle() {
    setState(() {
      _shuffleEnabled = !_shuffleEnabled;
      if (!_retryMissedMode) {
        _cachedFilterKey = '';
      } else {
        final retryQuestions = _deck.map((item) => item.question).toList();
        _resetSessionWithDeck(retryQuestions, key: 'retry::$_shuffleEnabled');
      }
    });
  }

  void _handleSubmit(_QuizSessionItem currentItem) {
    if (_selectedOptionIndex == null || _hasSubmitted) return;

    setState(() {
      _hasSubmitted = true;
      if (_selectedOptionIndex == currentItem.correctIndex) {
        _score++;
      } else {
        _missedAttempts.add(
          _MissedAttempt(
            question: currentItem.question,
            selectedAnswer: currentItem.options[_selectedOptionIndex!],
            correctAnswer: currentItem.options[currentItem.correctIndex],
          ),
        );
      }
    });
  }

  void _handleNext() {
    setState(() {
      if (_currentIndex + 1 < _deck.length) {
        _currentIndex++;
        _selectedOptionIndex = null;
        _hasSubmitted = false;
      } else {
        _isCompleted = true;
        if (!_retryMissedMode) {
          final activeTopic = _selectedTopicId == 'all'
              ? null
              : widget.curriculumProvider.getTopicById(_selectedTopicId);
          widget.progressProvider.recordQuizCompletion(
            score: _score,
            total: _deck.length,
            difficultyLabel: _selectedDifficulty?.label ?? 'All',
            topicId: _selectedTopicId == 'all' ? null : _selectedTopicId,
            topicTitle: activeTopic?.title,
          );
        }
      }
    });
  }

  void _handleRestart() {
    final source = _filterQuestions(widget.curriculumProvider.quizzes);
    setState(() {
      _retryMissedMode = false;
      _resetSessionWithDeck(
        source,
        key: source.map((q) => q.id).join('|'),
      );
    });
  }

  void _handleRetryMissed() {
    final missedQuestions =
        _missedAttempts.map((attempt) => attempt.question).toList();
    if (missedQuestions.isEmpty) return;

    setState(() {
      _retryMissedMode = true;
      _resetSessionWithDeck(
        missedQuestions,
        key: 'retry::${missedQuestions.map((q) => q.id).join('|')}',
      );
    });
  }

  Color _difficultyColor(QuizDifficulty diff, bool isDark) {
    switch (diff) {
      case QuizDifficulty.easy:
        return isDark ? Colors.green.shade300 : Colors.green.shade700;
      case QuizDifficulty.medium:
        return isDark ? Colors.orange.shade300 : Colors.orange.shade800;
      case QuizDifficulty.hard:
        return isDark ? Colors.red.shade300 : Colors.red.shade700;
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
        final isDark = AppTheme.isDark(context);
        final accent = AppTheme.accent(context);
        final softAccent = AppTheme.softAccent(context);
        final textPrimary = AppTheme.textPrimary(context);
        final textSecondary = AppTheme.textSecondary(context);

        if (widget.curriculumProvider.isLoading) {
          return Center(
            child: CircularProgressIndicator(color: accent),
          );
        }

        if (!_retryMissedMode) {
          final filtered = _filterQuestions(widget.curriculumProvider.quizzes);
          final filterKey = filtered.map((q) => q.id).join('|');
          if (_cachedFilterKey != filterKey) {
            _resetSessionWithDeck(filtered, key: filterKey);
          }
        }

        if (_isCompleted && _deck.isNotEmpty) {
          return _buildCompletionView(context);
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
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: softAccent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Best: ${widget.progressProvider.bestQuizScorePercent}%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),

              if (widget.curriculumProvider.isOfflineFallback) ...[
                const SizedBox(height: 10),
                const OfflineBanner(),
              ],

              if (_retryMissedMode) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.orange.shade900.withValues(alpha: 0.28)
                        : Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark
                          ? Colors.orange.shade700
                          : Colors.orange.shade200,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.replay_rounded,
                        size: 16,
                        color: isDark
                            ? Colors.orange.shade200
                            : Colors.orange.shade900,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Retrying missed questions (no duplicate topic credit)',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? Colors.orange.shade200
                                : Colors.orange.shade900,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _handleRestart,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text('Exit'),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 14),

              // 2. Difficulty Filter Chips + Shuffle Toggle
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip(
                      context: context,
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
                          context: context,
                          label: diff.label,
                          selected: _selectedDifficulty == diff,
                          accentColor: _difficultyColor(diff, isDark),
                          onTap: () => _applyFilter(
                            difficulty: diff,
                            updateDifficulty: true,
                          ),
                        ),
                      ),
                    ),
                    _buildFilterChip(
                      context: context,
                      label: _shuffleEnabled ? 'Shuffle: On' : 'Shuffle: Off',
                      selected: _shuffleEnabled,
                      icon: Icons.shuffle_rounded,
                      onTap: _toggleShuffle,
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
                      context: context,
                      label: 'All Topics',
                      selected: _selectedTopicId == 'all',
                      onTap: () => _applyFilter(topicId: 'all'),
                    ),
                    const SizedBox(width: 8),
                    ...widget.curriculumProvider.topics.map(
                      (topic) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _buildFilterChip(
                          context: context,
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

              if (_deck.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      children: [
                        Text(
                          'No questions match this filter combination.',
                          style: TextStyle(color: textSecondary),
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
                      'Question ${_currentIndex + 1} of ${_deck.length}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: accent,
                      ),
                    ),
                    Text(
                      'Score: $_score',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: (_currentIndex + 1) / _deck.length,
                    minHeight: 8,
                    backgroundColor: softAccent,
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),

                const SizedBox(height: 18),

                // 5. Question Card
                _buildQuestionCard(context, _deck[_currentIndex].question),

                const SizedBox(height: 16),

                // 6. Answer Options
                ...List.generate(
                  _deck[_currentIndex].options.length,
                  (index) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildOptionCard(
                      context: context,
                      index: index,
                      text: _deck[_currentIndex].options[index],
                      correctIndex: _deck[_currentIndex].correctIndex,
                    ),
                  ),
                ),

                // 7. Explanation Banner
                if (_hasSubmitted) ...[
                  const SizedBox(height: 6),
                  Builder(
                    builder: (ctx) {
                      final bool answeredRight = _selectedOptionIndex ==
                          _deck[_currentIndex].correctIndex;
                      final bg = answeredRight
                          ? (isDark
                              ? Colors.green.shade900.withValues(alpha: 0.3)
                              : Colors.green.shade50)
                          : (isDark
                              ? Colors.red.shade900.withValues(alpha: 0.3)
                              : Colors.red.shade50);
                      final border = answeredRight
                          ? (isDark
                              ? Colors.green.shade600
                              : Colors.green.shade200)
                          : (isDark
                              ? Colors.red.shade600
                              : Colors.red.shade200);
                      final iconColor = answeredRight
                          ? (isDark
                              ? Colors.green.shade300
                              : Colors.green.shade700)
                          : (isDark
                              ? Colors.red.shade300
                              : Colors.red.shade700);

                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: border),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              answeredRight
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.cancel_outlined,
                              color: iconColor,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _deck[_currentIndex].question.explanation,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                  color: textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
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
                            ? _handleNext
                            : () => _handleSubmit(_deck[_currentIndex])),
                    child: Text(
                      _hasSubmitted
                          ? (_currentIndex + 1 == _deck.length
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

  Widget _buildQuestionCard(BuildContext context, QuizQuestion q) {
    final isDark = AppTheme.isDark(context);
    final diffColor = _difficultyColor(q.difficulty, isDark);
    final activeSnippet = q.snippetFor(_codeLanguage) ?? q.codeSnippet;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor(context)),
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
                  color: diffColor.withValues(alpha: 0.14),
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
                  color: AppTheme.softAccent(context),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  q.questionTypeLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.accent(context),
                  ),
                ),
              ),
              Text(
                q.topic,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            q.question,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary(context),
              height: 1.35,
            ),
          ),
          if (activeSnippet != null) ...[
            const SizedBox(height: 14),
            if (q.hasMultiLanguageCode) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'python', label: Text('Python')),
                      ButtonSegment(value: 'cpp', label: Text('C++')),
                    ],
                    selected: {_codeLanguage},
                    showSelectedIcon: false,
                    style: const ButtonStyle(
                      visualDensity: VisualDensity.compact,
                    ),
                    onSelectionChanged: (selection) {
                      setState(() => _codeLanguage = selection.first);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1B2E),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.darkBorder),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Text(
                  activeSnippet,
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
    required BuildContext context,
    required String label,
    required bool selected,
    Color? accentColor,
    IconData? icon,
    required VoidCallback onTap,
  }) {
    final activeColor = accentColor ?? AppTheme.primaryPurple;
    final fgUnselected = AppTheme.textPrimary(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? activeColor : AppTheme.cardColor(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? activeColor : AppTheme.borderColor(context),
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

  Widget _buildOptionCard({
    required BuildContext context,
    required int index,
    required String text,
    required int correctIndex,
  }) {
    final isDark = AppTheme.isDark(context);
    final bool isSelected = _selectedOptionIndex == index;
    final bool isCorrect = index == correctIndex;

    Color borderColor = AppTheme.borderColor(context);
    Color backgroundColor = AppTheme.cardColor(context);
    Color circleColor =
        isDark ? const Color(0xFF332D4A) : Colors.grey.shade200;
    IconData? trailingIcon;
    Color? trailingColor;

    if (!_hasSubmitted) {
      if (isSelected) {
        borderColor = AppTheme.accent(context);
        backgroundColor = AppTheme.softAccent(context).withValues(
          alpha: isDark ? 0.85 : 0.5,
        );
        circleColor = AppTheme.primaryPurple;
      }
    } else {
      if (isCorrect) {
        borderColor = isDark ? Colors.green.shade400 : Colors.green;
        backgroundColor = isDark
            ? Colors.green.shade900.withValues(alpha: 0.3)
            : Colors.green.shade50;
        circleColor = Colors.green.shade600;
        trailingIcon = Icons.check_circle_rounded;
        trailingColor = isDark ? Colors.green.shade300 : Colors.green;
      } else if (isSelected && !isCorrect) {
        borderColor = isDark ? Colors.red.shade400 : Colors.red;
        backgroundColor = isDark
            ? Colors.red.shade900.withValues(alpha: 0.3)
            : Colors.red.shade50;
        circleColor = Colors.red.shade600;
        trailingIcon = Icons.cancel_rounded;
        trailingColor = isDark ? Colors.red.shade300 : Colors.red;
      }
    }

    final bool highlighted = isSelected || (_hasSubmitted && isCorrect);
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
            width: highlighted ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: highlighted ? circleColor : AppTheme.bgColor(context),
                shape: BoxShape.circle,
              ),
              child: Text(
                letter,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: highlighted
                      ? Colors.white
                      : AppTheme.textPrimary(context),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textPrimary(context),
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

  Widget _buildCompletionView(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final accent = AppTheme.accent(context);
    final textPrimary = AppTheme.textPrimary(context);
    final textSecondary = AppTheme.textSecondary(context);

    final int totalQuestions = _deck.length;
    final int percentage = ((_score / totalQuestions) * 100).round();
    final bool hasMissed = _missedAttempts.isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(26),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.softAccent(context),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      hasMissed
                          ? Icons.psychology_outlined
                          : Icons.emoji_events_rounded,
                      color: accent,
                      size: 46,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _retryMissedMode
                        ? 'Review Run Complete!'
                        : (hasMissed ? 'Quiz Completed!' : 'Perfect Score!'),
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'You scored $_score out of $totalQuestions ($percentage%)',
                    style: TextStyle(fontSize: 15.5, color: textSecondary),
                  ),
                  const SizedBox(height: 22),
                  if (hasMissed) ...[
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _handleRetryMissed,
                        icon: const Icon(Icons.replay_rounded),
                        label: Text(
                          'Retry Missed Only (${_missedAttempts.length})',
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: hasMissed
                        ? OutlinedButton.icon(
                            onPressed: _handleRestart,
                            icon: const Icon(Icons.refresh_rounded),
                            label: Text(
                              _shuffleEnabled
                                  ? 'New Shuffled Quiz'
                                  : 'Restart Full Quiz',
                            ),
                            style: OutlinedButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 13),
                              side: BorderSide(color: accent),
                              foregroundColor: accent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          )
                        : ElevatedButton.icon(
                            onPressed: _handleRestart,
                            icon: const Icon(Icons.refresh_rounded),
                            label: Text(
                              _shuffleEnabled
                                  ? 'New Shuffled Quiz'
                                  : 'Try Again',
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
          if (hasMissed) ...[
            const SizedBox(height: 22),
            Text(
              'Review Missed Answers',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            ..._missedAttempts.map((attempt) {
              final reviewSnippet = attempt.question.snippetFor(_codeLanguage) ??
                  attempt.question.codeSnippet;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardColor(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark
                          ? Colors.red.shade700.withValues(alpha: 0.6)
                          : Colors.red.shade100,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        attempt.question.question,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: textPrimary,
                        ),
                      ),
                      if (reviewSnippet != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E1B2E),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.darkBorder),
                          ),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Text(
                              reviewSnippet,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11.5,
                                height: 1.4,
                                color: Color(0xFFE9E4FF),
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Text(
                        'Your answer: ${attempt.selectedAnswer}',
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? Colors.red.shade300
                              : Colors.red.shade800,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Correct answer: ${attempt.correctAnswer}',
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? Colors.green.shade300
                              : Colors.green.shade800,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        attempt.question.explanation,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}