/// Difficulty tiers for DSA quizzes.
enum QuizDifficulty {
  easy('Easy'),
  medium('Medium'),
  hard('Hard');

  final String label;
  const QuizDifficulty(this.label);

  static QuizDifficulty fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'medium':
        return QuizDifficulty.medium;
      case 'hard':
        return QuizDifficulty.hard;
      default:
        return QuizDifficulty.easy;
    }
  }
}

/// Represents a single multiple-choice DSA question with optional code-tracing
/// snippet and Firestore serialization.
class QuizQuestion {
  final String id;
  final int order;
  final String topicId;
  final String topic;
  final String category; // 'Data Structures' or 'Algorithms'
  final QuizDifficulty difficulty;
  final String questionType; // 'conceptual', 'code_trace', 'spot_the_bug', 'complexity_trap'
  final String question;
  final String? codeSnippet;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  const QuizQuestion({
    required this.id,
    required this.order,
    required this.topicId,
    required this.topic,
    required this.category,
    required this.difficulty,
    required this.questionType,
    required this.question,
    this.codeSnippet,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  String get questionTypeLabel {
    switch (questionType) {
      case 'code_trace':
        return 'Code Trace';
      case 'spot_the_bug':
        return 'Spot the Bug';
      case 'complexity_trap':
        return 'Complexity Trap';
      default:
        return 'Concept';
    }
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'order': order,
        'topicId': topicId,
        'topic': topic,
        'category': category,
        'difficulty': difficulty.label,
        'questionType': questionType,
        'question': question,
        'codeSnippet': codeSnippet,
        'options': options,
        'correctIndex': correctIndex,
        'explanation': explanation,
      };

  factory QuizQuestion.fromMap(String docId, Map<String, dynamic> map) {
    return QuizQuestion(
      id: (map['id'] as String?) ?? docId,
      order: (map['order'] as num?)?.toInt() ?? 99,
      topicId: (map['topicId'] as String?) ?? 'arrays',
      topic: (map['topic'] as String?) ?? 'Arrays',
      category: (map['category'] as String?) ?? 'Data Structures',
      difficulty: QuizDifficulty.fromString(map['difficulty'] as String?),
      questionType: (map['questionType'] as String?) ?? 'conceptual',
      question: (map['question'] as String?) ?? '',
      codeSnippet: map['codeSnippet'] as String?,
      options: List<String>.from(map['options'] ?? const []),
      correctIndex: (map['correctIndex'] as num?)?.toInt() ?? 0,
      explanation: (map['explanation'] as String?) ?? '',
    );
  }
}

/// Curated default bank of Easy, Medium, and Hard DSA questions across all 8 topics.
/// Used both for offline fallback and initial seeding into Firestore (`quizzes/{id}`).
class DefaultQuizzesRepository {
  static const List<QuizQuestion> defaultQuestions = [
    // ==================== EASY ====================
    QuizQuestion(
      id: 'q_arrays_easy_1',
      order: 1,
      topicId: 'arrays',
      topic: 'Arrays',
      category: 'Data Structures',
      difficulty: QuizDifficulty.easy,
      questionType: 'conceptual',
      question: 'What is the time complexity of accessing an element by index in an Array?',
      options: ['O(1)', 'O(log n)', 'O(n)', 'O(n²)'],
      correctIndex: 0,
      explanation:
          'Contiguous memory lets the CPU compute the exact memory offset in O(1) constant time.',
    ),
    QuizQuestion(
      id: 'q_linked_list_easy_1',
      order: 2,
      topicId: 'linked_list',
      topic: 'Linked List',
      category: 'Data Structures',
      difficulty: QuizDifficulty.easy,
      questionType: 'conceptual',
      question: 'What does the tail node of a singly Linked List point to?',
      options: ['The head node', 'Itself', 'null', 'The middle node'],
      correctIndex: 2,
      explanation:
          'The final node’s next reference is null to mark the end of the list.',
    ),
    QuizQuestion(
      id: 'q_stacks_easy_1',
      order: 3,
      topicId: 'stacks',
      topic: 'Stacks',
      category: 'Data Structures',
      difficulty: QuizDifficulty.easy,
      questionType: 'conceptual',
      question: 'Which data structure follows the LIFO (Last-In, First-Out) principle?',
      options: ['Queue', 'Stack', 'Linked List', 'Binary Tree'],
      correctIndex: 1,
      explanation:
          'A Stack pushes and pops elements exclusively from the TOP (LIFO).',
    ),
    QuizQuestion(
      id: 'q_searching_easy_1',
      order: 4,
      topicId: 'searching',
      topic: 'Searching',
      category: 'Algorithms',
      difficulty: QuizDifficulty.easy,
      questionType: 'conceptual',
      question: 'Which prerequisite is strictly required before running Binary Search?',
      options: [
        'The array must have even length',
        'The array must be sorted',
        'All elements must be positive',
        'No duplicate values allowed',
      ],
      correctIndex: 1,
      explanation:
          'Binary Search eliminates half the array per step, which only works when elements are sorted.',
    ),
    QuizQuestion(
      id: 'q_graphs_easy_1',
      order: 5,
      topicId: 'graphs',
      topic: 'Graph Algorithms',
      category: 'Algorithms',
      difficulty: QuizDifficulty.easy,
      questionType: 'conceptual',
      question: 'Which auxiliary data structure is standard for Breadth-First Search (BFS)?',
      options: ['Stack', 'Priority Queue', 'FIFO Queue', 'Hash Set only'],
      correctIndex: 2,
      explanation:
          'BFS explores neighbors level-by-level using a First-In, First-Out (FIFO) Queue.',
    ),

    // ==================== MEDIUM ====================
    QuizQuestion(
      id: 'q_trees_med_1',
      order: 6,
      topicId: 'trees',
      topic: 'Trees',
      category: 'Data Structures',
      difficulty: QuizDifficulty.medium,
      questionType: 'code_trace',
      question: 'What will `out` contain after calling `traverse` on a BST built from [40, 20, 60, 10, 30]?',
      codeSnippet: '''void traverse(TreeNode? root, List<int> out) {
  if (root == null) return;
  traverse(root.left, out);
  out.add(root.val);
  traverse(root.right, out);
}''',
      options: [
        '[40, 20, 10, 30, 60]',
        '[10, 20, 30, 40, 60]',
        '[10, 30, 20, 60, 40]',
        '[60, 40, 30, 20, 10]',
      ],
      correctIndex: 1,
      explanation:
          'Left → Root → Right is an In-Order traversal, which always visits BST nodes in ascending sorted order.',
    ),
    QuizQuestion(
      id: 'q_sorting_med_1',
      order: 7,
      topicId: 'sorting',
      topic: 'Sorting',
      category: 'Algorithms',
      difficulty: QuizDifficulty.medium,
      questionType: 'complexity_trap',
      question: 'What is the best-case time complexity of Insertion Sort on an already sorted array?',
      options: ['O(1)', 'O(log n)', 'O(n)', 'O(n²)'],
      correctIndex: 2,
      explanation:
          'When the array is already sorted, the inner while-loop never swaps, resulting in O(n) comparisons.',
    ),
    QuizQuestion(
      id: 'q_searching_med_1',
      order: 8,
      topicId: 'searching',
      topic: 'Searching',
      category: 'Algorithms',
      difficulty: QuizDifficulty.medium,
      questionType: 'code_trace',
      question: 'Why is `mid = low + (high - low) ~/ 2` preferred over `(low + high) ~/ 2`?',
      options: [
        'It executes faster on modern CPUs',
        'It prevents integer overflow when low + high exceeds max int',
        'It handles negative array indices',
        'It avoids division by zero',
      ],
      correctIndex: 1,
      explanation:
          'In fixed-width integer languages (C++, Java), `low + high` can overflow; `low + (high - low) ~/ 2` stays safely within bounds.',
    ),
    QuizQuestion(
      id: 'q_stacks_med_1',
      order: 9,
      topicId: 'stacks',
      topic: 'Stacks',
      category: 'Data Structures',
      difficulty: QuizDifficulty.medium,
      questionType: 'code_trace',
      question: 'What does this stack-based function return for input `"({[]})"`?',
      codeSnippet: '''bool isValid(String s) {
  final stack = <String>[];
  const pairs = {')': '(', ']': '[', '}': '{'};
  for (final ch in s.split('')) {
    if (pairs.containsValue(ch)) {
      stack.add(ch);
    } else if (stack.isEmpty || stack.removeLast() != pairs[ch]) {
      return false;
    }
  }
  return stack.isEmpty;
}''',
      options: [
        'true',
        'false',
        'Throws RangeError',
        'true only if length is odd',
      ],
      correctIndex: 0,
      explanation:
          'Every closing bracket matches the most recently opened bracket on top of the stack, leaving the stack empty.',
    ),
    QuizQuestion(
      id: 'q_dp_med_1',
      order: 10,
      topicId: 'dp',
      topic: 'Dynamic Programming',
      category: 'Algorithms',
      difficulty: QuizDifficulty.medium,
      questionType: 'complexity_trap',
      question: 'What is the time and space complexity of Bottom-Up Fibonacci Tabulation?',
      options: [
        'Time: O(2ⁿ), Space: O(n)',
        'Time: O(n), Space: O(n)',
        'Time: O(n log n), Space: O(1)',
        'Time: O(n²), Space: O(n)',
      ],
      correctIndex: 1,
      explanation:
          'Filling a 1D DP table of size n+1 takes a single O(n) loop and O(n) auxiliary memory.',
    ),
    QuizQuestion(
      id: 'q_arrays_med_1',
      order: 11,
      topicId: 'arrays',
      topic: 'Arrays',
      category: 'Data Structures',
      difficulty: QuizDifficulty.medium,
      questionType: 'complexity_trap',
      question: 'Why is appending to a Dynamic Array (Dart List) described as "Amortized O(1)"?',
      options: [
        'Because arrays never run out of capacity',
        'Occasional O(n) resizes are spread across many O(1) appends',
        'Inserting at index 0 is also O(1)',
        'It uses a linked list internally',
      ],
      correctIndex: 1,
      explanation:
          'Doubling capacity during rare resize operations averages out to O(1) cost per append over n insertions.',
    ),

    // ==================== HARD ====================
    QuizQuestion(
      id: 'q_trees_hard_1',
      order: 12,
      topicId: 'trees',
      topic: 'Trees',
      category: 'Data Structures',
      difficulty: QuizDifficulty.hard,
      questionType: 'complexity_trap',
      question:
          'What happens if you insert sorted keys [1, 2, 3, 4, 5, 6] into an unbalanced BST and search for 6?',
      options: [
        'Search takes O(log n) because BSTs self-balance',
        'Search degenerates to O(n) because the tree forms a right-skewed chain',
        'Duplicate keys throw an exception',
        'Root automatically rotates to 3',
      ],
      correctIndex: 1,
      explanation:
          'Without self-balancing (AVL/Red-Black), sorted insertions create a linked list of height n, degrading search to O(n).',
    ),
    QuizQuestion(
      id: 'q_linked_list_hard_1',
      order: 13,
      topicId: 'linked_list',
      topic: 'Linked List',
      category: 'Data Structures',
      difficulty: QuizDifficulty.hard,
      questionType: 'spot_the_bug',
      question: 'Identify the subtle pointer bug in this Linked List reversal function:',
      codeSnippet: '''Node? reverse(Node? head) {
  Node? prev;
  Node? curr = head;
  while (curr != null) {
    curr.next = prev;
    prev = curr;
    curr = curr.next;
  }
  return prev;
}''',
      options: [
        'It returns `prev` instead of `curr`',
        'Overwriting `curr.next` before saving `nextTemp` loses the rest of the list',
        'The loop condition should be `curr.next != null`',
        'There is no bug; it reverses properly',
      ],
      correctIndex: 1,
      explanation:
          'Setting `curr.next = prev` first causes `curr = curr.next` to jump backward to `prev` instead of advancing forward.',
    ),
    QuizQuestion(
      id: 'q_graphs_hard_1',
      order: 14,
      topicId: 'graphs',
      topic: 'Graph Algorithms',
      category: 'Algorithms',
      difficulty: QuizDifficulty.hard,
      questionType: 'complexity_trap',
      question:
          'In a connected graph with V vertices and E edges, what is the worst-case time complexity of DFS using an adjacency list?',
      options: ['O(V)', 'O(E)', 'O(V + E)', 'O(V × E)'],
      correctIndex: 2,
      explanation:
          'Each vertex is visited once O(V) and every edge in the adjacency lists is inspected at most twice O(E), totaling O(V + E).',
    ),
    QuizQuestion(
      id: 'q_dp_hard_1',
      order: 15,
      topicId: 'dp',
      topic: 'Dynamic Programming',
      category: 'Algorithms',
      difficulty: QuizDifficulty.hard,
      questionType: 'complexity_trap',
      question:
          'You have coins [1, 3, 4] and want the minimum coins to make amount 6. What does a Greedy choice vs. DP return?',
      options: [
        'Both return 2 coins',
        'Greedy picks 4+1+1 (3 coins), while DP finds optimal 3+3 (2 coins)',
        'Greedy picks 3+3 (2 coins), while DP returns 3 coins',
        'Neither can solve amount 6',
      ],
      correctIndex: 1,
      explanation:
          'Coin Change lacks the greedy-choice property for arbitrary coin sets; DP evaluates all subproblems to find 3 + 3 = 2 coins.',
    ),
    QuizQuestion(
      id: 'q_sorting_hard_1',
      order: 16,
      topicId: 'sorting',
      topic: 'Sorting',
      category: 'Algorithms',
      difficulty: QuizDifficulty.hard,
      questionType: 'complexity_trap',
      question:
          'Which sorting algorithm is NOT in-place in its standard array implementation and requires O(n) auxiliary space?',
      options: ['Heap Sort', 'Insertion Sort', 'Merge Sort', 'Selection Sort'],
      correctIndex: 2,
      explanation:
          'Standard array Merge Sort allocates a temporary O(n) buffer while merging two sorted subarrays.',
    ),
  ];
}