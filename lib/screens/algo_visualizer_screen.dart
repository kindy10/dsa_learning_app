import 'dart:async';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

enum _SortAlgorithm { bubble, selection, insertion }

/// Immutable snapshot of a single step in a sorting algorithm.
class _SortStep {
  final List<int> values;
  final Set<int> comparingIndices;
  final Set<int> sortedIndices;
  final String explanation;

  const _SortStep({
    required this.values,
    required this.comparingIndices,
    required this.sortedIndices,
    required this.explanation,
  });
}

/// AlgoVisualizerScreen demonstrates Bubble Sort, Selection Sort, and
/// Insertion Sort on the same dataset with Play/Pause and Step Back/Forward.
class AlgoVisualizerScreen extends StatefulWidget {
  const AlgoVisualizerScreen({super.key});

  @override
  State<AlgoVisualizerScreen> createState() => _AlgoVisualizerScreenState();
}

class _AlgoVisualizerScreenState extends State<AlgoVisualizerScreen> {
  static const List<int> _initialArray = [64, 34, 25, 12, 22, 11, 90];

  _SortAlgorithm _selectedAlgo = _SortAlgorithm.bubble;
  late List<_SortStep> _steps;
  int _currentStepIndex = 0;
  bool _isPlaying = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _steps = _generateSteps(_selectedAlgo);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Generates precomputed snapshots for the selected sorting algorithm.
  List<_SortStep> _generateSteps(_SortAlgorithm algo) {
    switch (algo) {
      case _SortAlgorithm.bubble:
        return _generateBubbleSortSteps();
      case _SortAlgorithm.selection:
        return _generateSelectionSortSteps();
      case _SortAlgorithm.insertion:
        return _generateInsertionSortSteps();
    }
  }

  List<_SortStep> _generateBubbleSortSteps() {
    final arr = List<int>.from(_initialArray);
    final steps = <_SortStep>[];
    final sorted = <int>{};

    steps.add(
      _SortStep(
        values: List.from(arr),
        comparingIndices: const {},
        sortedIndices: const {},
        explanation: 'Bubble Sort: repeatedly swap adjacent out-of-order elements.',
      ),
    );

    for (int i = 0; i < arr.length - 1; i++) {
      for (int j = 0; j < arr.length - i - 1; j++) {
        steps.add(
          _SortStep(
            values: List.from(arr),
            comparingIndices: {j, j + 1},
            sortedIndices: Set.from(sorted),
            explanation: 'Compare ${arr[j]} and ${arr[j + 1]}.',
          ),
        );

        if (arr[j] > arr[j + 1]) {
          final temp = arr[j];
          arr[j] = arr[j + 1];
          arr[j + 1] = temp;

          steps.add(
            _SortStep(
              values: List.from(arr),
              comparingIndices: {j, j + 1},
              sortedIndices: Set.from(sorted),
              explanation: 'Swapped ${arr[j + 1]} and ${arr[j]}.',
            ),
          );
        }
      }
      sorted.add(arr.length - 1 - i);
    }
    sorted.add(0);

    steps.add(
      _SortStep(
        values: List.from(arr),
        comparingIndices: const {},
        sortedIndices: Set.from(sorted),
        explanation: 'Bubble Sort complete! Array is sorted.',
      ),
    );
    return steps;
  }

  List<_SortStep> _generateSelectionSortSteps() {
    final arr = List<int>.from(_initialArray);
    final steps = <_SortStep>[];
    final sorted = <int>{};

    steps.add(
      _SortStep(
        values: List.from(arr),
        comparingIndices: const {},
        sortedIndices: const {},
        explanation: 'Selection Sort: find the minimum element and place it at the front.',
      ),
    );

    for (int i = 0; i < arr.length - 1; i++) {
      int minIdx = i;
      for (int j = i + 1; j < arr.length; j++) {
        steps.add(
          _SortStep(
            values: List.from(arr),
            comparingIndices: {minIdx, j},
            sortedIndices: Set.from(sorted),
            explanation:
                'Current min is ${arr[minIdx]} (idx $minIdx). Comparing with ${arr[j]}.',
          ),
        );
        if (arr[j] < arr[minIdx]) {
          minIdx = j;
        }
      }

      if (minIdx != i) {
        final temp = arr[i];
        arr[i] = arr[minIdx];
        arr[minIdx] = temp;
        steps.add(
          _SortStep(
            values: List.from(arr),
            comparingIndices: {i, minIdx},
            sortedIndices: Set.from(sorted),
            explanation: 'Placed minimum ${arr[i]} into position [$i].',
          ),
        );
      }
      sorted.add(i);
    }
    sorted.add(arr.length - 1);

    steps.add(
      _SortStep(
        values: List.from(arr),
        comparingIndices: const {},
        sortedIndices: Set.from(sorted),
        explanation: 'Selection Sort complete! Array is sorted.',
      ),
    );
    return steps;
  }

  List<_SortStep> _generateInsertionSortSteps() {
    final arr = List<int>.from(_initialArray);
    final steps = <_SortStep>[];
    final sorted = <int>{0};

    steps.add(
      _SortStep(
        values: List.from(arr),
        comparingIndices: const {},
        sortedIndices: Set.from(sorted),
        explanation: 'Insertion Sort: insert each element into its correct spot on the left.',
      ),
    );

    for (int i = 1; i < arr.length; i++) {
      int j = i;
      while (j > 0 && arr[j - 1] > arr[j]) {
        steps.add(
          _SortStep(
            values: List.from(arr),
            comparingIndices: {j - 1, j},
            sortedIndices: Set.from(sorted),
            explanation: '${arr[j]} < ${arr[j - 1]} → shift ${arr[j - 1]} right.',
          ),
        );
        final temp = arr[j];
        arr[j] = arr[j - 1];
        arr[j - 1] = temp;
        j--;
      }
      sorted.add(i);
      steps.add(
        _SortStep(
          values: List.from(arr),
          comparingIndices: {j},
          sortedIndices: Set.from(sorted),
          explanation: 'Inserted ${arr[j]} into sorted prefix [0..$i].',
        ),
      );
    }

    steps.add(
      _SortStep(
        values: List.from(arr),
        comparingIndices: const {},
        sortedIndices: {for (int i = 0; i < arr.length; i++) i},
        explanation: 'Insertion Sort complete! Array is sorted.',
      ),
    );
    return steps;
  }

  void _selectAlgorithm(_SortAlgorithm algo) {
    if (_selectedAlgo == algo) return;
    _pause();
    setState(() {
      _selectedAlgo = algo;
      _steps = _generateSteps(algo);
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
      _timer = Timer.periodic(const Duration(milliseconds: 550), (timer) {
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

  String get _bestCaseLabel {
    switch (_selectedAlgo) {
      case _SortAlgorithm.bubble:
      case _SortAlgorithm.insertion:
        return 'O(n)';
      case _SortAlgorithm.selection:
        return 'O(n²)';
    }
  }

  @override
  Widget build(BuildContext context) {
    final _SortStep step = _steps[_currentStepIndex];
    final int maxVal = _initialArray.reduce((a, b) => a > b ? a : b);

    return Scaffold(
      appBar: AppBar(title: const Text('Algorithm Visualization')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Algorithm Switcher (Bubble / Selection / Insertion)
              Row(
                children: [
                  Expanded(
                    child: _buildAlgoChip('Bubble', _SortAlgorithm.bubble),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildAlgoChip('Selection', _SortAlgorithm.selection),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildAlgoChip('Insertion', _SortAlgorithm.insertion),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 2. Bar Chart Visualization Canvas
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Step ${_currentStepIndex + 1} of ${_steps.length}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryPurple,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: List.generate(step.values.length, (index) {
                            final int val = step.values[index];
                            final bool isComparing =
                                step.comparingIndices.contains(index);
                            final bool isSorted =
                                step.sortedIndices.contains(index);

                            Color barColor = AppTheme.softPurple;
                            if (isComparing) {
                              barColor = Colors.amber.shade600;
                            } else if (isSorted) {
                              barColor = AppTheme.primaryPurple;
                            }

                            return Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Text(
                                      '$val',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: isComparing
                                            ? Colors.amber.shade900
                                            : AppTheme.textDark,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 220),
                                      height: (val / maxVal) * 160,
                                      decoration: BoxDecoration(
                                        color: barColor,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.backgroundLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          step.explanation,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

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

              const SizedBox(height: 16),

              // 4. Dynamic Complexity Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.softPurple.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildComplexityStat('Best', _bestCaseLabel),
                    _buildComplexityStat('Worst', 'O(n²)'),
                    _buildComplexityStat('Space', 'O(1)'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAlgoChip(String label, _SortAlgorithm algo) {
    final bool selected = _selectedAlgo == algo;
    return InkWell(
      onTap: () => _selectAlgorithm(algo),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryPurple : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppTheme.primaryPurple : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppTheme.textDark,
          ),
        ),
      ),
    );
  }

  Widget _buildComplexityStat(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppTheme.textGrey),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryPurple,
          ),
        ),
      ],
    );
  }
}