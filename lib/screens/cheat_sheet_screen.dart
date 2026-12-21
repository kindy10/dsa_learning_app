import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme/app_theme.dart';

class _ComplexityEntry {
  final String name;
  final String category;
  final String space;
  final List<({String op, String avg, String worst})> rows;
  final String note;

  const _ComplexityEntry({
    required this.name,
    required this.category,
    required this.space,
    required this.rows,
    required this.note,
  });

  bool matches(String query) {
    if (query.isEmpty) return true;
    final q = query.toLowerCase();
    return name.toLowerCase().contains(q) ||
        category.toLowerCase().contains(q) ||
        space.toLowerCase().contains(q) ||
        note.toLowerCase().contains(q) ||
        rows.any(
          (r) =>
              r.op.toLowerCase().contains(q) ||
              r.avg.toLowerCase().contains(q) ||
              r.worst.toLowerCase().contains(q),
        );
  }
}

class _PatternCue {
  final String clue;
  final String pattern;
  final String pythonTool;
  final String cppTool;
  final String exampleProblem;

  const _PatternCue({
    required this.clue,
    required this.pattern,
    required this.pythonTool,
    required this.cppTool,
    required this.exampleProblem,
  });

  bool matches(String query) {
    if (query.isEmpty) return true;
    final q = query.toLowerCase();
    return clue.toLowerCase().contains(q) ||
        pattern.toLowerCase().contains(q) ||
        pythonTool.toLowerCase().contains(q) ||
        cppTool.toLowerCase().contains(q) ||
        exampleProblem.toLowerCase().contains(q);
  }
}

/// Searchable quick-reference screen covering Big-O complexity tables,
/// growth-rate scaling for n = 1,000, and Python/C++ interview pattern cues.
class CheatSheetScreen extends StatefulWidget {
  const CheatSheetScreen({super.key});

  @override
  State<CheatSheetScreen> createState() => _CheatSheetScreenState();
}

class _CheatSheetScreenState extends State<CheatSheetScreen> {
  static const List<({String bigO, String opsAt1000, String feel})> _growthRates =
      [
    (bigO: 'O(1)', opsAt1000: '1', feel: 'Constant — instant'),
    (bigO: 'O(log n)', opsAt1000: '~10', feel: 'Logarithmic — halves input'),
    (bigO: 'O(n)', opsAt1000: '1,000', feel: 'Linear — single pass'),
    (bigO: 'O(n log n)', opsAt1000: '~10,000', feel: 'Linearithmic — fast sort'),
    (bigO: 'O(n²)', opsAt1000: '1,000,000', feel: 'Quadratic — nested loops'),
    (bigO: 'O(2ⁿ)', opsAt1000: '~10³⁰¹', feel: 'Exponential — avoid on large n'),
  ];

  static const List<_ComplexityEntry> _entries = [
    _ComplexityEntry(
      name: 'Arrays (Dynamic)',
      category: 'Data Structure',
      space: 'O(n)',
      rows: [
        (op: 'Access by index', avg: 'O(1)', worst: 'O(1)'),
        (op: 'Search (unsorted)', avg: 'O(n)', worst: 'O(n)'),
        (op: 'Append at end', avg: 'O(1)*', worst: 'O(n)'),
        (op: 'Insert / Delete middle', avg: 'O(n)', worst: 'O(n)'),
      ],
      note: 'Contiguous memory; amortized O(1) append when resizing capacity.',
    ),
    _ComplexityEntry(
      name: 'Linked List (Singly)',
      category: 'Data Structure',
      space: 'O(n)',
      rows: [
        (op: 'Access by index', avg: 'O(n)', worst: 'O(n)'),
        (op: 'Search', avg: 'O(n)', worst: 'O(n)'),
        (op: 'Insert / Delete head', avg: 'O(1)', worst: 'O(1)'),
      ],
      note: 'Save next pointer before rewiring curr.next during reversal.',
    ),
    _ComplexityEntry(
      name: 'Stack (LIFO)',
      category: 'Data Structure',
      space: 'O(n)',
      rows: [
        (op: 'Push / Pop / Peek', avg: 'O(1)', worst: 'O(1)'),
        (op: 'Search', avg: 'O(n)', worst: 'O(n)'),
      ],
      note: 'Last-In, First-Out — matches nested brackets and call frames.',
    ),
    _ComplexityEntry(
      name: 'Binary Search Tree (BST)',
      category: 'Data Structure',
      space: 'O(n)',
      rows: [
        (op: 'Search / Insert / Delete', avg: 'O(log n)', worst: 'O(n)'),
        (op: 'In-Order traversal', avg: 'O(n)', worst: 'O(n)'),
      ],
      note: 'Sorted insertions skew a plain BST to O(n); In-Order prints sorted keys.',
    ),
    _ComplexityEntry(
      name: 'Sorting Algorithms',
      category: 'Algorithm',
      space: 'O(1) / O(n)',
      rows: [
        (op: 'Bubble Sort (early exit)', avg: 'O(n²)', worst: 'O(n²)'),
        (op: 'Selection Sort', avg: 'O(n²)', worst: 'O(n²)'),
        (op: 'Insertion Sort (best O(n))', avg: 'O(n²)', worst: 'O(n²)'),
        (op: 'Merge Sort (O(n) space)', avg: 'O(n log n)', worst: 'O(n log n)'),
      ],
      note: 'Bubble/Selection/Insertion run in O(1) space; Merge Sort uses O(n).',
    ),
    _ComplexityEntry(
      name: 'Searching Algorithms',
      category: 'Algorithm',
      space: 'O(1)',
      rows: [
        (op: 'Linear Search', avg: 'O(n)', worst: 'O(n)'),
        (op: 'Binary Search (sorted)', avg: 'O(log n)', worst: 'O(log n)'),
      ],
      note: 'Binary Search requires sorted input and while low <= high.',
    ),
    _ComplexityEntry(
      name: 'Graph Traversal (Adj. List)',
      category: 'Algorithm',
      space: 'O(V)',
      rows: [
        (op: 'BFS (Queue)', avg: 'O(V + E)', worst: 'O(V + E)'),
        (op: 'DFS (Stack / recursion)', avg: 'O(V + E)', worst: 'O(V + E)'),
      ],
      note: 'Always keep a visited set on cyclic graphs; BFS finds shortest unweighted path.',
    ),
    _ComplexityEntry(
      name: 'Dynamic Programming (Fib)',
      category: 'Algorithm',
      space: 'O(n) / O(1)',
      rows: [
        (op: 'Naive recursion', avg: 'O(2ⁿ)', worst: 'O(2ⁿ)'),
        (op: 'Tabulation (1D dp array)', avg: 'O(n)', worst: 'O(n)'),
        (op: 'Space-optimized (2 vars)', avg: 'O(n)', worst: 'O(n)'),
      ],
      note: 'Look for optimal substructure + overlapping subproblems.',
    ),
  ];

  static const List<_PatternCue> _patterns = [
    _PatternCue(
      clue: 'Find two items summing to target / instant frequency lookup',
      pattern: 'Hash Map (One Pass)',
      pythonTool: 'dict ({})',
      cppTool: 'unordered_map<int, int>',
      exampleProblem: 'Two Sum',
    ),
    _PatternCue(
      clue: 'Reverse or unlink nodes in-place without extra memory',
      pattern: 'Prev / Curr / Next Pointers',
      pythonTool: 'prev, curr = None, head',
      cppTool: 'ListNode* prev = nullptr;',
      exampleProblem: 'Reverse Linked List',
    ),
    _PatternCue(
      clue: 'Matching brackets, undo history, or nearest previous element',
      pattern: 'Stack (LIFO)',
      pythonTool: 'list (.append / .pop)',
      cppTool: 'stack<char>',
      exampleProblem: 'Valid Parentheses',
    ),
    _PatternCue(
      clue: 'Sorted array or monotonic search condition with O(log n) goal',
      pattern: 'Binary Search',
      pythonTool: 'while low <= high: mid = ...',
      cppTool: 'low + (high - low) / 2',
      exampleProblem: 'Binary Search',
    ),
    _PatternCue(
      clue: 'Group 3 categories in-place (e.g., 0s, 1s, 2s) in one pass',
      pattern: 'Dutch National Flag (3 Pointers)',
      pythonTool: 'low, mid, high',
      cppTool: 'swap(nums[low], nums[mid])',
      exampleProblem: 'Sort Colors',
    ),
    _PatternCue(
      clue: 'Hierarchy depth, subtree properties, or sorted BST output',
      pattern: 'Recursive DFS / In-Order',
      pythonTool: 'def dfs(node): ...',
      cppTool: 'int maxDepth(TreeNode* root)',
      exampleProblem: 'Max Depth of Binary Tree',
    ),
    _PatternCue(
      clue: '2D grid islands, connected components, or shortest unweighted path',
      pattern: 'Grid DFS / BFS + Visited',
      pythonTool: 'collections.deque / set',
      cppTool: 'queue<...> / unordered_set',
      exampleProblem: 'Number of Islands',
    ),
    _PatternCue(
      clue: '"How many ways?" or min/max cost with repeated subproblems',
      pattern: 'Dynamic Programming (Tabulation)',
      pythonTool: 'dp[i] = dp[i-1] + dp[i-2]',
      cppTool: 'vector<int> dp(n + 1, 0);',
      exampleProblem: 'Climbing Stairs',
    ),
  ];

  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Color _bigOColor(String bigO, bool isDark) {
    if (bigO.contains('2ⁿ')) {
      return isDark ? Colors.red.shade300 : Colors.red.shade700;
    }
    if (bigO.contains('n²')) {
      return isDark ? Colors.orange.shade300 : Colors.orange.shade800;
    }
    if (bigO.contains('n log n')) {
      return isDark ? Colors.indigo.shade200 : Colors.indigo.shade700;
    }
    if (bigO.contains('log n')) {
      return isDark ? Colors.teal.shade200 : Colors.teal.shade700;
    }
    if (bigO.contains('O(1)')) {
      return isDark ? Colors.green.shade300 : Colors.green.shade700;
    }
    return isDark ? Colors.blue.shade200 : Colors.blue.shade700;
  }

  Future<void> _copySummary() async {
    final buffer = StringBuffer('# DSA Big-O Cheat Sheet\n\n');
    for (final e in _entries) {
      buffer.writeln('## ${e.name} (Space: ${e.space})');
      for (final r in e.rows) {
        buffer.writeln('- ${r.op}: Avg ${r.avg}, Worst ${r.worst}');
      }
      buffer.writeln();
    }
    await Clipboard.setData(ClipboardData(text: buffer.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFF1E1B2E),
          duration: Duration(seconds: 2),
          content: Text(
            'Big-O summary copied to clipboard.',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final filteredEntries =
        _entries.where((e) => e.matches(_query)).toList();
    final filteredPatterns =
        _patterns.where((p) => p.matches(_query)).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Big-O & Pattern Sheet'),
          actions: [
            IconButton(
              tooltip: 'Copy summary',
              icon: const Icon(Icons.copy_rounded),
              onPressed: _copySummary,
            ),
          ],
          bottom: const TabBar(
            indicatorWeight: 3,
            tabs: [
              Tab(text: 'Big-O Matrix'),
              Tab(text: 'Pattern Triggers'),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value.trim()),
                decoration: InputDecoration(
                  hintText: 'Search topic, O(log n), stack, BFS...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        ),
                  isDense: true,
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildBigOTab(context, filteredEntries),
                  _buildPatternsTab(context, filteredPatterns),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBigOTab(BuildContext context, List<_ComplexityEntry> entries) {
    final isDark = AppTheme.isDark(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (_query.isEmpty) ...[
          Card(
            margin: const EdgeInsets.only(bottom: 14),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Growth Order at n = 1,000',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ..._growthRates.map((g) {
                    final color = _bigOColor(g.bigO, isDark);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 82,
                            child: Text(
                              g.bigO,
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: color,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 82,
                            child: Text(
                              g.opsAt1000,
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                                color: AppTheme.textPrimary(context),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              g.feel,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
        if (entries.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                'No complexity entries match "$_query".',
                style: TextStyle(color: AppTheme.textSecondary(context)),
              ),
            ),
          )
        else
          ...entries.map((entry) => _buildEntryCard(context, entry)),
      ],
    );
  }

  Widget _buildEntryCard(BuildContext context, _ComplexityEntry entry) {
    final isDark = AppTheme.isDark(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    entry.name,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.softAccent(context),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Space: ${entry.space}',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.accent(context),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...entry.rows.map(
              (row) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: Text(
                        row.op,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        'Avg ${row.avg}',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: _bigOColor(row.avg, isDark),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        'Wst ${row.worst}',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: _bigOColor(row.worst, isDark),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              entry.note,
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary(context),
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPatternsTab(BuildContext context, List<_PatternCue> cues) {
    if (cues.isEmpty) {
      return Center(
        child: Text(
          'No pattern cues match "$_query".',
          style: TextStyle(color: AppTheme.textSecondary(context)),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: cues.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final cue = cues[index];
        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.bolt_rounded,
                      size: 18,
                      color: AppTheme.accent(context),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        cue.pattern,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.accent(context),
                        ),
                      ),
                    ),
                    Text(
                      cue.exampleProblem,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary(context),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Cue: ${cue.clue}',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppTheme.textPrimary(context),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _buildToolPill(context, 'Python', cue.pythonTool),
                    _buildToolPill(context, 'C++', cue.cppTool),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildToolPill(BuildContext context, String lang, String code) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.softAccent(context),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$lang: $code',
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary(context),
        ),
      ),
    );
  }
}