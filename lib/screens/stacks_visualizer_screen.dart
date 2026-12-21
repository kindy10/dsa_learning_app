import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// StacksVisualizerScreen demonstrates the LIFO (Last-In, First-Out) principle.
/// Elements are stacked vertically: Push adds to the top, Pop removes from the top,
/// and Peek inspects the top element without removing it—all in O(1) time.
class StacksVisualizerScreen extends StatefulWidget {
  const StacksVisualizerScreen({super.key});

  @override
  State<StacksVisualizerScreen> createState() => _StacksVisualizerScreenState();
}

class _StacksVisualizerScreenState extends State<StacksVisualizerScreen> {
  // Underlying list representing the stack (index 0 = bottom, last index = TOP)
  final List<int> _stack = [10, 20, 30];

  // Maximum capacity to demonstrate Stack Overflow cleanly on mobile screens
  static const int _maxCapacity = 6;

  // Briefly highlights the top element when Peek or Push is triggered
  bool _highlightTop = false;

  // Live status message explaining the complexity of the last operation
  String _statusMessage = 'Tap Push, Pop, or Peek to see LIFO in action.';

  /// Opens a dialog asking the user for an integer to push onto the stack.
  Future<int?> _promptForValue() async {
    final controller = TextEditingController();

    return showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Push Element'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Enter an integer (e.g. 40)',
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
            child: const Text('Push'),
          ),
        ],
      ),
    );
  }

  /// Pushes a new element onto the top of the stack in O(1) time.
  Future<void> _handlePush() async {
    if (_stack.length >= _maxCapacity) {
      setState(() {
        _highlightTop = false;
        _statusMessage = 'Stack Overflow! Maximum capacity ($_maxCapacity) reached.';
      });
      return;
    }

    final value = await _promptForValue();
    if (value == null) return;

    setState(() {
      _stack.add(value);
      _highlightTop = true;
      _statusMessage = 'Pushed $value onto the TOP of the stack (O(1)).';
    });
  }

  /// Removes and returns the top element from the stack in O(1) time.
  void _handlePop() {
    if (_stack.isEmpty) {
      setState(() {
        _highlightTop = false;
        _statusMessage = 'Stack Underflow! Cannot pop from an empty stack.';
      });
      return;
    }

    setState(() {
      final popped = _stack.removeLast();
      _highlightTop = false;
      _statusMessage = 'Popped $popped from the TOP of the stack (O(1)).';
    });
  }

  /// Highlights and displays the current top element without removing it (O(1)).
  void _handlePeek() {
    if (_stack.isEmpty) {
      setState(() {
        _highlightTop = false;
        _statusMessage = 'Stack is empty—nothing to peek.';
      });
      return;
    }

    setState(() {
      _highlightTop = true;
      _statusMessage = 'Peek: TOP element is ${_stack.last} (O(1)).';
    });
  }

  /// Clears all elements from the stack.
  void _handleClear() {
    setState(() {
      _stack.clear();
      _highlightTop = false;
      _statusMessage = 'Stack cleared. Size is now 0.';
    });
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
              // 1. Topic Pill & Size Counter
              Row(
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
                      'Stacks (LIFO)',
                      style: TextStyle(
                        color: AppTheme.primaryPurple,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Size: ${_stack.length} / $_maxCapacity',
                    style: const TextStyle(
                      color: AppTheme.textGrey,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 2. Vertical Stack Visualization Canvas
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
                    children: [
                      // Open-top U-shaped bucket representing stack memory
                      Expanded(
                        child: Center(
                          child: Container(
                            width: 170,
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                            decoration: BoxDecoration(
                              color: AppTheme.backgroundLight,
                              border: const Border(
                                left: BorderSide(
                                  color: AppTheme.primaryPurple,
                                  width: 3,
                                ),
                                right: BorderSide(
                                  color: AppTheme.primaryPurple,
                                  width: 3,
                                ),
                                bottom: BorderSide(
                                  color: AppTheme.primaryPurple,
                                  width: 3,
                                ),
                              ),
                              borderRadius: const BorderRadius.vertical(
                                bottom: Radius.circular(16),
                              ),
                            ),
                            child: _stack.isEmpty
                                ? const Center(
                                    child: Text(
                                      'Empty Stack',
                                      style: TextStyle(
                                        color: AppTheme.textGrey,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  )
                                // Render items from top to bottom so the newest element sits at the top
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      for (int i = _stack.length - 1;
                                          i >= 0;
                                          i--)
                                        _buildStackBlock(
                                          value: _stack[i],
                                          isTop: i == _stack.length - 1,
                                        ),
                                    ],
                                  ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Live status message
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

              const SizedBox(height: 18),

              // 3. Operation Buttons (Push, Pop, Peek, Clear)
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _handlePush,
                      icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                      label: const Text('Push'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildOutlinedButton(
                      label: 'Pop',
                      icon: Icons.arrow_upward_rounded,
                      onPressed: _handlePop,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildOutlinedButton(
                      label: 'Peek',
                      icon: Icons.visibility_outlined,
                      onPressed: _handlePeek,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildOutlinedButton(
                      label: 'Clear',
                      icon: Icons.delete_outline_rounded,
                      onPressed: _handleClear,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // 4. Explanation Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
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
                        'A Stack follows Last-In, First-Out (LIFO). Push, Pop, and Peek all operate on the TOP element in O(1) time.',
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

  /// Renders a single block inside the stack container, with a "TOP" tag on the highest item.
  Widget _buildStackBlock({
    required int value,
    required bool isTop,
  }) {
    final bool isHighlighted = isTop && _highlightTop;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: double.infinity,
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isHighlighted
            ? AppTheme.primaryPurple
            : (isTop ? AppTheme.softPurple : Colors.white),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppTheme.primaryPurple,
          width: isTop ? 2 : 1.2,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$value',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isHighlighted ? Colors.white : AppTheme.textDark,
            ),
          ),
          if (isTop)
            Text(
              'TOP',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isHighlighted ? Colors.white70 : AppTheme.primaryPurple,
              ),
            ),
        ],
      ),
    );
  }

  /// Helper for secondary outlined buttons.
  Widget _buildOutlinedButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18, color: AppTheme.primaryPurple),
      label: Text(label, style: const TextStyle(color: AppTheme.textDark)),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
        side: BorderSide(color: Colors.grey.shade300),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}