/// Represents a single row in a topic's Big-O complexity table.
class ComplexityRow {
  final String operation;
  final String average;
  final String worst;

  const ComplexityRow({
    required this.operation,
    required this.average,
    required this.worst,
  });

  Map<String, dynamic> toMap() => {
        'operation': operation,
        'average': average,
        'worst': worst,
      };

  factory ComplexityRow.fromMap(Map<String, dynamic> map) => ComplexityRow(
        operation: (map['operation'] as String?) ?? '',
        average: (map['average'] as String?) ?? '',
        worst: (map['worst'] as String?) ?? '',
      );
}

/// Complete educational content and roadmap metadata for a single DSA topic.
class TopicLesson {
  final String id;
  final int order;
  final String title;
  final String subtitle;
  final String category; // 'Data Structures' or 'Algorithms'
  final String visualizerKey;
  final List<String> prerequisites;
  final String summary;
  final List<String> keyConcepts;
  final List<ComplexityRow> complexities;
  final String spaceComplexity;
  final List<String> pros;
  final List<String> cons;
  final List<String> realWorldUses;
  final String codeTitle;
  final String codeSnippet;

  const TopicLesson({
    required this.id,
    required this.order,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.visualizerKey,
    this.prerequisites = const [],
    required this.summary,
    required this.keyConcepts,
    required this.complexities,
    required this.spaceComplexity,
    required this.pros,
    required this.cons,
    required this.realWorldUses,
    required this.codeTitle,
    required this.codeSnippet,
  });

  /// Serializes this lesson into a Cloud Firestore-compatible map.
  Map<String, dynamic> toMap() => {
        'id': id,
        'order': order,
        'title': title,
        'subtitle': subtitle,
        'category': category,
        'visualizerKey': visualizerKey,
        'prerequisites': prerequisites,
        'summary': summary,
        'keyConcepts': keyConcepts,
        'complexities': complexities.map((c) => c.toMap()).toList(),
        'spaceComplexity': spaceComplexity,
        'pros': pros,
        'cons': cons,
        'realWorldUses': realWorldUses,
        'codeTitle': codeTitle,
        'codeSnippet': codeSnippet,
      };

  /// Reconstructs a TopicLesson safely from a Firestore document map.
  factory TopicLesson.fromMap(String docId, Map<String, dynamic> map) {
    final rawComplexities = (map['complexities'] as List<dynamic>?) ?? [];

    return TopicLesson(
      id: (map['id'] as String?) ?? docId,
      order: (map['order'] as num?)?.toInt() ?? 99,
      title: (map['title'] as String?) ?? '',
      subtitle: (map['subtitle'] as String?) ?? '',
      category: (map['category'] as String?) ?? 'Data Structures',
      visualizerKey: (map['visualizerKey'] as String?) ?? docId,
      prerequisites: List<String>.from(map['prerequisites'] ?? const []),
      summary: (map['summary'] as String?) ?? '',
      keyConcepts: List<String>.from(map['keyConcepts'] ?? const []),
      complexities: rawComplexities
          .whereType()
          .map((item) => ComplexityRow.fromMap(Map<String, dynamic>.from(item)))
          .toList(),
      spaceComplexity: (map['spaceComplexity'] as String?) ?? '',
      pros: List<String>.from(map['pros'] ?? const []),
      cons: List<String>.from(map['cons'] ?? const []),
      realWorldUses: List<String>.from(map['realWorldUses'] ?? const []),
      codeTitle: (map['codeTitle'] as String?) ?? '',
      codeSnippet: (map['codeSnippet'] as String?) ?? '',
    );
  }
}

/// Local curriculum repository used both for offline fallback and initial
/// one-time seeding into Cloud Firestore (`topics/{topicId}`).
class TopicLessonsRepository {
  static const List<TopicLesson> defaultLessons = [
    TopicLesson(
      id: 'arrays',
      order: 1,
      title: 'Arrays',
      subtitle: 'Contiguous memory & O(1) indexing',
      category: 'Data Structures',
      visualizerKey: 'arrays',
      prerequisites: [],
      summary:
          'An Array is a linear data structure that stores elements of the same type in contiguous memory locations. Because every slot has a fixed size, the CPU can jump directly to any index in constant O(1) time.',
      keyConcepts: [
        '0-based indexing: the first element is always at index 0.',
        'Contiguous memory: elements sit side-by-side in RAM, making arrays cache-friendly.',
        'Static vs. Dynamic arrays: fixed-size arrays cannot grow, while dynamic arrays (like Dart List) resize automatically by allocating a larger block.',
      ],
      complexities: [
        ComplexityRow(operation: 'Access by Index', average: 'O(1)', worst: 'O(1)'),
        ComplexityRow(operation: 'Search (Unsorted)', average: 'O(n)', worst: 'O(n)'),
        ComplexityRow(operation: 'Insert at End', average: 'O(1)*', worst: 'O(n)'),
        ComplexityRow(operation: 'Insert / Delete Middle', average: 'O(n)', worst: 'O(n)'),
      ],
      spaceComplexity: 'O(n)',
      pros: [
        'Instant O(1) random access by index.',
        'Excellent CPU cache locality due to contiguous memory.',
      ],
      cons: [
        'Inserting or deleting in the middle requires shifting O(n) elements.',
        'Resizing a full dynamic array temporarily costs O(n) copy time.',
      ],
      realWorldUses: [
        'Storing image pixels (2D matrices) and audio buffers.',
        'Lookup tables, leaderboards, and underlying storage for Stacks & Heaps.',
      ],
      codeTitle: 'Dynamic Array Operations (Dart)',
      codeSnippet: '''void arrayDemo() {
  final List<int> nums = [12, 45, 7, 23];

  // O(1) Direct Access
  int third = nums[2]; // 7

  // Amortized O(1) Append
  nums.add(56);

  // O(n) Insert at index 1 (shifts right)
  nums.insert(1, 99);

  // O(n) Delete at index 2 (shifts left)
  nums.removeAt(2);
}''',
    ),
    TopicLesson(
      id: 'linked_list',
      order: 2,
      title: 'Linked List',
      subtitle: 'Nodes & pointer manipulation',
      category: 'Data Structures',
      visualizerKey: 'linked_list',
      prerequisites: ['arrays'],
      summary:
          'A Linked List is a linear collection of nodes where each node stores a data value and a pointer (reference) to the next node in memory. Unlike arrays, nodes do not need to be stored contiguously.',
      keyConcepts: [
        'Head pointer: references the first node in the list.',
        'Tail node: the last node, whose next pointer is null.',
        'Variants: Singly Linked (next only), Doubly Linked (prev & next), and Circular Linked Lists.',
      ],
      complexities: [
        ComplexityRow(operation: 'Access by Index', average: 'O(n)', worst: 'O(n)'),
        ComplexityRow(operation: 'Search', average: 'O(n)', worst: 'O(n)'),
        ComplexityRow(operation: 'Insert at Head', average: 'O(1)', worst: 'O(1)'),
        ComplexityRow(operation: 'Delete at Head', average: 'O(1)', worst: 'O(1)'),
      ],
      spaceComplexity: 'O(n)',
      pros: [
        'O(1) insertion and deletion at the head without shifting elements.',
        'Grows dynamically without needing contiguous memory blocks.',
      ],
      cons: [
        'No O(1) random access—must traverse from Head.',
        'Extra memory overhead per node to store pointers.',
      ],
      realWorldUses: [
        'Browser back/forward history (Doubly Linked List).',
        'Music playlist next/previous tracks and LRU Caches.',
      ],
      codeTitle: 'Singly Linked List Node (Dart)',
      codeSnippet: '''class Node<T> {
  T value;
  Node<T>? next;
  Node(this.value, [this.next]);
}

Node<int> insertAtHead(Node<int>? head, int value) {
  // O(1): point new node to old head
  return Node(value, head);
}''',
    ),
    TopicLesson(
      id: 'stacks',
      order: 3,
      title: 'Stacks',
      subtitle: 'LIFO push, pop & call stacks',
      category: 'Data Structures',
      visualizerKey: 'stacks',
      prerequisites: ['arrays'],
      summary:
          'A Stack is an abstract data type that follows the Last-In, First-Out (LIFO) principle. All additions (Push) and removals (Pop) happen exclusively at the TOP of the stack.',
      keyConcepts: [
        'LIFO: the most recently pushed item is always the first one popped.',
        'Core operations: Push (add to top), Pop (remove top), Peek (view top).',
        'Overflow & Underflow: pushing onto a full bounded stack or popping an empty stack.',
      ],
      complexities: [
        ComplexityRow(operation: 'Push', average: 'O(1)', worst: 'O(1)'),
        ComplexityRow(operation: 'Pop', average: 'O(1)', worst: 'O(1)'),
        ComplexityRow(operation: 'Peek / Top', average: 'O(1)', worst: 'O(1)'),
        ComplexityRow(operation: 'Search', average: 'O(n)', worst: 'O(n)'),
      ],
      spaceComplexity: 'O(n)',
      pros: [
        'All primary operations (Push, Pop, Peek) run in strict O(1) time.',
        'Simple to implement with either an array or a linked list.',
      ],
      cons: [
        'Restricted access—you cannot inspect middle elements without popping.',
        'Unbounded recursion can cause a Stack Overflow error.',
      ],
      realWorldUses: [
        'Function Call Stack in every programming language runtime.',
        'Undo/Redo stacks in text editors and balanced-parentheses checking.',
      ],
      codeTitle: 'Generic Stack Implementation (Dart)',
      codeSnippet: '''class Stack<T> {
  final List<T> _items = [];

  void push(T item) => _items.add(item);        // O(1)
  T pop() => _items.removeLast();               // O(1)
  T get peek => _items.last;                    // O(1)
  bool get isEmpty => _items.isEmpty;
}''',
    ),
    TopicLesson(
      id: 'trees',
      order: 4,
      title: 'Trees',
      subtitle: 'Binary Search Trees & traversals',
      category: 'Data Structures',
      visualizerKey: 'trees',
      prerequisites: ['linked_list', 'stacks'],
      summary:
          'A Binary Search Tree (BST) is a hierarchical data structure where every node has at most two children. For every node, all values in its left subtree are smaller and all values in its right subtree are larger.',
      keyConcepts: [
        'Root, Parent, Child, and Leaf nodes form a hierarchy without cycles.',
        'BST Invariant: left.value < node.value < right.value.',
        'Traversals: In-Order (Left-Root-Right, sorted!), Pre-Order (Root-Left-Right), Post-Order (Left-Right-Root).',
      ],
      complexities: [
        ComplexityRow(operation: 'Search', average: 'O(log n)', worst: 'O(n)'),
        ComplexityRow(operation: 'Insert', average: 'O(log n)', worst: 'O(n)'),
        ComplexityRow(operation: 'Delete', average: 'O(log n)', worst: 'O(n)'),
        ComplexityRow(operation: 'Traversal (All)', average: 'O(n)', worst: 'O(n)'),
      ],
      spaceComplexity: 'O(n)',
      pros: [
        'Fast O(log n) search, insert, and delete when balanced.',
        'In-Order traversal automatically yields elements in sorted order.',
      ],
      cons: [
        'Inserting sorted data degrades a plain BST into a linked list (O(n)).',
        'Requires self-balancing variants (AVL, Red-Black) for guaranteed O(log n).',
      ],
      realWorldUses: [
        'Database indexing (B-Trees / B+ Trees) and file systems.',
        'DOM tree in web browsers and Flutter’s own Widget Tree.',
      ],
      codeTitle: 'BST Search & In-Order Traversal (Dart)',
      codeSnippet: '''class TreeNode {
  int val;
  TreeNode? left, right;
  TreeNode(this.val);
}

bool search(TreeNode? root, int target) {
  if (root == null) return false;
  if (root.val == target) return true;
  return target < root.val
      ? search(root.left, target)
      : search(root.right, target);
}''',
    ),
    TopicLesson(
      id: 'sorting',
      order: 5,
      title: 'Sorting',
      subtitle: 'Bubble, Selection & Insertion Sort',
      category: 'Algorithms',
      visualizerKey: 'sorting',
      prerequisites: ['arrays'],
      summary:
          'Sorting algorithms arrange elements into a specific order (ascending or descending). Mastering simple O(n²) sorts builds intuition before moving to O(n log n) divide-and-conquer sorts like Merge Sort and Quick Sort.',
      keyConcepts: [
        'In-place sorting: rearranges elements using O(1) extra memory.',
        'Stability: preserves the relative order of equal elements.',
        'Bubble, Selection, and Insertion Sort each build sorted order differently across passes.',
      ],
      complexities: [
        ComplexityRow(operation: 'Bubble Sort (Best)', average: 'O(n)', worst: 'O(n²)'),
        ComplexityRow(operation: 'Selection Sort', average: 'O(n²)', worst: 'O(n²)'),
        ComplexityRow(operation: 'Insertion Sort (Best)', average: 'O(n)', worst: 'O(n²)'),
        ComplexityRow(operation: 'Merge Sort', average: 'O(n log n)', worst: 'O(n log n)'),
      ],
      spaceComplexity: 'O(1) in-place',
      pros: [
        'Simple, in-place, and requires zero auxiliary array allocation.',
        'Sorting unlocks fast O(log n) Binary Search on the data.',
      ],
      cons: [
        'O(n²) algorithms become slow on large datasets (10,000+ items).',
      ],
      realWorldUses: [
        'E-commerce product sorting (price, rating) and database ORDER BY queries.',
        'Preprocessing step for Binary Search, sweep-line algorithms, and duplicate detection.',
      ],
      codeTitle: 'Optimized Bubble Sort (Dart)',
      codeSnippet: '''void bubbleSort(List<int> arr) {
  for (int i = 0; i < arr.length - 1; i++) {
    bool swapped = false;
    for (int j = 0; j < arr.length - i - 1; j++) {
      if (arr[j] > arr[j + 1]) {
        final temp = arr[j];
        arr[j] = arr[j + 1];
        arr[j + 1] = temp;
        swapped = true;
      }
    }
    if (!swapped) break; // Already sorted!
  }
}''',
    ),
    TopicLesson(
      id: 'searching',
      order: 6,
      title: 'Searching',
      subtitle: 'Binary Search O(log n) vs Linear',
      category: 'Algorithms',
      visualizerKey: 'searching',
      prerequisites: ['arrays', 'sorting'],
      summary:
          'Searching algorithms locate a target value inside a collection. While Linear Search checks every item in O(n), Binary Search halves the search space on every comparison to find elements in O(log n) time.',
      keyConcepts: [
        'Precondition: Binary Search strictly requires the input array to be sorted.',
        'Three pointers: low, high, and mid = low + (high - low) ~/ 2.',
        'Each comparison eliminates half of the remaining elements.',
      ],
      complexities: [
        ComplexityRow(operation: 'Linear Search', average: 'O(n)', worst: 'O(n)'),
        ComplexityRow(operation: 'Binary Search (Best)', average: 'O(1)', worst: 'O(1)'),
        ComplexityRow(operation: 'Binary Search (Avg)', average: 'O(log n)', worst: 'O(log n)'),
      ],
      spaceComplexity: 'O(1) iterative',
      pros: [
        'Blazingly fast: searches 1,000,000 sorted items in at most 20 steps.',
        'Iterative version uses O(1) constant extra memory.',
      ],
      cons: [
        'Requires sorted data—if data changes constantly, maintaining order costs extra time.',
      ],
      realWorldUses: [
        'Dictionary lookups, autocomplete ranges, and Git bisect for finding bug commits.',
        'Binary Search on Answer for optimization problems in coding interviews.',
      ],
      codeTitle: 'Iterative Binary Search (Dart)',
      codeSnippet: '''int binarySearch(List<int> arr, int target) {
  int low = 0, high = arr.length - 1;

  while (low <= high) {
    int mid = low + (high - low) ~/ 2;
    if (arr[mid] == target) return mid;
    if (arr[mid] < target) {
      low = mid + 1;
    } else {
      high = mid - 1;
    }
  }
  return -1; // Not found
}''',
    ),
    TopicLesson(
      id: 'graphs',
      order: 7,
      title: 'Graph Algorithms',
      subtitle: 'BFS (Queue) & DFS (Stack) traversal',
      category: 'Algorithms',
      visualizerKey: 'graphs',
      prerequisites: ['trees', 'stacks'],
      summary:
          'A Graph consists of vertices (nodes) connected by edges. Breadth-First Search (BFS) explores level by level using a Queue, while Depth-First Search (DFS) dives as deep as possible along each branch using a Stack.',
      keyConcepts: [
        'Representations: Adjacency List (memory-efficient for sparse graphs) vs. Adjacency Matrix.',
        'BFS uses a FIFO Queue and guarantees the shortest path in unweighted graphs.',
        'DFS uses a LIFO Stack (or recursion) and excels at cycle detection and topological sorting.',
      ],
      complexities: [
        ComplexityRow(operation: 'BFS Traversal', average: 'O(V + E)', worst: 'O(V + E)'),
        ComplexityRow(operation: 'DFS Traversal', average: 'O(V + E)', worst: 'O(V + E)'),
        ComplexityRow(operation: 'Check Edge (List)', average: 'O(deg(V))', worst: 'O(V)'),
      ],
      spaceComplexity: 'O(V)',
      pros: [
        'Models complex many-to-many relationships that trees cannot represent.',
        'BFS finds shortest unweighted paths reliably.',
      ],
      cons: [
        'Requires a visited set to avoid infinite loops in cyclic graphs.',
      ],
      realWorldUses: [
        'GPS navigation & shortest-path routing (Google Maps).',
        'Social network friend recommendations and web crawlers.',
      ],
      codeTitle: 'Breadth-First Search (Dart)',
      codeSnippet: '''void bfs(Map<String, List<String>> graph, String start) {
  final visited = <String>{start};
  final queue = <String>[start];

  while (queue.isNotEmpty) {
    final node = queue.removeAt(0);
    for (final neighbor in graph[node] ?? []) {
      if (visited.add(neighbor)) {
        queue.add(neighbor);
      }
    }
  }
}''',
    ),
    TopicLesson(
      id: 'dp',
      order: 8,
      title: 'Dynamic Programming',
      subtitle: 'Memoization & Bottom-Up Tabulation',
      category: 'Algorithms',
      visualizerKey: 'dp',
      prerequisites: ['trees', 'graphs'],
      summary:
          'Dynamic Programming (DP) solves complex problems by breaking them into overlapping subproblems, solving each subproblem once, and storing its result so it is never recomputed.',
      keyConcepts: [
        'Optimal Substructure: the optimal solution is built from optimal solutions to subproblems.',
        'Overlapping Subproblems: the same subproblems are solved repeatedly in naive recursion.',
        'Two approaches: Top-Down (Memoization with recursion) and Bottom-Up (Tabulation with a table).',
      ],
      complexities: [
        ComplexityRow(operation: 'Naive Recursive Fib', average: 'O(2ⁿ)', worst: 'O(2ⁿ)'),
        ComplexityRow(operation: 'DP Tabulation Fib', average: 'O(n)', worst: 'O(n)'),
        ComplexityRow(operation: 'Space-Optimized Fib', average: 'O(n)', worst: 'O(n)'),
      ],
      spaceComplexity: 'O(n) table (O(1) optimized)',
      pros: [
        'Turns exponential O(2ⁿ) brute-force recursion into polynomial O(n) or O(n²) time.',
      ],
      cons: [
        'Defining the state and recurrence relation takes practice.',
        'Tabulation can require extra memory for 1D or 2D DP tables.',
      ],
      realWorldUses: [
        'Diff tools (Longest Common Subsequence), spell checkers (Edit Distance).',
        'Resource allocation (Knapsack), route planning, and financial optimization.',
      ],
      codeTitle: 'Bottom-Up Fibonacci Tabulation (Dart)',
      codeSnippet: '''int fibTabulation(int n) {
  if (n <= 1) return n;
  final dp = List<int>.filled(n + 1, 0);
  dp[1] = 1;

  for (int i = 2; i <= n; i++) {
    dp[i] = dp[i - 1] + dp[i - 2];
  }
  return dp[n];
}''',
    ),
  ];

  /// Quick lookup map keyed by topic title for backward compatibility.
  static Map<String, TopicLesson> get lessons => {
        for (final lesson in defaultLessons) lesson.title: lesson,
      };
}