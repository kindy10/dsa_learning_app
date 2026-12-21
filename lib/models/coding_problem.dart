/// Difficulty levels for coding challenges.
enum ProblemDifficulty {
  easy('Easy'),
  medium('Medium'),
  hard('Hard');

  final String label;
  const ProblemDifficulty(this.label);

  static ProblemDifficulty fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'medium':
        return ProblemDifficulty.medium;
      case 'hard':
        return ProblemDifficulty.hard;
      default:
        return ProblemDifficulty.easy;
    }
  }
}

/// Completion state for a student's progress on a specific coding problem.
enum SubmissionStatus {
  unsolved('unsolved'),
  attempted('attempted'),
  solved('solved');

  final String value;
  const SubmissionStatus(this.value);

  static SubmissionStatus fromString(String? raw) {
    switch (raw?.toLowerCase()) {
      case 'solved':
        return SubmissionStatus.solved;
      case 'attempted':
        return SubmissionStatus.attempted;
      default:
        return SubmissionStatus.unsolved;
    }
  }
}

/// Illustrative example shown on the Description tab.
class ProblemExample {
  final String input;
  final String output;
  final String explanation;

  const ProblemExample({
    required this.input,
    required this.output,
    required this.explanation,
  });

  Map<String, dynamic> toMap() => {
        'input': input,
        'output': output,
        'explanation': explanation,
      };

  factory ProblemExample.fromMap(Map<String, dynamic> map) => ProblemExample(
        input: (map['input'] as String?) ?? '',
        output: (map['output'] as String?) ?? '',
        explanation: (map['explanation'] as String?) ?? '',
      );
}

/// Single test case executed during Run (visible) or Submit (visible + hidden).
class TestCase {
  final String input;
  final String expectedOutput;
  final bool isHidden;

  const TestCase({
    required this.input,
    required this.expectedOutput,
    this.isHidden = false,
  });

  Map<String, dynamic> toMap() => {
        'input': input,
        'expectedOutput': expectedOutput,
        'isHidden': isHidden,
      };

  factory TestCase.fromMap(Map<String, dynamic> map) => TestCase(
        input: (map['input'] as String?) ?? '',
        expectedOutput: (map['expectedOutput'] as String?) ?? '',
        isHidden: (map['isHidden'] as bool?) ?? false,
      );
}

/// Optimal editorial explanation, Big-O breakdown, and multi-language
/// reference solutions (`python`, `cpp`).
class ProblemEditorial {
  final String approach;
  final String timeComplexity;
  final String spaceComplexity;
  final Map<String, String> solutionCodes; // keys: 'python', 'cpp'

  const ProblemEditorial({
    required this.approach,
    required this.timeComplexity,
    required this.spaceComplexity,
    required this.solutionCodes,
  });

  /// Backward-compatible getter returning the Python reference solution.
  String get solutionCode =>
      solutionCodes['python'] ??
      (solutionCodes.isNotEmpty ? solutionCodes.values.first : '');

  /// Returns the editorial solution for the requested language (`python`, `cpp`).
  String solutionFor(String language) =>
      solutionCodes[language] ?? solutionCode;

  Map<String, dynamic> toMap() => {
        'approach': approach,
        'timeComplexity': timeComplexity,
        'spaceComplexity': spaceComplexity,
        'solutionCode': solutionCode,
        'solutionCodes': solutionCodes,
      };

  factory ProblemEditorial.fromMap(
    Map<String, dynamic> map, {
    ProblemEditorial? fallback,
  }) {
    final Map<String, String> parsedSolutions = {};
    final rawSolutions = map['solutionCodes'];
    if (rawSolutions is Map) {
      rawSolutions.forEach((key, value) {
        final k = key.toString().toLowerCase();
        if ((k == 'python' || k == 'cpp') &&
            value != null &&
            value.toString().trim().isNotEmpty) {
          parsedSolutions[k] = value.toString();
        }
      });
    }

    final legacyPython = (map['solutionCode'] as String?) ?? '';
    if (legacyPython.trim().isNotEmpty &&
        !parsedSolutions.containsKey('python')) {
      parsedSolutions['python'] = legacyPython;
    }

    if (fallback != null) {
      for (final entry in fallback.solutionCodes.entries) {
        parsedSolutions.putIfAbsent(entry.key, () => entry.value);
      }
    }

    return ProblemEditorial(
      approach: (map['approach'] as String?) ?? fallback?.approach ?? '',
      timeComplexity:
          (map['timeComplexity'] as String?) ?? fallback?.timeComplexity ?? '',
      spaceComplexity:
          (map['spaceComplexity'] as String?) ?? fallback?.spaceComplexity ?? '',
      solutionCodes: parsedSolutions,
    );
  }
}

/// Complete NeetCode-style coding problem stored in `problems/{problemId}`.
class CodingProblem {
  final String id;
  final int order;
  final String topicId;
  final String topicTitle;
  final String title;
  final ProblemDifficulty difficulty;
  final String statement;
  final List<ProblemExample> examples;
  final List<String> constraints;
  final List<String> hints;
  final Map<String, String> starterCode; // keys: 'python', 'cpp'
  final List<TestCase> testCases;
  final List<String> validationTokens;
  final ProblemEditorial editorial;

  const CodingProblem({
    required this.id,
    required this.order,
    required this.topicId,
    required this.topicTitle,
    required this.title,
    required this.difficulty,
    required this.statement,
    required this.examples,
    required this.constraints,
    required this.hints,
    required this.starterCode,
    required this.testCases,
    required this.validationTokens,
    required this.editorial,
  });

  List<TestCase> get visibleTestCases =>
      testCases.where((t) => !t.isHidden).toList();

  Map<String, dynamic> toMap() => {
        'id': id,
        'order': order,
        'topicId': topicId,
        'topicTitle': topicTitle,
        'title': title,
        'difficulty': difficulty.label,
        'statement': statement,
        'examples': examples.map((e) => e.toMap()).toList(),
        'constraints': constraints,
        'hints': hints,
        'starterCode': starterCode,
        'testCases': testCases.map((t) => t.toMap()).toList(),
        'validationTokens': validationTokens,
        'editorial': editorial.toMap(),
      };

  /// Reconstructs a CodingProblem from Firestore, restricting languages to
  /// `python` and `cpp` and filling any missing defaults from local data.
  factory CodingProblem.fromMap(String docId, Map<String, dynamic> map) {
    final resolvedId = (map['id'] as String?) ?? docId;
    final fallback = DefaultProblemsRepository.findDefaultById(resolvedId);
    final rawExamples = (map['examples'] as List<dynamic>?) ?? [];
    final rawTests = (map['testCases'] as List<dynamic>?) ?? [];
    final rawStarter = (map['starterCode'] as Map?) ?? {};
    final rawEditorial = (map['editorial'] as Map?) ?? {};

    final Map<String, String> parsedStarter = {};
    rawStarter.forEach((k, v) {
      final key = k.toString().toLowerCase();
      if ((key == 'python' || key == 'cpp') &&
          v != null &&
          v.toString().trim().isNotEmpty) {
        parsedStarter[key] = v.toString();
      }
    });

    if (fallback != null) {
      for (final entry in fallback.starterCode.entries) {
        parsedStarter.putIfAbsent(entry.key, () => entry.value);
      }
    }

    return CodingProblem(
      id: resolvedId,
      order: (map['order'] as num?)?.toInt() ?? 99,
      topicId: (map['topicId'] as String?) ?? 'arrays',
      topicTitle: (map['topicTitle'] as String?) ?? 'Arrays',
      title: (map['title'] as String?) ?? '',
      difficulty: ProblemDifficulty.fromString(map['difficulty'] as String?),
      statement: (map['statement'] as String?) ?? '',
      examples: rawExamples
          .whereType()
          .map((m) => ProblemExample.fromMap(Map<String, dynamic>.from(m)))
          .toList(),
      constraints: List<String>.from(map['constraints'] ?? const []),
      hints: List<String>.from(map['hints'] ?? const []),
      starterCode: parsedStarter,
      testCases: rawTests
          .whereType()
          .map((m) => TestCase.fromMap(Map<String, dynamic>.from(m)))
          .toList(),
      validationTokens: List<String>.from(map['validationTokens'] ?? const []),
      editorial: ProblemEditorial.fromMap(
        Map<String, dynamic>.from(rawEditorial),
        fallback: fallback?.editorial,
      ),
    );
  }
}

/// Per-user saved progress stored at `users/{uid}/submissions/{problemId}`.
class ProblemSubmission {
  final String problemId;
  final SubmissionStatus status;
  final String language;
  final String lastCode;
  final int runtimeMs;
  final int attemptsCount;

  const ProblemSubmission({
    required this.problemId,
    required this.status,
    required this.language,
    required this.lastCode,
    this.runtimeMs = 0,
    this.attemptsCount = 0,
  });

  Map<String, dynamic> toMap() => {
        'problemId': problemId,
        'status': status.value,
        'language': language,
        'lastCode': lastCode,
        'runtimeMs': runtimeMs,
        'attemptsCount': attemptsCount,
      };

  factory ProblemSubmission.fromMap(String docId, Map<String, dynamic> map) {
    final rawLang = ((map['language'] as String?) ?? 'python').toLowerCase();
    final safeLang = (rawLang == 'python' || rawLang == 'cpp')
        ? rawLang
        : 'python';

    return ProblemSubmission(
      problemId: (map['problemId'] as String?) ?? docId,
      status: SubmissionStatus.fromString(map['status'] as String?),
      language: safeLang,
      lastCode: (map['lastCode'] as String?) ?? '',
      runtimeMs: (map['runtimeMs'] as num?)?.toInt() ?? 0,
      attemptsCount: (map['attemptsCount'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Outcome of a single test case execution.
class TestCaseResult {
  final TestCase testCase;
  final bool passed;
  final String actualOutput;
  final String? errorMessage;

  const TestCaseResult({
    required this.testCase,
    required this.passed,
    required this.actualOutput,
    this.errorMessage,
  });
}

/// Aggregate verdict returned by CodeRunnerRepository after Run or Submit.
class ExecutionResult {
  final String verdict;
  final bool isAccepted;
  final bool isLocalDryRun;
  final int runtimeMs;
  final List<TestCaseResult> caseResults;
  final String summaryMessage;

  const ExecutionResult({
    required this.verdict,
    required this.isAccepted,
    required this.isLocalDryRun,
    required this.runtimeMs,
    required this.caseResults,
    required this.summaryMessage,
  });

  int get passedCount => caseResults.where((r) => r.passed).length;
}

/// Curated NeetCode-style problem bank (Python & C++) used for offline
/// fallback and one-time Firestore seeding (`problems/{id}`).
class DefaultProblemsRepository {
  static CodingProblem? findDefaultById(String id) {
    for (final problem in defaultProblems) {
      if (problem.id == id) return problem;
    }
    return null;
  }

  static const List<CodingProblem> defaultProblems = [
    CodingProblem(
      id: 'two_sum',
      order: 1,
      topicId: 'arrays',
      topicTitle: 'Arrays',
      title: 'Two Sum',
      difficulty: ProblemDifficulty.easy,
      statement:
          'Given an array of integers `nums` and an integer `target`, return the indices of the two numbers such that they add up to `target`.\n\nYou may assume that each input has exactly one solution, and you may not use the same element twice.',
      examples: [
        ProblemExample(
          input: 'nums = [2, 7, 11, 15], target = 9',
          output: '[0, 1]',
          explanation: 'Because nums[0] + nums[1] == 9, return [0, 1].',
        ),
        ProblemExample(
          input: 'nums = [3, 2, 4], target = 6',
          output: '[1, 2]',
          explanation: 'nums[1] + nums[2] == 6.',
        ),
      ],
      constraints: [
        '2 <= nums.length <= 10^4',
        '-10^9 <= nums[i], target <= 10^9',
        'Only one valid answer exists.',
      ],
      hints: [
        'A brute-force nested loop checks all pairs in O(n²). Can you do better in one pass?',
        'Store each visited number and its index in a Hash Map so you can check `target - num` in O(1) time.',
      ],
      starterCode: {
        'python': '''def two_sum(nums, target):
    # Write your O(n) solution using a dictionary
    pass
''',
        'cpp': '''#include <vector>
#include <unordered_map>
using namespace std;

vector<int> twoSum(vector<int>& nums, int target) {
    // Write your O(n) solution using unordered_map
    return {};
}
''',
      },
      testCases: [
        TestCase(input: '2 7 11 15\n9', expectedOutput: '0 1'),
        TestCase(input: '3 2 4\n6', expectedOutput: '1 2'),
        TestCase(input: '3 3\n6', expectedOutput: '0 1', isHidden: true),
      ],
      validationTokens: ['for', 'target', 'return'],
      editorial: ProblemEditorial(
        approach:
            'Iterate once through `nums`, maintaining a hash map `seen[value] = index`. For every `num`, compute `diff = target - num`. If `diff` is already in `seen`, return `[seen[diff], i]`; otherwise store `seen[num] = i`.',
        timeComplexity: 'O(n)',
        spaceComplexity: 'O(n)',
        solutionCodes: {
          'python': '''def two_sum(nums, target):
    seen = {}
    for i, num in enumerate(nums):
        diff = target - num
        if diff in seen:
            return [seen[diff], i]
        seen[num] = i
    return []''',
          'cpp': '''#include <vector>
#include <unordered_map>
using namespace std;

vector<int> twoSum(vector<int>& nums, int target) {
    unordered_map<int, int> seen;
    for (int i = 0; i < (int)nums.size(); i++) {
        int diff = target - nums[i];
        if (seen.count(diff)) {
            return {seen[diff], i};
        }
        seen[nums[i]] = i;
    }
    return {};
}''',
        },
      ),
    ),
    CodingProblem(
      id: 'reverse_linked_list',
      order: 2,
      topicId: 'linked_list',
      topicTitle: 'Linked List',
      title: 'Reverse Linked List',
      difficulty: ProblemDifficulty.easy,
      statement:
          'Given the `head` of a singly linked list, reverse the list in-place and return the new head.',
      examples: [
        ProblemExample(
          input: 'head = [1, 2, 3, 4, 5]',
          output: '[5, 4, 3, 2, 1]',
          explanation: 'Every node pointer is flipped to point to its predecessor.',
        ),
      ],
      constraints: [
        'Number of nodes is in the range [0, 5000].',
        '-5000 <= Node.val <= 5000',
      ],
      hints: [
        'Maintain two pointers: `prev` (initially null) and `curr` (initially head).',
        'Before overwriting `curr.next = prev`, save `next_node = curr.next` so you do not lose the remaining list!',
      ],
      starterCode: {
        'python': '''def reverse_list(head):
    prev, curr = None, head
    # Flip pointers iteratively
    return prev
''',
        'cpp': '''ListNode* reverseList(ListNode* head) {
    ListNode* prev = nullptr;
    ListNode* curr = head;
    // Flip pointers iteratively
    return prev;
}
''',
      },
      testCases: [
        TestCase(input: '1 2 3 4 5', expectedOutput: '5 4 3 2 1'),
        TestCase(input: '1 2', expectedOutput: '2 1'),
        TestCase(input: '', expectedOutput: '', isHidden: true),
      ],
      validationTokens: ['while', 'prev', 'next'],
      editorial: ProblemEditorial(
        approach:
            'Walk the list with `prev = null` and `curr = head`. On each step, cache `nxt = curr.next`, set `curr.next = prev`, advance `prev = curr`, and advance `curr = nxt`. Return `prev`.',
        timeComplexity: 'O(n)',
        spaceComplexity: 'O(1)',
        solutionCodes: {
          'python': '''def reverse_list(head):
    prev, curr = None, head
    while curr:
        nxt = curr.next
        curr.next = prev
        prev = curr
        curr = nxt
    return prev''',
          'cpp': '''ListNode* reverseList(ListNode* head) {
    ListNode* prev = nullptr;
    ListNode* curr = head;
    while (curr != nullptr) {
        ListNode* nxt = curr->next;
        curr->next = prev;
        prev = curr;
        curr = nxt;
    }
    return prev;
}''',
        },
      ),
    ),
    CodingProblem(
      id: 'valid_parentheses',
      order: 3,
      topicId: 'stacks',
      topicTitle: 'Stacks',
      title: 'Valid Parentheses',
      difficulty: ProblemDifficulty.easy,
      statement:
          'Given a string `s` containing only `(`, `)`, `{`, `}`, `[`, and `]`, determine if the input string is valid.\n\nOpen brackets must be closed by the same type of brackets in the correct LIFO order.',
      examples: [
        ProblemExample(
          input: 's = "()[]{}"',
          output: 'true',
          explanation: 'Every bracket opens and closes cleanly.',
        ),
        ProblemExample(
          input: 's = "(]"',
          output: 'false',
          explanation: 'Mismatched closing bracket.',
        ),
      ],
      constraints: [
        '1 <= s.length <= 10^4',
        's consists only of parentheses characters.',
      ],
      hints: [
        'Push opening brackets onto a Stack.',
        'When seeing a closing bracket, check that the Stack is non-empty and its top matches the expected opening bracket.',
      ],
      starterCode: {
        'python': '''def is_valid(s: str) -> bool:
    stack = []
    # Validate brackets using LIFO stack
    return False
''',
        'cpp': '''#include <stack>
#include <string>
using namespace std;

bool isValid(string s) {
    stack<char> st;
    // Validate brackets using LIFO stack
    return false;
}
''',
      },
      testCases: [
        TestCase(input: '()[]{}', expectedOutput: 'true'),
        TestCase(input: '(]', expectedOutput: 'false'),
        TestCase(input: '({[]})', expectedOutput: 'true', isHidden: true),
      ],
      validationTokens: ['stack', 'for', 'return'],
      editorial: ProblemEditorial(
        approach:
            'Map each closing bracket to its opening pair. Push opening brackets onto a stack. For closing brackets, verify the stack is non-empty and its popped top matches the pair. At the end, return whether the stack is empty.',
        timeComplexity: 'O(n)',
        spaceComplexity: 'O(n)',
        solutionCodes: {
          'python': '''def is_valid(s: str) -> bool:
    stack = []
    pairs = {')': '(', ']': '[', '}': '{'}
    for ch in s:
        if ch in pairs:
            if not stack or stack.pop() != pairs[ch]:
                return False
        else:
            stack.append(ch)
    return not stack''',
          'cpp': '''#include <stack>
#include <string>
#include <unordered_map>
using namespace std;

bool isValid(string s) {
    stack<char> st;
    unordered_map<char, char> pairs = {
        {')', '('},
        {']', '['},
        {'}', '{'}
    };
    for (char ch : s) {
        if (pairs.count(ch)) {
            if (st.empty() || st.top() != pairs[ch]) {
                return false;
            }
            st.pop();
        } else {
            st.push(ch);
        }
    }
    return st.empty();
}''',
        },
      ),
    ),
    CodingProblem(
      id: 'max_depth_bst',
      order: 4,
      topicId: 'trees',
      topicTitle: 'Trees',
      title: 'Maximum Depth of Binary Tree',
      difficulty: ProblemDifficulty.easy,
      statement:
          'Given the `root` of a binary tree, return its maximum depth—the number of nodes along the longest path from the root node down to the farthest leaf node.',
      examples: [
        ProblemExample(
          input: 'root = [3, 9, 20, null, null, 15, 7]',
          output: '3',
          explanation: 'Longest path is 3 → 20 → 15 (or 7), which has 3 nodes.',
        ),
      ],
      constraints: [
        'The number of nodes in the tree is in the range [0, 10^4].',
      ],
      hints: [
        'What is the depth of an empty (`null`) tree? That is your recursion base case: 0.',
        'For any node, depth = `1 + max(maxDepth(node.left), maxDepth(node.right))`.',
      ],
      starterCode: {
        'python': '''def max_depth(root) -> int:
    # Base case + recursive DFS
    return 0
''',
        'cpp': '''int maxDepth(TreeNode* root) {
    // Base case + recursive DFS
    return 0;
}
''',
      },
      testCases: [
        TestCase(input: '3 9 20 null null 15 7', expectedOutput: '3'),
        TestCase(input: '1 null 2', expectedOutput: '2'),
        TestCase(input: '', expectedOutput: '0', isHidden: true),
      ],
      validationTokens: ['left', 'right', 'return'],
      editorial: ProblemEditorial(
        approach:
            'Use recursive DFS: if `root == null` return `0`; otherwise return `1 + max(maxDepth(root.left), maxDepth(root.right))`.',
        timeComplexity: 'O(n)',
        spaceComplexity: 'O(h) recursion stack',
        solutionCodes: {
          'python': '''def max_depth(root) -> int:
    if not root:
        return 0
    return 1 + max(max_depth(root.left), max_depth(root.right))''',
          'cpp': '''int maxDepth(TreeNode* root) {
    if (!root) return 0;
    return 1 + max(maxDepth(root->left), maxDepth(root->right));
}''',
        },
      ),
    ),
    CodingProblem(
      id: 'sort_colors',
      order: 5,
      topicId: 'sorting',
      topicTitle: 'Sorting',
      title: 'Sort Colors (Dutch National Flag)',
      difficulty: ProblemDifficulty.medium,
      statement:
          'Given an array `nums` containing only `0` (red), `1` (white), and `2` (blue), sort them in-place so that objects of the same color are adjacent in the order 0, 1, 2—without using the built-in sort function.',
      examples: [
        ProblemExample(
          input: 'nums = [2, 0, 2, 1, 1, 0]',
          output: '[0, 0, 1, 1, 2, 2]',
          explanation: 'Sorted in-place in a single O(n) pass.',
        ),
      ],
      constraints: [
        '1 <= nums.length <= 300',
        'nums[i] is 0, 1, or 2.',
      ],
      hints: [
        'Use three pointers: `low` (boundary for 0s), `mid` (current element), and `high` (boundary for 2s).',
        'When swapping `nums[mid]` with `nums[high]`, do not increment `mid` yet because the swapped value from `high` has not been inspected.',
      ],
      starterCode: {
        'python': '''def sort_colors(nums):
    low, mid, high = 0, 0, len(nums) - 1
    # Partition 0s, 1s, and 2s in-place
''',
        'cpp': '''#include <vector>
using namespace std;

void sortColors(vector<int>& nums) {
    int low = 0, mid = 0, high = (int)nums.size() - 1;
    // Partition 0s, 1s, and 2s in-place
}
''',
      },
      testCases: [
        TestCase(input: '2 0 2 1 1 0', expectedOutput: '0 0 1 1 2 2'),
        TestCase(input: '2 0 1', expectedOutput: '0 1 2'),
        TestCase(input: '0', expectedOutput: '0', isHidden: true),
      ],
      validationTokens: ['while', 'low', 'high'],
      editorial: ProblemEditorial(
        approach:
            'Apply Dijkstra’s Dutch National Flag 3-way partition: move 0s to `low++`, leave 1s in place (`mid++`), and swap 2s to `high--`.',
        timeComplexity: 'O(n)',
        spaceComplexity: 'O(1)',
        solutionCodes: {
          'python': '''def sort_colors(nums):
    low, mid, high = 0, 0, len(nums) - 1
    while mid <= high:
        if nums[mid] == 0:
            nums[low], nums[mid] = nums[mid], nums[low]
            low += 1
            mid += 1
        elif nums[mid] == 1:
            mid += 1
        else:
            nums[mid], nums[high] = nums[high], nums[mid]
            high -= 1''',
          'cpp': '''#include <vector>
#include <algorithm>
using namespace std;

void sortColors(vector<int>& nums) {
    int low = 0, mid = 0, high = (int)nums.size() - 1;
    while (mid <= high) {
        if (nums[mid] == 0) {
            swap(nums[low], nums[mid]);
            low++;
            mid++;
        } else if (nums[mid] == 1) {
            mid++;
        } else {
            swap(nums[mid], nums[high]);
            high--;
        }
    }
}''',
        },
      ),
    ),
    CodingProblem(
      id: 'binary_search_impl',
      order: 6,
      topicId: 'searching',
      topicTitle: 'Searching',
      title: 'Binary Search',
      difficulty: ProblemDifficulty.easy,
      statement:
          'Given an array of integers `nums` sorted in ascending order and an integer `target`, write a function to search `target` in `nums`. If `target` exists, return its index; otherwise return `-1`.\n\nYour algorithm must run in O(log n) time.',
      examples: [
        ProblemExample(
          input: 'nums = [-1, 0, 3, 5, 9, 12], target = 9',
          output: '4',
          explanation: '9 exists in nums and its index is 4.',
        ),
        ProblemExample(
          input: 'nums = [-1, 0, 3, 5, 9, 12], target = 2',
          output: '-1',
          explanation: '2 does not exist in nums so return -1.',
        ),
      ],
      constraints: [
        '1 <= nums.length <= 10^4',
        'All integers in nums are unique and sorted in ascending order.',
      ],
      hints: [
        'Keep two inclusive pointers `low = 0` and `high = nums.length - 1`.',
        'Compute `mid = low + (high - low) // 2` inside `while low <= high`.',
      ],
      starterCode: {
        'python': '''def search(nums, target: int) -> int:
    low, high = 0, len(nums) - 1
    # Halve the search range each step
    return -1
''',
        'cpp': '''#include <vector>
using namespace std;

int search(vector<int>& nums, int target) {
    int low = 0, high = (int)nums.size() - 1;
    // Halve the search range each step
    return -1;
}
''',
      },
      testCases: [
        TestCase(input: '-1 0 3 5 9 12\n9', expectedOutput: '4'),
        TestCase(input: '-1 0 3 5 9 12\n2', expectedOutput: '-1'),
        TestCase(input: '5\n5', expectedOutput: '0', isHidden: true),
      ],
      validationTokens: ['while', 'mid', 'return'],
      editorial: ProblemEditorial(
        approach:
            'While `low <= high`, check `mid = low + (high - low) // 2`. If `nums[mid] == target` return `mid`; if smaller move `low = mid + 1`; else move `high = mid - 1`.',
        timeComplexity: 'O(log n)',
        spaceComplexity: 'O(1)',
        solutionCodes: {
          'python': '''def search(nums, target: int) -> int:
    low, high = 0, len(nums) - 1
    while low <= high:
        mid = low + (high - low) // 2
        if nums[mid] == target:
            return mid
        elif nums[mid] < target:
            low = mid + 1
        else:
            high = mid - 1
    return -1''',
          'cpp': '''#include <vector>
using namespace std;

int search(vector<int>& nums, int target) {
    int low = 0, high = (int)nums.size() - 1;
    while (low <= high) {
        int mid = low + (high - low) / 2;
        if (nums[mid] == target) {
            return mid;
        } else if (nums[mid] < target) {
            low = mid + 1;
        } else {
            high = mid - 1;
        }
    }
    return -1;
}''',
        },
      ),
    ),
    CodingProblem(
      id: 'number_of_islands',
      order: 7,
      topicId: 'graphs',
      topicTitle: 'Graph Algorithms',
      title: 'Number of Islands',
      difficulty: ProblemDifficulty.medium,
      statement:
          'Given an `m x n` 2D binary grid representing a map of `"1"`s (land) and `"0"`s (water), return the number of islands.\n\nAn island is surrounded by water and is formed by connecting adjacent lands horizontally or vertically.',
      examples: [
        ProblemExample(
          input: 'grid = [["1","1","0"],["1","1","0"],["0","0","1"]]',
          output: '2',
          explanation: 'There are two disconnected clusters of "1"s.',
        ),
      ],
      constraints: [
        '1 <= m, n <= 300',
        'grid[i][j] is "0" or "1".',
      ],
      hints: [
        'Treat every cell as a graph vertex connected to its 4 neighbors (up, down, left, right).',
        'Whenever you encounter an unvisited `"1"`, increment `islands` and run DFS or BFS to mark the entire connected component as visited.',
      ],
      starterCode: {
        'python': '''def num_islands(grid) -> int:
    # Traverse the 2D grid with DFS or BFS
    return 0
''',
        'cpp': '''#include <vector>
using namespace std;

int numIslands(vector<vector<char>>& grid) {
    // Traverse the 2D grid with DFS or BFS
    return 0;
}
''',
      },
      testCases: [
        TestCase(input: '3 3\n110\n110\n001', expectedOutput: '2'),
        TestCase(input: '2 2\n00\n00', expectedOutput: '0'),
        TestCase(input: '1 3\n101', expectedOutput: '2', isHidden: true),
      ],
      validationTokens: ['for', 'grid', 'return'],
      editorial: ProblemEditorial(
        approach:
            'Scan every cell `(r, c)`. When `grid[r][c] == "1"`, increment `count` and launch a DFS/BFS flood-fill that marks all connected `"1"` cells as `"0"` so they are never counted twice.',
        timeComplexity: 'O(m × n)',
        spaceComplexity: 'O(m × n)',
        solutionCodes: {
          'python': '''def num_islands(grid) -> int:
    rows, cols = len(grid), len(grid[0])
    count = 0

    def dfs(r, c):
        if r < 0 or c < 0 or r >= rows or c >= cols or grid[r][c] != "1":
            return
        grid[r][c] = "0"
        dfs(r + 1, c); dfs(r - 1, c); dfs(r, c + 1); dfs(r, c - 1)

    for r in range(rows):
        for c in range(cols):
            if grid[r][c] == "1":
                count += 1
                dfs(r, c)
    return count''',
          'cpp': '''#include <vector>
using namespace std;

void dfsMark(vector<vector<char>>& grid, int r, int c) {
    int rows = (int)grid.size();
    int cols = (int)grid[0].size();
    if (r < 0 || c < 0 || r >= rows || c >= cols || grid[r][c] != '1') {
        return;
    }
    grid[r][c] = '0';
    dfsMark(grid, r + 1, c);
    dfsMark(grid, r - 1, c);
    dfsMark(grid, r, c + 1);
    dfsMark(grid, r, c - 1);
}

int numIslands(vector<vector<char>>& grid) {
    int rows = (int)grid.size();
    int cols = (int)grid[0].size();
    int count = 0;

    for (int r = 0; r < rows; r++) {
        for (int c = 0; c < cols; c++) {
            if (grid[r][c] == '1') {
                count++;
                dfsMark(grid, r, c);
            }
        }
    }
    return count;
}''',
        },
      ),
    ),
    CodingProblem(
      id: 'climbing_stairs',
      order: 8,
      topicId: 'dp',
      topicTitle: 'Dynamic Programming',
      title: 'Climbing Stairs',
      difficulty: ProblemDifficulty.easy,
      statement:
          'You are climbing a staircase that takes `n` steps to reach the top. Each time you can either climb `1` or `2` steps.\n\nIn how many distinct ways can you climb to the top?',
      examples: [
        ProblemExample(
          input: 'n = 3',
          output: '3',
          explanation: 'Three ways: (1+1+1), (1+2), and (2+1).',
        ),
        ProblemExample(
          input: 'n = 5',
          output: '8',
          explanation: 'Follows the recurrence dp[i] = dp[i-1] + dp[i-2].',
        ),
      ],
      constraints: [
        '1 <= n <= 45',
      ],
      hints: [
        'To land on step `i`, your last move came either from step `i - 1` (1 step) or step `i - 2` (2 steps).',
        'Use bottom-up DP (`dp[i] = dp[i - 1] + dp[i - 2]`) or two rolling variables for O(1) space.',
      ],
      starterCode: {
        'python': '''def climb_stairs(n: int) -> int:
    # Bottom-up DP recurrence: dp[i] = dp[i-1] + dp[i-2]
    return 0
''',
        'cpp': '''int climbStairs(int n) {
    // Bottom-up DP recurrence: dp[i] = dp[i-1] + dp[i-2]
    return 0;
}
''',
      },
      testCases: [
        TestCase(input: '2', expectedOutput: '2'),
        TestCase(input: '3', expectedOutput: '3'),
        TestCase(input: '5', expectedOutput: '8', isHidden: true),
      ],
      validationTokens: ['for', 'return'],
      editorial: ProblemEditorial(
        approach:
            'The number of ways to reach step `n` equals the sum of ways to reach `n - 1` and `n - 2`—the Fibonacci recurrence shifted by 1. Track only the last two values (`a`, `b`) in O(1) space.',
        timeComplexity: 'O(n)',
        spaceComplexity: 'O(1)',
        solutionCodes: {
          'python': '''def climb_stairs(n: int) -> int:
    if n <= 2:
        return n
    a, b = 1, 2
    for _ in range(3, n + 1):
        a, b = b, a + b
    return b''',
          'cpp': '''int climbStairs(int n) {
    if (n <= 2) return n;
    int a = 1, b = 2;
    for (int i = 3; i <= n; i++) {
        int next = a + b;
        a = b;
        b = next;
    }
    return b;
}''',
        },
      ),
    ),
  ];
}