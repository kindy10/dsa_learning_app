import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/coding_problem.dart';
import '../providers/progress_provider.dart';
import '../repositories/code_runner_repository.dart';

/// ProblemWorkspaceScreen provides a  3-tab coding environment:
/// 1. Description (prompt, examples, constraints, progressive hints)
/// 2. Code (language switcher, dark monospace editor, quick-symbol toolbar, Run/Submit)
/// 3. Editorial (optimal approach, Big-O complexity, reference solution)
class ProblemWorkspaceScreen extends StatefulWidget {
  final CodingProblem problem;
  final ProgressProvider progressProvider;

  const ProblemWorkspaceScreen({
    super.key,
    required this.problem,
    required this.progressProvider,
  });

  @override
  State<ProblemWorkspaceScreen> createState() => _ProblemWorkspaceScreenState();
}

class _ProblemWorkspaceScreenState extends State<ProblemWorkspaceScreen> {
  static const List<String> _languages = ['python', 'dart', 'cpp'];
  static const Map<String, String> _languageLabels = {
    'python': 'Python',
    'dart': 'Dart',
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
  ];

  final CodeRunnerRepository _codeRunner = CodeRunnerRepository();
  late final TextEditingController _codeController;
  late String _selectedLanguage;
  int _revealedHintsCount = 0;
  bool _isExecuting = false;
  ExecutionResult? _lastResult;

  @override
  void initState() {
    super.initState();
    final saved = widget.progressProvider.submissions[widget.problem.id];
    _selectedLanguage = saved?.language ?? 'python';
    if (!_languages.contains(_selectedLanguage)) {
      _selectedLanguage = 'python';
    }

    final initialCode = (saved != null && saved.lastCode.trim().isNotEmpty)
        ? saved.lastCode
        : (widget.problem.starterCode[_selectedLanguage] ?? '');

    _codeController = TextEditingController(text: initialCode);
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _changeLanguage(String newLang) {
    if (newLang == _selectedLanguage) return;
    setState(() {
      _selectedLanguage = newLang;
      _codeController.text = widget.problem.starterCode[newLang] ?? '';
      _lastResult = null;
    });
  }

  void _resetStarterCode() {
    setState(() {
      _codeController.text =
          widget.problem.starterCode[_selectedLanguage] ?? '';
      _lastResult = null;
    });
  }

  /// Inserts a symbol at the current cursor position in the code editor.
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

  /// Executes code against visible sample cases (Run) or all cases (Submit).
  Future<void> _runExecution({required bool isSubmit}) async {
    if (_isExecuting) return;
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
    }

    if (!mounted) return;
    setState(() {
      _isExecuting = false;
      _lastResult = result;
    });

    _showVerdictSheet(result, isSubmit: isSubmit);
  }

  void _showVerdictSheet(ExecutionResult result, {required bool isSubmit}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final Color statusColor =
            result.isAccepted ? Colors.green.shade700 : Colors.red.shade700;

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
                      color: Colors.grey.shade300,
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
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textGrey,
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
                    color: result.isAccepted
                        ? Colors.green.shade50
                        : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    result.summaryMessage,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textDark,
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
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final item = result.caseResults[index];
                        final hidden = item.testCase.isHidden;
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.backgroundLight,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: item.passed
                                  ? Colors.green.shade200
                                  : Colors.red.shade200,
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
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    item.passed ? 'PASS' : 'FAIL',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: item.passed
                                          ? Colors.green.shade700
                                          : Colors.red.shade700,
                                    ),
                                  ),
                                ],
                              ),
                              if (!hidden) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Input: ${item.testCase.input.replaceAll('\n', ' | ')}',
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  'Expected: ${item.testCase.expectedOutput}',
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  'Actual:   ${item.actualOutput}',
                                  style: TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 12,
                                    color: item.passed
                                        ? Colors.green.shade800
                                        : Colors.red.shade800,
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
                                    color: Colors.red.shade800,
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
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _difficultyColor(ProblemDifficulty difficulty) {
    switch (difficulty) {
      case ProblemDifficulty.easy:
        return Colors.green.shade700;
      case ProblemDifficulty.medium:
        return Colors.orange.shade800;
      case ProblemDifficulty.hard:
        return Colors.red.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.problem.title),
          bottom: const TabBar(
            labelColor: AppTheme.primaryPurple,
            unselectedLabelColor: AppTheme.textGrey,
            indicatorColor: AppTheme.primaryPurple,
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
            _buildDescriptionTab(),
            _buildCodeTab(),
            _buildEditorialTab(),
          ],
        ),
      ),
    );
  }

  /// Tab 1: Problem statement, examples, constraints, and progressive hints.
  Widget _buildDescriptionTab() {
    final problem = widget.problem;
    final diffColor = _difficultyColor(problem.difficulty);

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
                  color: diffColor.withValues(alpha: 0.12),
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
                  color: AppTheme.softPurple,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  problem.topicTitle,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryPurple,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            problem.statement,
            style: const TextStyle(
              fontSize: 15,
              height: 1.55,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Examples',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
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
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Example ${index + 1}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryPurple,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Input:  ${ex.input}',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12.5,
                        color: AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Output: ${ex.output}',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    if (ex.explanation.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        ex.explanation,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.textGrey,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
          const Text(
            'Constraints',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 8),
          ...problem.constraints.map(
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• ', style: TextStyle(fontWeight: FontWeight.bold)),
                  Expanded(
                    child: Text(
                      c,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12.5,
                        color: AppTheme.textDark,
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
              const Text(
                'Progressive Hints',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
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
            const Text(
              'Stuck? Reveal one hint at a time before checking the editorial.',
              style: TextStyle(fontSize: 13, color: AppTheme.textGrey),
            ),
          ...List.generate(_revealedHintsCount, (index) {
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.softPurple.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Hint ${index + 1}: ${problem.hints[index]}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  /// Tab 2: Code editor with language switcher, quick-symbol bar, and Run/Submit.
  Widget _buildCodeTab() {
    return Column(
      children: [
        // Top editor bar: language dropdown + reset template
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: Colors.white,
          child: Row(
            children: [
              DropdownButtonHideUnderline(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.backgroundLight,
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
                      if (val != null) _changeLanguage(val);
                    },
                  ),
                ),
              ),
              const Spacer(),
              if (_lastResult != null)
                TextButton(
                  onPressed: () =>
                      _showVerdictSheet(_lastResult!, isSubmit: true),
                  child: Text(
                    _lastResult!.verdict,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _lastResult!.isAccepted
                          ? Colors.green.shade700
                          : Colors.red.shade700,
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

        // Dark monospace code editor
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
                border: InputBorder.none,
                hintText: '// Write your solution here...',
                hintStyle: TextStyle(color: Colors.white38),
              ),
            ),
          ),
        ),

        // Quick-symbol toolbar for faster mobile coding
        Container(
          height: 44,
          color: const Color(0xFF2B2740),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            itemCount: _quickSymbols.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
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
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            color: Colors.white,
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
                      side: const BorderSide(color: AppTheme.primaryPurple),
                      foregroundColor: AppTheme.primaryPurple,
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
      ],
    );
  }

  /// Tab 3: Optimal pattern breakdown, Big-O complexity, and reference code.
  Widget _buildEditorialTab() {
    final editorial = widget.problem.editorial;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Optimal Approach',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            editorial.approach,
            style: const TextStyle(
              fontSize: 14.5,
              height: 1.55,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.softPurple.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    const Text(
                      'Time Complexity',
                      style: TextStyle(fontSize: 12, color: AppTheme.textGrey),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      editorial.timeComplexity,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryPurple,
                      ),
                    ),
                  ],
                ),
                Column(
                  children: [
                    const Text(
                      'Space Complexity',
                      style: TextStyle(fontSize: 12, color: AppTheme.textGrey),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      editorial.spaceComplexity,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryPurple,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Reference Solution (Python)',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppTheme.textDark,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1B2E),
              borderRadius: BorderRadius.circular(14),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SelectableText(
                editorial.solutionCode,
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