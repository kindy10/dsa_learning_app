import 'dart:async';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Immutable snapshot representing a single step in a BFS or DFS traversal.
class _GraphStep {
  final String? currentNode;
  final Set<String> visited;
  final List<String> frontier; // Queue for BFS, Stack for DFS
  final List<String> visitOrder;
  final String explanation;

  const _GraphStep({
    required this.currentNode,
    required this.visited,
    required this.frontier,
    required this.visitOrder,
    required this.explanation,
  });
}

/// GraphVisualizerScreen demonstrates Breadth-First Search (BFS) and
/// Depth-First Search (DFS) on a 6-node undirected graph.
class GraphVisualizerScreen extends StatefulWidget {
  const GraphVisualizerScreen({super.key});

  @override
  State<GraphVisualizerScreen> createState() => _GraphVisualizerScreenState();
}

class _GraphVisualizerScreenState extends State<GraphVisualizerScreen> {
  // Normalized (0.0 to 1.0) coordinates so the graph scales cleanly on any screen
  static const Map<String, Offset> _nodePositions = {
    'A': Offset(0.50, 0.14),
    'B': Offset(0.22, 0.42),
    'C': Offset(0.78, 0.42),
    'D': Offset(0.16, 0.80),
    'E': Offset(0.50, 0.72),
    'F': Offset(0.84, 0.80),
  };

  // Undirected adjacency list
  static const Map<String, List<String>> _adjacencyList = {
    'A': ['B', 'C'],
    'B': ['A', 'D', 'E'],
    'C': ['A', 'E', 'F'],
    'D': ['B'],
    'E': ['B', 'C', 'F'],
    'F': ['C', 'E'],
  };

  // Unique edges for painting connecting lines
  static const List<(String, String)> _edges = [
    ('A', 'B'),
    ('A', 'C'),
    ('B', 'D'),
    ('B', 'E'),
    ('C', 'E'),
    ('C', 'F'),
    ('E', 'F'),
  ];

  bool _isBfs = true; // true = BFS (Queue), false = DFS (Stack)
  late List<_GraphStep> _steps;
  int _currentStepIndex = 0;
  bool _isPlaying = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _steps = _generateSteps(isBfs: _isBfs);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Precomputes every step of BFS or DFS starting from node 'A'.
  List<_GraphStep> _generateSteps({required bool isBfs}) {
    final List<_GraphStep> steps = [];
    final Set<String> visited = {};
    final List<String> visitOrder = [];

    if (isBfs) {
      // BFS uses a FIFO Queue
      final List<String> queue = ['A'];
      visited.add('A');

      steps.add(
        _GraphStep(
          currentNode: null,
          visited: Set.from(visited),
          frontier: List.from(queue),
          visitOrder: List.from(visitOrder),
          explanation: 'Start BFS at node A. Enqueue A into the Queue.',
        ),
      );

      while (queue.isNotEmpty) {
        final String current = queue.removeAt(0);
        visitOrder.add(current);

        final List<String> added = [];
        for (final neighbor in _adjacencyList[current]!) {
          if (!visited.contains(neighbor)) {
            visited.add(neighbor);
            queue.add(neighbor);
            added.add(neighbor);
          }
        }

        final String detail = added.isEmpty
            ? 'All neighbors of $current are already visited.'
            : 'Enqueue unvisited neighbors: ${added.join(', ')}.';

        steps.add(
          _GraphStep(
            currentNode: current,
            visited: Set.from(visited),
            frontier: List.from(queue),
            visitOrder: List.from(visitOrder),
            explanation: 'Dequeue $current and visit it. $detail',
          ),
        );
      }

      steps.add(
        _GraphStep(
          currentNode: null,
          visited: Set.from(visited),
          frontier: const [],
          visitOrder: List.from(visitOrder),
          explanation: 'BFS Complete! Order: ${visitOrder.join(' → ')}',
        ),
      );
    } else {
      // DFS uses a LIFO Stack
      final List<String> stack = ['A'];

      steps.add(
        _GraphStep(
          currentNode: null,
          visited: Set.from(visited),
          frontier: List.from(stack),
          visitOrder: List.from(visitOrder),
          explanation: 'Start DFS at node A. Push A onto the Stack.',
        ),
      );

      while (stack.isNotEmpty) {
        final String current = stack.removeLast();
        if (visited.contains(current)) continue;

        visited.add(current);
        visitOrder.add(current);

        // Push neighbors in reverse so alphabetical neighbors pop first
        final List<String> added = [];
        for (final neighbor in _adjacencyList[current]!.reversed) {
          if (!visited.contains(neighbor)) {
            stack.add(neighbor);
            added.add(neighbor);
          }
        }

        final String detail = added.isEmpty
            ? 'No unvisited neighbors to push.'
            : 'Push neighbors onto Stack: ${added.join(', ')}.';

        steps.add(
          _GraphStep(
            currentNode: current,
            visited: Set.from(visited),
            frontier: List.from(stack),
            visitOrder: List.from(visitOrder),
            explanation: 'Pop $current and visit it. $detail',
          ),
        );
      }

      steps.add(
        _GraphStep(
          currentNode: null,
          visited: Set.from(visited),
          frontier: const [],
          visitOrder: List.from(visitOrder),
          explanation: 'DFS Complete! Order: ${visitOrder.join(' → ')}',
        ),
      );
    }

    return steps;
  }

  /// Switches between BFS and DFS and resets the playback to Step 0.
  void _selectAlgorithm(bool isBfs) {
    if (_isBfs == isBfs) return;
    _pause();
    setState(() {
      _isBfs = isBfs;
      _steps = _generateSteps(isBfs: _isBfs);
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
      _timer = Timer.periodic(const Duration(milliseconds: 1000), (timer) {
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
    final _GraphStep step = _steps[_currentStepIndex];

    return Scaffold(
      appBar: AppBar(title: const Text('Algorithm Visualization')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Algorithm Mode Toggle (BFS vs DFS)
              Row(
                children: [
                  Expanded(
                    child: _buildModeChip(
                      label: 'BFS (Queue)',
                      selected: _isBfs,
                      onTap: () => _selectAlgorithm(true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildModeChip(
                      label: 'DFS (Stack)',
                      selected: !_isBfs,
                      onTap: () => _selectAlgorithm(false),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // 2. Interactive Graph Canvas
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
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
                      const SizedBox(height: 8),

                      // Graph Nodes & Edges
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final Map<String, Offset> pixelCoords = {
                              for (final entry in _nodePositions.entries)
                                entry.key: Offset(
                                  entry.value.dx * constraints.maxWidth,
                                  entry.value.dy * constraints.maxHeight,
                                ),
                            };

                            return Stack(
                              children: [
                                CustomPaint(
                                  size: Size(
                                    constraints.maxWidth,
                                    constraints.maxHeight,
                                  ),
                                  painter: _GraphEdgePainter(
                                    coords: pixelCoords,
                                    edges: _edges,
                                    visited: step.visited,
                                  ),
                                ),
                                ...pixelCoords.entries.map((entry) {
                                  final String id = entry.key;
                                  final Offset pos = entry.value;
                                  final bool isCurrent = step.currentNode == id;
                                  final bool isVisited =
                                      step.visitOrder.contains(id);
                                  final bool inFrontier =
                                      step.frontier.contains(id);

                                  Color bgColor = Colors.white;
                                  Color textColor = AppTheme.textDark;
                                  Color borderColor = Colors.grey.shade400;

                                  if (isCurrent) {
                                    bgColor = AppTheme.primaryPurple;
                                    textColor = Colors.white;
                                    borderColor = AppTheme.primaryPurple;
                                  } else if (isVisited) {
                                    bgColor = AppTheme.softPurple;
                                    textColor = AppTheme.primaryPurple;
                                    borderColor = AppTheme.primaryPurple;
                                  } else if (inFrontier) {
                                    bgColor = Colors.amber.shade50;
                                    textColor = Colors.amber.shade900;
                                    borderColor = Colors.amber.shade700;
                                  }

                                  return Positioned(
                                    left: pos.dx - 22,
                                    top: pos.dy - 22,
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 250),
                                      width: 44,
                                      height: 44,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: bgColor,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: borderColor,
                                          width: isCurrent ? 2.5 : 1.8,
                                        ),
                                      ),
                                      child: Text(
                                        id,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: textColor,
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Live Frontier (Queue / Stack) & Visit Order Readout
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.backgroundLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_isBfs ? 'Queue' : 'Stack'}: [ ${step.frontier.join(', ')} ]',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primaryPurple,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Visited: ${step.visitOrder.isEmpty ? 'None' : step.visitOrder.join(' → ')}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textDark,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              step.explanation,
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
                          'O(V + E)',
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
                          'O(V)',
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

  Widget _buildModeChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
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
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppTheme.textDark,
          ),
        ),
      ),
    );
  }
}

/// Paints undirected graph edges, highlighting edges between visited nodes.
class _GraphEdgePainter extends CustomPainter {
  final Map<String, Offset> coords;
  final List<(String, String)> edges;
  final Set<String> visited;

  _GraphEdgePainter({
    required this.coords,
    required this.edges,
    required this.visited,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final defaultPaint = Paint()
      ..color = Colors.grey.shade300
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final activePaint = Paint()
      ..color = AppTheme.primaryPurple.withValues(alpha: 0.45)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    for (final (u, v) in edges) {
      final p1 = coords[u];
      final p2 = coords[v];
      if (p1 != null && p2 != null) {
        final bool bothVisited = visited.contains(u) && visited.contains(v);
        canvas.drawLine(p1, p2, bothVisited ? activePaint : defaultPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GraphEdgePainter oldDelegate) => true;
}