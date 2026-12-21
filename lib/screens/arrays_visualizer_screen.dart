import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// ArraysVisualizerScreen demonstrates how an Array stores elements in
/// contiguous memory slots indexed starting from 0.
/// Supports O(1) index access, O(n) insertion/deletion, and clearing.
class ArraysVisualizerScreen extends StatefulWidget {
  const ArraysVisualizerScreen({super.key});

  @override
  State<ArraysVisualizerScreen> createState() => _ArraysVisualizerScreenState();
}

class _ArraysVisualizerScreenState extends State<ArraysVisualizerScreen> {
  // Initial array elements
  final List<int> _elements = [12, 45, 7, 23, 56];

  // Tracks which index is currently highlighted (e.g., after Access or Insert)
  int? _highlightedIndex;

  // Live status message explaining the complexity of the last operation
  String _statusMessage = 'Tap an operation below to explore how Arrays work.';

  /// Reusable dialog for asking the user for a single integer (value or index).
  Future<int?> _promptForNumber({
    required String title,
    required String hint,
    required String actionLabel,
  }) async {
    final controller = TextEditingController();

    return showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            hintText: hint,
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
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  /// Demonstrates O(1) direct random access by index.
  Future<void> _handleAccess() async {
    if (_elements.isEmpty) {
      setState(() => _statusMessage = 'The array is empty.');
      return;
    }

    final index = await _promptForNumber(
      title: 'Access by Index',
      hint: 'Enter index (0 to ${_elements.length - 1})',
      actionLabel: 'Access',
    );
    if (index == null) return;

    setState(() {
      if (index >= 0 && index < _elements.length) {
        _highlightedIndex = index;
        _statusMessage =
            'Accessed index [$index] → ${_elements[index]} in O(1) constant time!';
      } else {
        _highlightedIndex = null;
        _statusMessage =
            'IndexOutOfBounds: valid indices are 0 to ${_elements.length - 1}.';
      }
    });
  }

  /// Appends a new element to the end of the array.
  Future<void> _handleInsert() async {
    final value = await _promptForNumber(
      title: 'Insert Element',
      hint: 'Enter an integer (e.g. 99)',
      actionLabel: 'Insert',
    );
    if (value == null) return;

    setState(() {
      _elements.add(value);
      _highlightedIndex = _elements.length - 1;
      _statusMessage =
          'Inserted $value at index [${_elements.length - 1}] (Amortized O(1)).';
    });
  }

  /// Deletes an element at a specific index and shifts remaining elements left (O(n)).
  Future<void> _handleDelete() async {
    if (_elements.isEmpty) {
      setState(() => _statusMessage = 'The array is already empty.');
      return;
    }

    final index = await _promptForNumber(
      title: 'Delete at Index',
      hint: 'Enter index to delete (0 to ${_elements.length - 1})',
      actionLabel: 'Delete',
    );
    if (index == null) return;

    setState(() {
      _highlightedIndex = null;
      if (index >= 0 && index < _elements.length) {
        final removed = _elements.removeAt(index);
        _statusMessage =
            'Deleted $removed at index [$index] and shifted elements left (O(n)).';
      } else {
        _statusMessage =
            'IndexOutOfBounds: valid indices are 0 to ${_elements.length - 1}.';
      }
    });
  }

  /// Clears all elements from the array.
  void _handleClear() {
    setState(() {
      _elements.clear();
      _highlightedIndex = null;
      _statusMessage = 'Array cleared. Length is now 0.';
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
              // 1. Topic Pill & Length Counter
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
                      'Arrays',
                      style: TextStyle(
                        color: AppTheme.primaryPurple,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Length: ${_elements.length}',
                    style: const TextStyle(
                      color: AppTheme.textGrey,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 2. Contiguous Array Visualization Canvas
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
                      _elements.isEmpty
                          ? const Text(
                              '[ Empty Array ]',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textGrey,
                              ),
                            )
                          : SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(
                                  _elements.length,
                                  (index) => _buildArrayCell(
                                    index: index,
                                    value: _elements[index],
                                    isHighlighted: index == _highlightedIndex,
                                    isFirst: index == 0,
                                    isLast: index == _elements.length - 1,
                                  ),
                                ),
                              ),
                            ),
                      const SizedBox(height: 24),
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

              // 3. Operation Buttons (Access, Insert, Delete, Clear)
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _handleAccess,
                      icon: const Icon(Icons.bolt_rounded, size: 18),
                      label: const Text('Access'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildOutlinedButton(
                      label: 'Insert',
                      icon: Icons.add_rounded,
                      onPressed: _handleInsert,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildOutlinedButton(
                      label: 'Delete',
                      icon: Icons.remove_rounded,
                      onPressed: _handleDelete,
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

              // 4. Complexity & Explanation Card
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
                        'Arrays store elements in contiguous memory, giving O(1) index access and O(n) insertion or deletion in the middle.',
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

  /// Renders a single contiguous array cell with its index label underneath.
  Widget _buildArrayCell({
    required int index,
    required int value,
    required bool isHighlighted,
    required bool isFirst,
    required bool isLast,
  }) {
    // Round only the outer corners so cells look physically connected in memory
    final borderRadius = BorderRadius.horizontal(
      left: isFirst ? const Radius.circular(12) : Radius.zero,
      right: isLast ? const Radius.circular(12) : Radius.zero,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: 64,
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isHighlighted ? AppTheme.primaryPurple : Colors.white,
            borderRadius: borderRadius,
            border: Border.all(
              color: AppTheme.primaryPurple,
              width: 1.8,
            ),
          ),
          child: Text(
            '$value',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: isHighlighted ? Colors.white : AppTheme.textDark,
            ),
          ),
        ),
        const SizedBox(height: 6),
        // 0-based index label underneath each cell
        Text(
          '[$index]',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isHighlighted ? AppTheme.primaryPurple : AppTheme.textGrey,
          ),
        ),
      ],
    );
  }

  /// Helper for secondary outlined action buttons.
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