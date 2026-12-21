import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme/app_theme.dart';
import '../models/coding_problem.dart';
import '../providers/progress_provider.dart';
import '../repositories/code_runner_repository.dart';

/// ProblemWorkspaceScreen provides a Dark Mode–ready 3-tab Python & C++ coding
/// environment with bookmarks, auto-saved drafts, quick symbols, Python/C++
/// editorials, live Codapi test evaluation, and a Next Challenge CTA.
class ProblemWorkspaceScreen extends StatefulWidget {
  final CodingProblem problem;
  final ProgressProvider progressProvider;
  final List<CodingProblem>? allProblems;

  const ProblemWorkspaceScreen({
    super.key,
    required this.problem,
    required this.progressProvider,
    this.allProblems,
  });

  @override
  State<ProblemWorkspaceScreen> createState() => _ProblemWorkspaceScreenState();
}

class _ProblemWorkspaceScreenState extends State<ProblemWorkspaceScreen> {
  static const List<String> _languages = ['python', 'cpp'];
  static const Map<String, String> _languageLabels = {
    'python': 'Python',
    'cpp': 'C++',
  };
  static const List<String> _quickSymbols = [
    '  ',
    '(',
    ')',
    '{',
    '}',
    '[',
    ']',
    ':',
    ';',
    '=',
    '<',
    '>',
    '&',
  ];

  final CodeRunnerRepository _codeRunner = CodeRunnerRepository();
  final Map<String, String> _draftsByLanguage = {};

  late final TextEditingController _codeController;
  late String _selectedLanguage;
  late String _editorialLanguage;

  Timer? _draftTimer;
  int _revealedHintsCount = 0;
  bool _isExecuting = false;
  bool _lastWasSubmit = false;
  bool _draftSavedIndicator = false;
  ExecutionResult? _lastResult;

  CodingProblem? get _nextProblem {
    final list = widget.allProblems;
    if (list == null || list.isEmpty) return null;
    final idx = list.indexWhere((p) => p.id == widget.problem.id);
    if (idx < 0 || idx + 1 >= list.length) return null;
    return list[idx + 1];
  }

  @override
  void initState() {
    super.initState();
    final saved = widget.progressProvider.submissions[widget.problem.id];
    _selectedLanguage =
        (saved != null && _languages.contains(saved.language))
            ? saved.language
            : 'python';
    _editorialLanguage = _selectedLanguage;

    for (final lang in _languages) {
      _draftsByLanguage[lang] = widget.problem.starterCode[lang] ?? '';
    }
    if (saved != null && saved.lastCode.trim().isNotEmpty) {
      _draftsByLanguage[_selectedLanguage] = saved.lastCode;
    }

    _codeController = TextEditingController(
      text: _draftsByLanguage[_selectedLanguage] ?? '',
    );
    _codeController.addListener(_onCodeChanged);
  }

  @override
  void dispose() {
    _draftTimer?.cancel();
    _codeController.removeListener(_onCodeChanged);
    _draftsByLanguage[_selectedLanguage] = _codeController.text;
    _flushDraft(notify: false);
    _codeController.dispose();
    super.dispose();
  }

  void _onCodeChanged() {
    _draftsByLanguage[_selectedLanguage] = _codeController.text;
    if (_draftSavedIndicator) {
      setState(() => _draftSavedIndicator = false);
    }
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 1500), () {
      _flushDraft(notify: false, showSavedHint: true);
    });
  }

  Future<void> _flushDraft({
    bool notify = false,
    bool showSavedHint = false,
  }) async {
    final currentCode = _draftsByLanguage[_selectedLanguage] ?? '';
    final existing = widget.progressProvider.submissions[widget.problem.id];
    final starter = (widget.problem.starterCode[_selectedLanguage] ?? '').trim();

    if (existing == null && currentCode.trim() == starter) return;

    await widget.progressProvider.saveCodeDraft(
      problem: widget.problem,
      language: _selectedLanguage,
      code: currentCode,
      notify: notify,
    );

    if (showSavedHint && mounted) {
      setState(() => _draftSavedIndicator = true);
    }
  }

  void _changeLanguage(String newLang) {
    if (newLang == _selectedLanguage) return;
    _draftsByLanguage[_selectedLanguage] = _codeController.text;
    _draftTimer?.cancel();

    setState(() {
      _selectedLanguage = newLang;
      _editorialLanguage = newLang;
      _lastResult = null;
      _draftSavedIndicator = false;
      _codeController.text =
          _draftsByLanguage[newLang] ?? widget.problem.starterCode[newLang] ?? '';
    });
    _flushDraft(notify: false);
  }

  void _resetStarterCode() {
    final starter = widget.problem.starterCode[_selectedLanguage] ?? '';
    setState(() {
      _draftsByLanguage[_selectedLanguage] = starter;
      _codeController.text = starter;
      _lastResult = null;
      _draftSavedIndicator = false;
    });
  }

  void _insertSymbol(String symbol) {
    final text = _codeController.text;
    final selection = _codeController.selection;
    final start = selection.start >= 0 ? selection.start : text.length;
    final end = selection.end >= 0 ? selection.end : text.length;

    final updated = text.replaceRange(start, end, symbol);
    _codeController.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + symbol.length),
    );
  }

  Future<void> _copyEditorialCode(String code) async {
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
            'Copied ${_languageLabels[_editorialLanguage]} solution to clipboard.',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
  }

  Future<void> _runExecution({required bool isSubmit}) async {
    if (_isExecuting) return;
    _draftTimer?.cancel();
    _draftsByLanguage[_selectedLanguage] = _codeController.text;

    setState(() => _isExecuting = true);

    final testCases = isSubmit
        ? widget.problem.testCases
        : widget.problem.visibleTestCases;

    final result = await _codeRunner.execute(
      problem: widget.problem,
      language: _selectedLanguage,
      sourceCode: _codeController.text,
      testCases: testCases,
    );

    if (isSubmit) {
      await widget.progressProvider.recordProblemSubmission(
        problem: widget.problem,
        language: _selectedLanguage,
        code: _codeController.text,
        accepted: result.isAccepted,
        runtimeMs: result.runtimeMs,
      );
    } else {
      await _flushDraft(notify: false);
    }

    if (!mounted) return;
    setState(() {
      _isExecuting = false;
      _lastResult = result;
      _lastWasSubmit = isSubmit;
      _draftSavedIndicator = true;
    });

    _showVerdictSheet(result, isSubmit: isSubmit);
  }

  void _showVerdictSheet(ExecutionResult result, {required bool isSubmit}) {
    final nextProblem = result.isAccepted ? _nextProblem : null;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        final isDark = AppTheme.isDark(sheetContext);
        final Color statusColor = result.isAccepted
            ? (isDark ? Colors.green.shade300 : Colors.green.shade700)
            : (isDark ? Colors.red.shade300 : Colors.red.shade700);
        final Color bannerBg = result.isAccepted
            ? (isDark
                ? Colors.green.shade900.withValues(alpha: 0.3)
                : Colors.green.shade50)
            : (isDark
                ? Colors.red.shade900.withValues(alpha: 0.3)
                : Colors.red.shade50);

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.borderColor(sheetContext),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(
                      result.isAccepted
                          ? Icons.check_circle_rounded
                          : Icons.cancel_rounded,
                      color: statusColor,
                      size: 28,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${isSubmit ? "Submission" : "Sample Run"}: ${result.verdict}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: statusColor,
                            ),
                          ),
                          Text(
                            '${result.passedCount}/${result.caseResults.length} test cases passed • ${result.runtimeMs} ms',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary(sheetContext),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: bannerBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    result.summaryMessage,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textPrimary(sheetContext),
                    ),
                  ),
                ),
                if (result.caseResults.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 260),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: result.caseResults.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (ctx, index) {
                        final item = result.caseResults[index];
                        final hidden = item.testCase.isHidden;
                        final caseColor = item.passed
                            ? (isDark
                                ? Colors.green.shade300
                                : Colors.green.shade700)
                            : (isDark
                                ? Colors.red.shade300
                                : Colors.red.shade700);
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.bgColor(ctx),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: caseColor.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    hidden
                                        ? 'Hidden Case #${index + 1}'
                                        : 'Case #${index + 1}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: AppTheme.textPrimary(ctx),
                                    ),
                                  ),
                                  Text(
                                    item.passed ? 'PASS' : 'FAIL',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: caseColor,
                                    ),
                                  ),
                                ],
                              ),
                              if (!hidden) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Input: ${item.testCase.input.replaceAll('\n', ' | ')}',
                                  style: TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 12,
                                    color: AppTheme.textPrimary(ctx),
                                  ),
                                ),
                                Text(
                                  'Expected: ${item.testCase.expectedOutput}',
                                  style: TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 12,
                                    color: AppTheme.textPrimary(ctx),
                                  ),
                                ),
                                Text(
                                  'Actual:   ${item.actualOutput}',
                                  style: TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 12,
                                    color: caseColor,
                                  ),
                                ),
                              ],
                              if (item.errorMessage != null &&
                                  item.errorMessage!.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  item.errorMessage!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark
                                        ? Colors.red.shade200
                                        : Colors.red.shade800,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          side: BorderSide(color: AppTheme.accent(sheetContext)),
                          foregroundColor: AppTheme.accent(sheetContext),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(result.isAccepted ? 'Close' : 'Keep Editing'),
                      ),
                    ),
                    if (nextProblem != null) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            if (!mounted) return;
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ProblemWorkspaceScreen(
                                  problem: nextProblem,
                                  progressProvider: widget.progressProvider,
                                  allProblems: widget.allProblems,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                          label: const Text('Next Challenge'),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _difficultyColor(ProblemDifficulty difficulty, bool isDark) {
    switch (difficulty) {
      case ProblemDifficulty.easy:
        return isDark ? Colors.green.shade300 : Colors.green.shade700;
      case ProblemDifficulty.medium:
        return isDark ? Colors.orange.shade300 : Colors.orange.shade800;
      case ProblemDifficulty.hard:
        return isDark ? Colors.red.shade300 : Colors.red.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.problem.title),
          actions: [
            ListenableBuilder(
              listenable: widget.progressProvider,
              builder: (context, _) {
                final saved = widget.progressProvider
                    .isProblemBookmarked(widget.problem.id);
                return IconButton(
                  tooltip: saved ? 'Remove bookmark' : 'Bookmark problem',
                  icon: Icon(
                    saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: saved ? AppTheme.accent(context) : null,
                  ),
                  onPressed: () => widget.progressProvider
                      .toggleProblemBookmark(widget.problem.id),
                );
              },
            ),
          ],
          bottom: const TabBar(
            indicatorWeight: 3,
            tabs: [
              Tab(text: 'Description'),
              Tab(text: 'Code'),
              Tab(text: 'Editorial'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildDescriptionTab(context),
            _buildCodeTab(context),
            _buildEditorialTab(context),
          ],
        ),
      ),
    );
  }

  Widget _buildDescriptionTab(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final accent = AppTheme.accent(context);
    final softAccent = AppTheme.softAccent(context);
    final textPrimary = AppTheme.textPrimary(context);
    final textSecondary = AppTheme.textSecondary(context);
    final problem = widget.problem;
    final diffColor = _difficultyColor(problem.difficulty, isDark);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: diffColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  problem.difficulty.label.toUpperCase(),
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
                  color: softAccent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  problem.topicTitle,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            problem.statement,
            style: TextStyle(fontSize: 15, height: 1.55, color: textPrimary),
          ),
          const SizedBox(height: 22),
          Text(
            'Examples',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ...List.generate(problem.examples.length, (index) {
            final ex = problem.examples[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.cardColor(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderColor(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Example ${index + 1}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Input:  ${ex.input}',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12.5,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Output: ${ex.output}',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                      ),
                    ),
                    if (ex.explanation.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        ex.explanation,
                        style: TextStyle(fontSize: 12.5, color: textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
          Text(
            'Constraints',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          ...problem.constraints.map(
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '• ',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      c,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12.5,
                        color: textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Progressive Hints',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: textPrimary,
                ),
              ),
              if (_revealedHintsCount < problem.hints.length)
                TextButton.icon(
                  onPressed: () => setState(() => _revealedHintsCount++),
                  icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
                  label: Text(
                    'Reveal Hint ${_revealedHintsCount + 1}/${problem.hints.length}',
                  ),
                ),
            ],
          ),
          if (_revealedHintsCount == 0)
            Text(
              'Stuck? Reveal one hint at a time before checking the editorial.',
              style: TextStyle(fontSize: 13, color: textSecondary),
            ),
          ...List.generate(_revealedHintsCount, (index) {
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: softAccent.withValues(alpha: isDark ? 0.85 : 0.55),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Hint ${index + 1}: ${problem.hints[index]}',
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color: textPrimary,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildCodeTab(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final accent = AppTheme.accent(context);
    final textPrimary = AppTheme.textPrimary(context);
    final cardBg = AppTheme.cardColor(context);
    final savedColor = isDark ? Colors.green.shade300 : Colors.green.shade700;

    return Column(
      children: [
        // Top editor bar: language dropdown + saved badge + last verdict + reset
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: cardBg,
            border: Border(
              bottom: BorderSide(color: AppTheme.borderColor(context)),
            ),
          ),
          child: Row(
            children: [
              DropdownButtonHideUnderline(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.bgColor(context),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.borderColor(context)),
                  ),
                  child: DropdownButton<String>(
                    value: _selectedLanguage,
                    dropdownColor: cardBg,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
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
                      if (val != null) _changeLanguage(val);
                    },
                  ),
                ),
              ),
              if (_draftSavedIndicator) ...[
                const SizedBox(width: 8),
                Icon(Icons.cloud_done_outlined, size: 15, color: savedColor),
                const SizedBox(width: 3),
                Text(
                  'Saved',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: savedColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const Spacer(),
              if (_lastResult != null)
                TextButton(
                  onPressed: () =>
                      _showVerdictSheet(_lastResult!, isSubmit: _lastWasSubmit),
                  child: Text(
                    _lastResult!.verdict,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                      color: _lastResult!.isAccepted
                          ? savedColor
                          : (isDark ? Colors.red.shade300 : Colors.red.shade700),
                    ),
                  ),
                ),
              TextButton.icon(
                onPressed: _resetStarterCode,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reset'),
              ),
            ],
          ),
        ),

        // Dark monospace code editor (stays dark in both Light & Dark themes)
        Expanded(
          child: Container(
            width: double.infinity,
            color: const Color(0xFF1E1B2E),
            padding: const EdgeInsets.all(14),
            child: TextField(
              controller: _codeController,
              maxLines: null,
              expands: true,
              keyboardType: TextInputType.multiline,
              autocorrect: false,
              enableSuggestions: false,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 13.5,
                height: 1.5,
                color: Color(0xFFE9E4FF),
              ),
              decoration: const InputDecoration(
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: '# Write your solution here...',
                hintStyle: TextStyle(color: Colors.white38),
              ),
            ),
          ),
        ),

        // Quick-symbol toolbar for Python & C++
        Container(
          height: 44,
          color: const Color(0xFF2B2740),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            itemCount: _quickSymbols.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final sym = _quickSymbols[index];
              return InkWell(
                onTap: () => _insertSymbol(sym),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFF3E385B),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    sym == '  ' ? 'Tab' : sym,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        // Sticky Run & Submit Action Bar
        Container(
          decoration: BoxDecoration(
            color: cardBg,
            border: Border(
              top: BorderSide(color: AppTheme.borderColor(context)),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isExecuting
                          ? null
                          : () => _runExecution(isSubmit: false),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Run'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        side: BorderSide(color: accent),
                        foregroundColor: accent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _isExecuting
                          ? null
                          : () => _runExecution(isSubmit: true),
                      icon: _isExecuting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.cloud_upload_outlined),
                      label: Text(_isExecuting ? 'Evaluating...' : 'Submit'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEditorialTab(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final accent = AppTheme.accent(context);
    final softAccent = AppTheme.softAccent(context);
    final textPrimary = AppTheme.textPrimary(context);
    final textSecondary = AppTheme.textSecondary(context);

    final editorial = widget.problem.editorial;
    final activeLabel = _languageLabels[_editorialLanguage] ?? _editorialLanguage;
    final solutionCode = editorial.solutionFor(_editorialLanguage);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Optimal Approach',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            editorial.approach,
            style: TextStyle(fontSize: 14.5, height: 1.55, color: textPrimary),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: softAccent.withValues(alpha: isDark ? 0.85 : 0.6),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    Text(
                      'Time Complexity',
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      editorial.timeComplexity,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                    ),
                  ],
                ),
                Column(
                  children: [
                    Text(
                      'Space Complexity',
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      editorial.spaceComplexity,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Reference Solution ($activeLabel)',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'python', label: Text('Python')),
                  ButtonSegment(value: 'cpp', label: Text('C++')),
                ],
                selected: {_editorialLanguage},
                showSelectedIcon: false,
                onSelectionChanged: (selection) {
                  setState(() => _editorialLanguage = selection.first);
                },
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _copyEditorialCode(solutionCode),
                icon: const Icon(Icons.copy_rounded, size: 17),
                label: const Text('Copy'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1B2E),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.darkBorder),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SelectableText(
                solutionCode,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12.5,
                  height: 1.5,
                  color: Color(0xFFE9E4FF),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}