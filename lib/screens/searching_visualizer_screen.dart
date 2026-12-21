import 'dart:async';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Immutable snapshot of a single step in Binary Search or Linear Search.
class _SearchStep {
  final int low;
  final int mid;
  final int high;
  final bool found;
  final bool notFound;
  final String explanation;

  const _SearchStep({
    required this.low,
    required this.mid,
    required this.high,
    this.found = false,
    this.notFound = false,
    required this.explanation,
  });
}

/// SearchingVisualizerScreen lets students compare Binary Search O(log n)
/// and Linear Search O(n) on the same sorted array with custom targets
/// and full step-by-step playback controls.
class SearchingVisualizerScreen extends StatefulWidget {
  const SearchingVisualizerScreen({super.key});

  @override
  State<SearchingVisualizerScreen> createState() =>
      _SearchingVisualizerScreenState();
}

class _SearchingVisualizerScreenState extends State<SearchingVisualizerScreen> {
  // Sorted array so both Binary Search and Linear Search can run on the same data
  static const List<int> _sortedArray = [4, 11, 18, 25, 33, 42, 57, 68, 81];

  int _target = 42;
  bool _isBinarySearch = true; // true = Binary Search, false = Linear Search
  late List<_SearchStep> _steps;
  int _currentStepIndex = 0;
  bool _isPlaying = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _steps = _generateStepsForCurrentMode(_target);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Dispatches step generation based on the active search mode.
  List<_SearchStep> _generateStepsForCurrentMode(int target) {
    return _isBinarySearch
        ? _generateBinarySteps(target)
        : _generateLinearSteps(target);
  }

  /// Precomputes every Binary Search step for the given target.
  List<_SearchStep> _generateBinarySteps(int target) {
    final List<_SearchStep> steps = [];
    int low = 0;
    int high = _sortedArray.length - 1;

    while (low <= high) {
      final int mid = low + (high - low) ~/ 2;
      final int midVal = _sortedArray[mid];

      if (midVal == target) {
        steps.add(
          _SearchStep(
            low: low,
            mid: mid,
            high: high,
            found: true,
            explanation:
                'Found target $target at index [$mid] in ${steps.length + 1} step(s)!',
          ),
        );
        return steps;
      } else if (midVal < target) {
        steps.add(
          _SearchStep(
            low: low,
            mid: mid,
            high: high,
            explanation:
                'arr[$mid] ($midVal) < $target → eliminate left half, move LOW to ${mid + 1}.',
          ),
        );
        low = mid + 1;
      } else {
        steps.add(
          _SearchStep(
            low: low,
            mid: mid,
            high: high,
            explanation:
                'arr[$mid] ($midVal) > $target → eliminate right half, move HIGH to ${mid - 1}.',
          ),
        );
        high = mid - 1;
      }
    }

    steps.add(
      _SearchStep(
        low: low,
        mid: -1,
        high: high,
        notFound: true,
        explanation:
            'Search range is empty (LOW > HIGH). Target $target is not in the array.',
      ),
    );
    return steps;
  }

  /// Precomputes every Linear Search step for the given target.
  List<_SearchStep> _generateLinearSteps(int target) {
    final List<_SearchStep> steps = [];

    for (int i = 0; i < _sortedArray.length; i++) {
      if (_sortedArray[i] == target) {
        steps.add(
          _SearchStep(
            low: i,
            mid: i,
            high: _sortedArray.length - 1,
            found: true,
            explanation:
                'Found target $target at index [$i] after ${i + 1} check(s)!',
          ),
        );
        return steps;
      }

      steps.add(
        _SearchStep(
          low: i,
          mid: i,
          high: _sortedArray.length - 1,
          explanation:
              'Check index [$i]: arr[$i] (${_sortedArray[i]}) != $target → move next.',
        ),
      );
    }

    steps.add(
      _SearchStep(
        low: _sortedArray.length,
        mid: -1,
        high: _sortedArray.length - 1,
        notFound: true,
        explanation:
            'Reached end of array. Target $target not found after ${_sortedArray.length} checks.',
      ),
    );
    return steps;
  }

  /// Switches between Binary Search and Linear Search and resets playback.
  void _toggleSearchMode(bool isBinary) {
    if (_isBinarySearch == isBinary) return;
    _pause();
    setState(() {
      _isBinarySearch = isBinary;
      _steps = _generateStepsForCurrentMode(_target);
      _currentStepIndex = 0;
    });
  }

  /// Prompts the user for a custom target integer to search for.
  Future<void> _promptForTarget() async {
    _pause();
    final controller = TextEditingController(text: '$_target');

    final int? newTarget = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Set Search Target'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Enter an integer (e.g. 81 or 30)',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final parsed = int.tryParse(controller.text.trim());
              Navigator.pop(context, parsed);
            },
            child: const Text('Search'),
          ),
        ],
      ),
    );

    if (newTarget != null) {
      setState(() {
        _target = newTarget;
        _steps = _generateStepsForCurrentMode(_target);
        _currentStepIndex = 0;
      });
    }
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
    final _SearchStep step = _steps[_currentStepIndex];

    return Scaffold(
      appBar: AppBar(title: const Text('Algorithm Visualization')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Algorithm Mode Toggle (Binary vs Linear) & Target Selector
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text('Binary')),
                      ButtonSegment(value: false, label: Text('Linear')),
                    ],
                    selected: {_isBinarySearch},
                    showSelectedIcon: false,
                    onSelectionChanged: (selection) =>
                        _toggleSearchMode(selection.first),
                  ),
                  ActionChip(
                    avatar: const Icon(
                      Icons.track_changes_rounded,
                      size: 18,
                      color: AppTheme.primaryPurple,
                    ),
                    label: Text(
                      'Target: $_target',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textDark,
                      ),
                    ),
                    backgroundColor: Colors.white,
                    side: BorderSide(color: Colors.grey.shade300),
                    onPressed: _promptForTarget,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 2. Visualization Canvas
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

                      // Array Cells with active pointer indicators
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                            _sortedArray.length,
                            (index) => _buildCell(index, step),
                          ),
                        ),
                      ),

                      const SizedBox(height: 28),

                      // Step Explanation Banner
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: step.found
                              ? Colors.green.shade50
                              : (step.notFound
                                  ? Colors.red.shade50
                                  : AppTheme.backgroundLight),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          step.explanation,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: step.found
                                ? Colors.green.shade800
                                : (step.notFound
                                    ? Colors.red.shade800
                                    : AppTheme.textDark),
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

              // 4. Dynamic Complexity Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.softPurple.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        const Text(
                          'Time Complexity',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textGrey,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isBinarySearch ? 'O(log n)' : 'O(n)',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryPurple,
                          ),
                        ),
                      ],
                    ),
                    const Column(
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
                          'O(1)',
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

  /// Builds a single array cell with dimmed styling for eliminated elements
  /// and pointer tags (L/M/H for Binary Search, i for Linear Search).
  Widget _buildCell(int index, _SearchStep step) {
    final bool inRange =
        !step.notFound && index >= step.low && index <= step.high;
    final bool isCurrent = index == step.mid;
    final bool isFound = isCurrent && step.found;

    final List<String> pointers = [];
    if (_isBinarySearch) {
      if (!step.notFound && index == step.low) pointers.add('L');
      if (isCurrent) pointers.add('M');
      if (!step.notFound && index == step.high) pointers.add('H');
    } else {
      if (isCurrent) pointers.add('i');
    }

    Color bgColor = Colors.white;
    Color textColor = AppTheme.textDark;
    Color borderColor = Colors.grey.shade300;

    if (isFound) {
      bgColor = Colors.green;
      textColor = Colors.white;
      borderColor = Colors.green;
    } else if (isCurrent) {
      bgColor = AppTheme.primaryPurple;
      textColor = Colors.white;
      borderColor = AppTheme.primaryPurple;
    } else if (inRange) {
      bgColor = AppTheme.softPurple.withValues(alpha: 0.5);
      borderColor = AppTheme.primaryPurple;
    } else {
      bgColor = Colors.grey.shade100;
      textColor = Colors.grey.shade400;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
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
                width: isCurrent ? 2 : 1.5,
              ),
            ),
            child: Text(
              '${_sortedArray[index]}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '[$index]',
            style: TextStyle(
              fontSize: 11,
              color: inRange ? AppTheme.textGrey : Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 18,
            child: pointers.isNotEmpty
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: isFound
                          ? Colors.green.shade100
                          : AppTheme.softPurple,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      pointers.join('/'),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isFound
                            ? Colors.green.shade800
                            : AppTheme.primaryPurple,
                      ),
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}