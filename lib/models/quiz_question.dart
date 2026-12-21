/// Difficulty levels for tiered DSA quiz questions.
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

/// Represents a single DSA quiz question stored in `quizzes/{questionId}`.
/// Code-based questions store both `python` and `cpp` snippets (no Dart).
class QuizQuestion {
  final String id;
  final int order;
  final String topicId;
  final String topic;
  final QuizDifficulty difficulty;
  final String questionType; // 'conceptual', 'code_trace', 'spot_the_bug', 'complexity_trap'
  final String question;
  final Map<String, String>? codeSnippets; // keys: 'python', 'cpp'
  final List<String> options;
  final int correctIndex;
  final String explanation;

  const QuizQuestion({
    required this.id,
    this.order = 99,
    required this.topicId,
    required this.topic,
    required this.difficulty,
    required this.questionType,
    required this.question,
    this.codeSnippets,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  /// Backward-compatible getter returning the Python snippet (or C++ fallback).
  String? get codeSnippet {
    final snippets = codeSnippets;
    if (snippets == null || snippets.isEmpty) return null;
    return snippets['python'] ?? snippets['cpp'];
  }

  /// Returns the code snippet for the requested language (`python` or `cpp`).
  String? snippetFor(String language) {
    final snippets = codeSnippets;
    if (snippets == null || snippets.isEmpty) return null;
    return snippets[language] ?? codeSnippet;
  }

  bool get hasMultiLanguageCode =>
      codeSnippets != null &&
      codeSnippets!.containsKey('python') &&
      codeSnippets!.containsKey('cpp');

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
        'difficulty': difficulty.label,
        'questionType': questionType,
        'question': question,
        'codeSnippet': codeSnippet,
        'codeSnippets': codeSnippets,
        'options': options,
        'correctIndex': correctIndex,
        'explanation': explanation,
      };

  /// Reconstructs a QuizQuestion from Firestore, keeping only `python` and
  /// `cpp` snippets and falling back to bundled defaults for legacy Dart docs.
  factory QuizQuestion.fromMap(String docId, Map<String, dynamic> map) {
    final resolvedId = (map['id'] as String?) ?? docId;
    final fallback = DefaultQuizzesRepository.findDefaultById(resolvedId);

    final Map<String, String> parsedSnippets = {};
    final rawSnippets = map['codeSnippets'];
    if (rawSnippets is Map) {
      rawSnippets.forEach((key, value) {
        final k = key.toString().toLowerCase();
        if ((k == 'python' || k == 'cpp') &&
            value != null &&
            value.toString().trim().isNotEmpty) {
          parsedSnippets[k] = value.toString();
        }
      });
    }

    if (fallback?.codeSnippets != null) {
      for (final entry in fallback!.codeSnippets!.entries) {
        parsedSnippets.putIfAbsent(entry.key, () => entry.value);
      }
    } else if (parsedSnippets.isEmpty) {
      final legacySingle = (map['codeSnippet'] as String?) ?? '';
      if (legacySingle.trim().isNotEmpty) {
        parsedSnippets['python'] = legacySingle;
      }
    }

    return QuizQuestion(
      id: resolvedId,
      order: (map['order'] as num?)?.toInt() ?? fallback?.order ?? 99,
      topicId: (map['topicId'] as String?) ?? fallback?.topicId ?? 'arrays',
      topic: (map['topic'] as String?) ?? fallback?.topic ?? 'Arrays',
      difficulty: QuizDifficulty.fromString(map['difficulty'] as String?),
      questionType: (map['questionType'] as String?) ??
          fallback?.questionType ??
          'conceptual',
      question: (map['question'] as String?) ?? fallback?.question ?? '',
      codeSnippets: parsedSnippets.isEmpty ? null : parsedSnippets,
      options: List<String>.from(map['options'] ?? fallback?.options ?? const []),
      correctIndex: (map['correctIndex'] as num?)?.toInt() ??
          fallback?.correctIndex ??
          0,
      explanation:
          (map['explanation'] as String?) ?? fallback?.explanation ?? '',
    );
  }
}

/// Curated 16-question DSA bank (2 per topic) using Python and C++ only.
/// Used for offline fallback and one-time Firestore seeding (`quizzes/{id}`).
class DefaultQuizzesRepository {
  static QuizQuestion? findDefaultById(String id) {
    for (final q in defaultQuestions) {
      if (q.id == id) return q;
    }
    return null;
  }

  static const List<QuizQuestion> defaultQuestions = [
    // ==================== ARRAYS ====================
    QuizQuestion(
      id: 'q_arrays_1',
      order: 1,
      topicId: 'arrays',
      topic: 'Arrays',
      difficulty: QuizDifficulty.easy,
      questionType: 'conceptual',
      question:
          'Why does accessing an element by index (`arr[i]`) run in O(1) time in an array?',
      options: [
        'Elements are always sorted in ascending order',
        'Contiguous memory allows direct address calculation',
        'Arrays internally maintain a hash table of indices',
        'The CPU stores the entire array inside one register',
      ],
      correctIndex: 1,
      explanation:
          'Because array slots are equal-sized and laid out contiguously in RAM, the address of index i is simply base_address + i * element_size.',
    ),
    QuizQuestion(
      id: 'q_arrays_2',
      order: 2,
      topicId: 'arrays',
      topic: 'Arrays',
      difficulty: QuizDifficulty.medium,
      questionType: 'code_trace',
      question: 'What value is printed after these dynamic array operations?',
      codeSnippets: {
        'python': '''nums = [10, 20, 30, 40]
nums.insert(1, 99)
nums.pop(3)
print(nums[2])''',
        'cpp': '''vector<int> nums = {10, 20, 30, 40};
nums.insert(nums.begin() + 1, 99);
nums.erase(nums.begin() + 3);
cout << nums[2];''',
      },
      options: ['99', '20', '30', '40'],
      correctIndex: 1,
      explanation:
          'Inserting 99 at index 1 gives [10, 99, 20, 30, 40]. Removing index 3 drops 30, leaving [10, 99, 20, 40], so index 2 is 20.',
    ),

    // ==================== LINKED LIST ====================
    QuizQuestion(
      id: 'q_ll_1',
      order: 3,
      topicId: 'linked_list',
      topic: 'Linked List',
      difficulty: QuizDifficulty.easy,
      questionType: 'complexity_trap',
      question:
          'What is the time complexity of inserting a node at the head of a singly linked list when you already have the head pointer?',
      options: ['O(1)', 'O(log n)', 'O(n)', 'O(n²)'],
      correctIndex: 0,
      explanation:
          'You only point the new node to the current head and reassign head—no shifting or traversal required.',
    ),
    QuizQuestion(
      id: 'q_ll_2',
      order: 4,
      topicId: 'linked_list',
      topic: 'Linked List',
      difficulty: QuizDifficulty.medium,
      questionType: 'spot_the_bug',
      question: 'What bug breaks this iterative linked list reversal?',
      codeSnippets: {
        'python': '''def reverse_list(head):
    prev, curr = None, head
    while curr:
        curr.next = prev
        nxt = curr.next
        prev = curr
        curr = nxt
    return prev''',
        'cpp': '''ListNode* reverseList(ListNode* head) {
    ListNode* prev = nullptr;
    ListNode* curr = head;
    while (curr != nullptr) {
        curr->next = prev;
        ListNode* nxt = curr->next;
        prev = curr;
        curr = nxt;
    }
    return prev;
}''',
      },
      options: [
        'Loop condition should check only the tail node',
        'The next pointer is overwritten before being saved',
        'It should return head instead of prev',
        'prev must be initialized to head',
      ],
      correctIndex: 1,
      explanation:
          'Save nxt = curr.next (or curr->next) before setting it to prev; otherwise the reference to the remainder of the list is lost immediately.',
    ),

    // ==================== STACKS ====================
    QuizQuestion(
      id: 'q_stacks_1',
      order: 5,
      topicId: 'stacks',
      topic: 'Stacks',
      difficulty: QuizDifficulty.easy,
      questionType: 'conceptual',
      question: 'Which ordering principle governs a Stack data structure?',
      options: [
        'FIFO (First-In, First-Out)',
        'LIFO (Last-In, First-Out)',
        'Sorted priority order',
        'Random access order',
      ],
      correctIndex: 1,
      explanation:
          'A Stack removes the most recently added item first—Last-In, First-Out (LIFO).',
    ),
    QuizQuestion(
      id: 'q_stacks_2',
      order: 6,
      topicId: 'stacks',
      topic: 'Stacks',
      difficulty: QuizDifficulty.medium,
      questionType: 'code_trace',
      question: 'What value is printed at the end of these stack operations?',
      codeSnippets: {
        'python': '''st = []
st.append(3)
st.append(7)
st.append(2)
st.pop()
st.append(9)
st.pop()
print(st[-1])''',
        'cpp': '''stack<int> st;
st.push(3);
st.push(7);
st.push(2);
st.pop();
st.push(9);
st.pop();
cout << st.top();''',
      },
      options: ['3', '7', '2', '9'],
      correctIndex: 1,
      explanation:
          'After pushing 3, 7, 2 the first pop removes 2. Pushing 9 puts 9 on top, the second pop removes 9, leaving 7 at the top.',
    ),

    // ==================== TREES ====================
    QuizQuestion(
      id: 'q_trees_1',
      order: 7,
      topicId: 'trees',
      topic: 'Trees',
      difficulty: QuizDifficulty.easy,
      questionType: 'conceptual',
      question:
          'Which traversal visits a Binary Search Tree (BST) with unique keys in strictly ascending order?',
      options: [
        'Pre-Order (Root-Left-Right)',
        'In-Order (Left-Root-Right)',
        'Post-Order (Left-Right-Root)',
        'Level-Order (BFS)',
      ],
      correctIndex: 1,
      explanation:
          'Because every left subtree holds smaller keys and every right subtree holds larger keys, Left-Root-Right produces sorted output.',
    ),
    QuizQuestion(
      id: 'q_trees_2',
      order: 8,
      topicId: 'trees',
      topic: 'Trees',
      difficulty: QuizDifficulty.hard,
      questionType: 'complexity_trap',
      question:
          'If you insert sorted numbers [1, 2, 3, ..., n] into a plain (unbalanced) BST, what is the worst-case search complexity for n?',
      options: ['O(1)', 'O(log n)', 'O(n)', 'O(n log n)'],
      correctIndex: 2,
      explanation:
          'Sorted insertions create a completely right-skewed chain of height n (essentially a linked list), degrading search to O(n).',
    ),

    // ==================== SORTING ====================
    QuizQuestion(
      id: 'q_sorting_1',
      order: 9,
      topicId: 'sorting',
      topic: 'Sorting',
      difficulty: QuizDifficulty.easy,
      questionType: 'complexity_trap',
      question:
          'Which sorting algorithm guarantees O(n log n) time complexity even in the worst case?',
      options: ['Bubble Sort', 'Selection Sort', 'Insertion Sort', 'Merge Sort'],
      correctIndex: 3,
      explanation:
          'Merge Sort always splits the array in half and merges in O(n), giving O(n log n) in best, average, and worst cases.',
    ),
    QuizQuestion(
      id: 'q_sorting_2',
      order: 10,
      topicId: 'sorting',
      topic: 'Sorting',
      difficulty: QuizDifficulty.medium,
      questionType: 'code_trace',
      question:
          'What is the array immediately after the first outer loop pass (i = 0) of this Bubble Sort?',
      codeSnippets: {
        'python': '''arr = [5, 1, 4, 2]
for i in range(len(arr) - 1):
    for j in range(len(arr) - i - 1):
        if arr[j] > arr[j + 1]:
            arr[j], arr[j + 1] = arr[j + 1], arr[j]''',
        'cpp': '''vector<int> arr = {5, 1, 4, 2};
int n = arr.size();
for (int i = 0; i < n - 1; i++) {
    for (int j = 0; j < n - i - 1; j++) {
        if (arr[j] > arr[j + 1]) {
            swap(arr[j], arr[j + 1]);
        }
    }
}''',
      },
      options: [
        '[1, 2, 4, 5]',
        '[1, 4, 2, 5]',
        '[1, 5, 4, 2]',
        '[4, 1, 2, 5]',
      ],
      correctIndex: 1,
      explanation:
          'Pass i = 0 swaps (5,1) -> [1,5,4,2], then (5,4) -> [1,4,5,2], then (5,2) -> [1,4,2,5]. The largest value bubbles to the end.',
    ),

    // ==================== SEARCHING ====================
    QuizQuestion(
      id: 'q_searching_1',
      order: 11,
      topicId: 'searching',
      topic: 'Searching',
      difficulty: QuizDifficulty.easy,
      questionType: 'conceptual',
      question:
          'What precondition must hold for standard Binary Search to return accurate results?',
      options: [
        'The array length must be a power of 2',
        'The array must contain only positive numbers',
        'The array must be sorted',
        'The array must contain no duplicate values',
      ],
      correctIndex: 2,
      explanation:
          'Binary Search discards half the search space based on ordering; unsorted data invalidates that assumption.',
    ),
    QuizQuestion(
      id: 'q_searching_2',
      order: 12,
      topicId: 'searching',
      topic: 'Searching',
      difficulty: QuizDifficulty.hard,
      questionType: 'spot_the_bug',
      question:
          'Why does this Binary Search fail to find the target in a 1-element array such as [5] with target = 5?',
      codeSnippets: {
        'python': '''def binary_search(arr, target):
    low, high = 0, len(arr) - 1
    while low < high:
        mid = low + (high - low) // 2
        if arr[mid] == target:
            return mid
        elif arr[mid] < target:
            low = mid + 1
        else:
            high = mid - 1
    return -1''',
        'cpp': '''int binarySearch(const vector<int>& arr, int target) {
    int low = 0, high = (int)arr.size() - 1;
    while (low < high) {
        int mid = low + (high - low) / 2;
        if (arr[mid] == target) return mid;
        if (arr[mid] < target) low = mid + 1;
        else high = mid - 1;
    }
    return -1;
}''',
      },
      options: [
        'mid should be computed as (low + high) * 2',
        'The loop condition should be low <= high',
        'low should be updated to mid - 1',
        'It should return 0 instead of -1 when missing',
      ],
      correctIndex: 1,
      explanation:
          'When low == high, there is still one unchecked candidate at index low. Using low < high skips it and returns -1.',
    ),

    // ==================== GRAPHS ====================
    QuizQuestion(
      id: 'q_graphs_1',
      order: 13,
      topicId: 'graphs',
      topic: 'Graph Algorithms',
      difficulty: QuizDifficulty.easy,
      questionType: 'conceptual',
      question:
          'Which auxiliary data structure powers Breadth-First Search (BFS) to guarantee shortest paths in unweighted graphs?',
      options: [
        'Stack (LIFO)',
        'Queue (FIFO)',
        'Unordered hash map only',
        'Reversed linked list',
      ],
      correctIndex: 1,
      explanation:
          'A FIFO Queue explores vertices in expanding distance layers from the source, so the first visit is along a shortest unweighted path.',
    ),
    QuizQuestion(
      id: 'q_graphs_2',
      order: 14,
      topicId: 'graphs',
      topic: 'Graph Algorithms',
      difficulty: QuizDifficulty.hard,
      questionType: 'spot_the_bug',
      question:
          'What happens if you run this traversal on a graph with a cycle (such as A → B → A)?',
      codeSnippets: {
        'python': '''def dfs(graph, start):
    stack = [start]
    order = []
    while stack:
        node = stack.pop()
        order.append(node)
        for neighbor in graph.get(node, []):
            stack.append(neighbor)
    return order''',
        'cpp': '''vector<string> dfs(unordered_map<string, vector<string>>& graph, const string& start) {
    stack<string> st;
    st.push(start);
    vector<string> order;
    while (!st.empty()) {
        string node = st.top();
        st.pop();
        order.push_back(node);
        for (const string& neighbor : graph[node]) {
            st.push(neighbor);
        }
    }
    return order;
}''',
      },
      options: [
        'It automatically finds the shortest cycle',
        'It loops indefinitely because there is no visited set',
        'It visits only leaf vertices',
        'It terminates immediately on the first pop',
      ],
      correctIndex: 1,
      explanation:
          'Without tracking visited nodes, A pushes B and B pushes A forever, resulting in an infinite loop (and unbounded memory growth).',
    ),

    // ==================== DYNAMIC PROGRAMMING ====================
    QuizQuestion(
      id: 'q_dp_1',
      order: 15,
      topicId: 'dp',
      topic: 'Dynamic Programming',
      difficulty: QuizDifficulty.medium,
      questionType: 'complexity_trap',
      question:
          'How does naive recursive Fibonacci compare in time complexity to bottom-up DP tabulation?',
      options: [
        'O(n²) vs O(n)',
        'O(2ⁿ) vs O(n)',
        'O(n log n) vs O(log n)',
        'O(n!) vs O(n²)',
      ],
      correctIndex: 1,
      explanation:
          'Naive recursion recomputes overlapping subproblems exponentially in O(2ⁿ); tabulation computes each state once in O(n).',
    ),
    QuizQuestion(
      id: 'q_dp_2',
      order: 16,
      topicId: 'dp',
      topic: 'Dynamic Programming',
      difficulty: QuizDifficulty.hard,
      questionType: 'code_trace',
      question: 'What value does solve(5) return?',
      codeSnippets: {
        'python': '''def solve(n):
    if n <= 2:
        return n
    dp = [0] * (n + 1)
    dp[1], dp[2] = 1, 2
    for i in range(3, n + 1):
        dp[i] = dp[i - 1] + dp[i - 2]
    return dp[n]''',
        'cpp': '''int solve(int n) {
    if (n <= 2) return n;
    vector<int> dp(n + 1, 0);
    dp[1] = 1;
    dp[2] = 2;
    for (int i = 3; i <= n; i++) {
        dp[i] = dp[i - 1] + dp[i - 2];
    }
    return dp[n];
}''',
      },
      options: ['5', '7', '8', '13'],
      correctIndex: 2,
      explanation:
          'With dp[1] = 1 and dp[2] = 2: dp[3] = 3, dp[4] = 5, and dp[5] = 8.',
    ),
  ];
}