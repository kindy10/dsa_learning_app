import 'dart:async';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Immutable snapshot of a single step in Bottom-Up Fibonacci Dynamic Programming.
class _DpStep {
  final List<int?> table; // null = not computed yet
  final int activeIndex;  // cell currently being filled
  final List<int> sourceIndices; // subproblem cells used (i-1 and i-2)
  final String explanation;

  const _DpStep({
    required this.table,
    required this.activeIndex,
    required this.sourceIndices,
    required this.explanation,
  });
}

/// DpVisualizerScreen demonstrates Dynamic Programming (Bottom-Up Tabulation)
/// by filling a 1D DP table for Fibonacci numbers F(0)..F(n) in O(n) time.
class DpVisualizerScreen extends StatefulWidget {
  const DpVisualizerScreen({super.key});

  @override
  State<DpVisualizerScreen> createState() => _DpVisualizerScreenState();
}

class _DpVisualizerScreenState extends State<DpVisualizerScreen> {
  int _targetN = 7; // Default: compute Fibonacci(7)
  late List<_DpStep> _steps;
  int _currentStepIndex = 0;
  bool _isPlaying = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _steps = _generateSteps(_targetN);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Precomputes every tabulation step for Fibonacci(0..n).
  List<_DpStep> _generateSteps(int n) {
    final List<_DpStep> steps = [];
    final List<int?> dp = List<int?>.filled(n + 1, null);

    // Step 0: Base case dp[0] = 0
    dp[0] = 0;
    steps.add(
      _DpStep(
        table: List.from(dp),
        activeIndex: 0,
        sourceIndices: const [],
        explanation: 'Base case: dp[0] = 0.',
      ),
    );

    // Step 1: Base case dp[1] = 1
    if (n >= 1) {
      dp[1] = 1;
      steps.add(
        _DpStep(
          table: List.from(dp),
          activeIndex: 1,
          sourceIndices: const [],
          explanation: 'Base case: dp[1] = 1.',
        ),
      );
    }

    // Fill remaining cells using stored subproblems: dp[i] = dp[i-1] + dp[i-2]
    for (int i = 2; i <= n; i++) {
      final int prev1 = dp[i - 1]!;
      final int prev2 = dp[i - 2]!;
      dp[i] = prev1 + prev2;

      steps.add(
        _DpStep(
          table: List.from(dp),
          activeIndex: i,
          sourceIndices: [i - 2, i - 1],
          explanation:
              'dp[$i] = dp[${i - 1}] ($prev1) + dp[${i - 2}] ($prev2) = ${dp[i]}',
        ),
      );
    }

    return steps;
  }

  /// Lets the user choose N (between 3 and 10) to see how the DP table scales.
  void _selectTargetN(int newN) {
    if (_targetN == newN) return;
    _pause();
    setState(() {
      _targetN = newN;
      _steps = _generateSteps(_targetN);
      _currentStepIndex = 0;
    });
  }

  void _togglePlayPause() {
    if (_isPlaying) {
      _pause();
    } else {
      if (_currentStepIndex >= _steps.length - 1) {
        setState(() => _currentStepIndex = 0);
      }
      setState(() => _isPlaying = true);
      _timer = Timer.periodic(const Duration(milliseconds: 950), (timer) {
        if (_currentStepIndex < _steps.length - 1) {
          setState(() => _currentStepIndex++);
        } else {
          _pause();
        }
      });
    }
  }

  void _pause() {
    _timer?.cancel();
    if (_isPlaying) {
      setState(() => _isPlaying = false);
    }
  }

  void _stepForward() {
    _pause();
    if (_currentStepIndex < _steps.length - 1) {
      setState(() => _currentStepIndex++);
    }
  }

  void _stepBackward() {
    _pause();
    if (_currentStepIndex > 0) {
      setState(() => _currentStepIndex--);
    }
  }

  void _reset() {
    _pause();
    setState(() => _currentStepIndex = 0);
  }

  @override
  Widget build(BuildContext context) {
    final _DpStep step = _steps[_currentStepIndex];
    final bool isFinished = _currentStepIndex == _steps.length - 1;

    return Scaffold(
      appBar: AppBar(title: const Text('Algorithm Visualization')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Algorithm Pill & N Selector
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.softPurple,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'DP: Fibonacci',
                      style: TextStyle(
                        color: AppTheme.primaryPurple,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  DropdownButtonHideUnderline(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: DropdownButton<int>(
                        value: _targetN,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textDark,
                        ),
                        items: [5, 6, 7, 8, 9, 10]
                            .map(
                              (n) => DropdownMenuItem(
                                value: n,
                                child: Text('n = $n'),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) _selectTargetN(val);
                        },
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 2. DP Table Visualization Canvas
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Step ${_currentStepIndex + 1} of ${_steps.length}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryPurple,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // DP Table Cells (wrapped cleanly so all values stay visible)
                      Wrap(
                        spacing: 8,
                        runSpacing: 14,
                        alignment: WrapAlignment.center,
                        children: List.generate(
                          step.table.length,
                          (index) => _buildDpCell(index, step),
                        ),
                      ),

                      const SizedBox(height: 26),

                      // Legend for Subproblems vs Active Cell
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildLegendDot(
                            color: Colors.amber.shade600,
                            label: 'Subproblems',
                          ),
                          const SizedBox(width: 16),
                          _buildLegendDot(
                            color: AppTheme.primaryPurple,
                            label: 'Current dp[i]',
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      // Step Explanation Banner
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isFinished
                              ? Colors.green.shade50
                              : AppTheme.backgroundLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isFinished
                              ? '${step.explanation}\nResult: F($_targetN) = ${step.table[_targetN]}'
                              : step.explanation,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isFinished
                                ? Colors.green.shade800
                                : AppTheme.textDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // 3. Playback Controls (Back, Play/Pause, Next, Reset)
              Row(
                children: [
                  IconButton.outlined(
                    onPressed: _currentStepIndex > 0 ? _stepBackward : null,
                    icon: const Icon(Icons.skip_previous_rounded),
                    tooltip: 'Previous Step',
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _togglePlayPause,
                      icon: Icon(
                        _isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      label: Text(_isPlaying ? 'Pause' : 'Play'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    onPressed: _currentStepIndex < _steps.length - 1
                        ? _stepForward
                        : null,
                    icon: const Icon(Icons.skip_next_rounded),
                    tooltip: 'Next Step',
                  ),
                  const SizedBox(width: 4),
                  IconButton.outlined(
                    onPressed: _reset,
                    icon: const Icon(Icons.refresh_rounded),
                    tooltip: 'Reset',
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // 4. Complexity Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.softPurple.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        Text(
                          'Time Complexity',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textGrey,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'O(n)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryPurple,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        Text(
                          'Space Complexity',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textGrey,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'O(n)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryPurple,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Renders a single DP table cell with its index label underneath.
  Widget _buildDpCell(int index, _DpStep step) {
    final int? value = step.table[index];
    final bool isActive = index == step.activeIndex;
    final bool isSource = step.sourceIndices.contains(index);

    Color bgColor = Colors.grey.shade100;
    Color textColor = Colors.grey.shade400;
    Color borderColor = Colors.grey.shade300;

    if (isActive) {
      bgColor = AppTheme.primaryPurple;
      textColor = Colors.white;
      borderColor = AppTheme.primaryPurple;
    } else if (isSource) {
      bgColor = Colors.amber.shade50;
      textColor = Colors.amber.shade900;
      borderColor = Colors.amber.shade700;
    } else if (value != null) {
      bgColor = AppTheme.softPurple.withValues(alpha: 0.5);
      textColor = AppTheme.textDark;
      borderColor = AppTheme.primaryPurple.withValues(alpha: 0.5);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: borderColor,
              width: isActive || isSource ? 2 : 1.4,
            ),
          ),
          child: Text(
            value != null ? '$value' : '?',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'dp[$index]',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: isActive ? AppTheme.primaryPurple : AppTheme.textGrey,
          ),
        ),
      ],
    );
  }

  Widget _buildLegendDot({required Color color, required String label}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppTheme.textGrey),
        ),
      ],
    );
  }
}