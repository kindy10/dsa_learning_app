import 'dart:async';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Node model for a Binary Search Tree (BST).
class _BstNode {
  final int value;
  _BstNode? left;
  _BstNode? right;

  _BstNode(this.value);
}

/// Holds the computed canvas position of a node for rendering.
class _PositionedNode {
  final int value;
  final Offset position;
  final Offset? parentPosition;

  const _PositionedNode({
    required this.value,
    required this.position,
    this.parentPosition,
  });
}

/// TreesVisualizerScreen demonstrates a Binary Search Tree (BST) with
/// interactive Insert and animated In-Order, Pre-Order, and Post-Order traversals.
class TreesVisualizerScreen extends StatefulWidget {
  const TreesVisualizerScreen({super.key});

  @override
  State<TreesVisualizerScreen> createState() => _TreesVisualizerScreenState();
}

class _TreesVisualizerScreenState extends State<TreesVisualizerScreen> {
  // Maximum depth (0-indexed: levels 0..3) so nodes never overlap on mobile screens
  static const int _maxDepth = 3;

  _BstNode? _root;
  int? _highlightedValue;
  List<int> _traversalOrder = [];
  String _statusMessage = 'Insert a node or run a traversal to explore the BST.';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadDefaultTree();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Initializes a balanced sample BST.
  void _loadDefaultTree() {
    _timer?.cancel();
    _root = null;
    for (final val in [40, 20, 60, 10, 30, 50, 70]) {
      _insertValue(_root, val, 0);
    }
    setState(() {
      _highlightedValue = null;
      _traversalOrder = [];
      _statusMessage = 'Loaded default Binary Search Tree.';
    });
  }

  /// Inserts a value into the BST. Returns a status message describing the outcome.
  String _insertValue(_BstNode? node, int value, int depth) {
    if (_root == null) {
      _root = _BstNode(value);
      return 'Inserted $value as the ROOT node.';
    }

    if (value == node!.value) {
      return 'Duplicate: $value already exists in the BST.';
    }

    if (depth >= _maxDepth) {
      return 'Max visual depth ($_maxDepth levels) reached on this branch.';
    }

    if (value < node.value) {
      if (node.left == null) {
        node.left = _BstNode(value);
        return 'Inserted $value to the LEFT of ${node.value} (O(log n) avg).';
      }
      return _insertValue(node.left, value, depth + 1);
    } else {
      if (node.right == null) {
        node.right = _BstNode(value);
        return 'Inserted $value to the RIGHT of ${node.value} (O(log n) avg).';
      }
      return _insertValue(node.right, value, depth + 1);
    }
  }

  /// Prompts the user for an integer to insert into the BST.
  Future<void> _handleInsert() async {
    _timer?.cancel();
    final controller = TextEditingController();

    final int? value = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Insert Node'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Enter an integer (e.g. 25)',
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
            child: const Text('Insert'),
          ),
        ],
      ),
    );

    if (value == null) return;

    final resultMsg = _insertValue(_root, value, 0);
    setState(() {
      _traversalOrder = [];
      _highlightedValue =
          resultMsg.startsWith('Inserted') ? value : null;
      _statusMessage = resultMsg;
    });
  }

  /// Collects nodes in the requested traversal order and animates them step by step.
  void _runTraversal(String type) {
    if (_root == null) return;
    _timer?.cancel();

    final List<int> order = [];
    void inOrder(_BstNode? n) {
      if (n == null) return;
      inOrder(n.left);
      order.add(n.value);
      inOrder(n.right);
    }

    void preOrder(_BstNode? n) {
      if (n == null) return;
      order.add(n.value);
      preOrder(n.left);
      preOrder(n.right);
    }

    void postOrder(_BstNode? n) {
      if (n == null) return;
      postOrder(n.left);
      postOrder(n.right);
      order.add(n.value);
    }

    if (type == 'In-Order') {
      inOrder(_root);
    } else if (type == 'Pre-Order') {
      preOrder(_root);
    } else {
      postOrder(_root);
    }

    int step = 0;
    setState(() {
      _traversalOrder = [];
      _highlightedValue = null;
      _statusMessage = 'Running $type traversal...';
    });

    _timer = Timer.periodic(const Duration(milliseconds: 600), (timer) {
      if (step < order.length) {
        setState(() {
          _highlightedValue = order[step];
          _traversalOrder.add(order[step]);
          _statusMessage = '$type: ${_traversalOrder.join(' → ')}';
        });
        step++;
      } else {
        timer.cancel();
      }
    });
  }

  /// Recursively computes (x, y) coordinates for every node inside the canvas.
  void _layoutNodes(
    _BstNode? node,
    double x,
    double y,
    double horizontalOffset,
    double levelHeight,
    Offset? parentPos,
    List<_PositionedNode> out,
  ) {
    if (node == null) return;
    final currentPos = Offset(x, y);
    out.add(
      _PositionedNode(
        value: node.value,
        position: currentPos,
        parentPosition: parentPos,
      ),
    );

    _layoutNodes(
      node.left,
      x - horizontalOffset,
      y + levelHeight,
      horizontalOffset / 2,
      levelHeight,
      currentPos,
      out,
    );
    _layoutNodes(
      node.right,
      x + horizontalOffset,
      y + levelHeight,
      horizontalOffset / 2,
      levelHeight,
      currentPos,
      out,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Data Structures')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Topic Pill & Reset Button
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
                      'Binary Search Tree',
                      style: TextStyle(
                        color: AppTheme.primaryPurple,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _loadDefaultTree,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Reset'),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // 2. Interactive Tree Canvas
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final List<_PositionedNode> nodes = [];
                            final double levelHeight =
                                (constraints.maxHeight - 56) / 3.2;

                            _layoutNodes(
                              _root,
                              constraints.maxWidth / 2,
                              28,
                              constraints.maxWidth / 4,
                              levelHeight.clamp(54.0, 82.0),
                              null,
                              nodes,
                            );

                            return Stack(
                              children: [
                                // Edges layer
                                CustomPaint(
                                  size: Size(
                                    constraints.maxWidth,
                                    constraints.maxHeight,
                                  ),
                                  painter: _TreeEdgePainter(nodes: nodes),
                                ),
                                // Nodes layer
                                ...nodes.map((n) {
                                  final bool isHighlighted =
                                      n.value == _highlightedValue;
                                  final bool isVisited =
                                      _traversalOrder.contains(n.value);

                                  return Positioned(
                                    left: n.position.dx - 20,
                                    top: n.position.dy - 20,
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 250),
                                      width: 40,
                                      height: 40,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: isHighlighted
                                            ? AppTheme.primaryPurple
                                            : (isVisited
                                                ? AppTheme.softPurple
                                                : Colors.white),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: AppTheme.primaryPurple,
                                          width: isHighlighted ? 2.5 : 1.8,
                                        ),
                                      ),
                                      child: Text(
                                        '${n.value}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: isHighlighted
                                              ? Colors.white
                                              : AppTheme.textDark,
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
                      const SizedBox(height: 8),
                      Text(
                        _statusMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textGrey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // 3. Controls (Insert + 3 Traversal Modes)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _handleInsert,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Insert Node'),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildTraversalButton('In-Order'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildTraversalButton('Pre-Order'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildTraversalButton('Post-Order'),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // 4. Explanation Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.softPurple.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: AppTheme.primaryPurple,
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'In a BST, left children are smaller and right children are larger. In-Order traversal always visits nodes in sorted ascending order.',
                        style: TextStyle(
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
          ),
        ),
      ),
    );
  }

  Widget _buildTraversalButton(String label) {
    return OutlinedButton(
      onPressed: () => _runTraversal(label),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12),
        side: BorderSide(color: Colors.grey.shade300),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppTheme.textDark,
        ),
      ),
    );
  }
}

/// Draws clean purple connecting lines between parent and child nodes.
class _TreeEdgePainter extends CustomPainter {
  final List<_PositionedNode> nodes;

  _TreeEdgePainter({required this.nodes});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.primaryPurple.withValues(alpha: 0.35)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    for (final node in nodes) {
      if (node.parentPosition != null) {
        canvas.drawLine(node.parentPosition!, node.position, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TreeEdgePainter oldDelegate) => true;
}