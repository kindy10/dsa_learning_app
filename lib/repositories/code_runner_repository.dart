import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/coding_problem.dart';

/// CodeRunnerRepository compiles and executes student code in a real isolated
/// sandbox (Codapi) by wrapping the user's function with a per-problem test
/// harness across Python, Dart, and C++.
class CodeRunnerRepository {
  static const String _codapiEndpoint = 'https://api.codapi.org/v1/exec';

  static const Map<String, String> _sandboxNames = {
    'python': 'python',
    'dart': 'dart',
    'cpp': 'cpp',
  };

  /// Executes `sourceCode` against `testCases` inside a live compiler sandbox.
  /// Syntax errors, runtime exceptions, and wrong outputs strictly fail.
  Future<ExecutionResult> execute({
    required CodingProblem problem,
    required String language,
    required String sourceCode,
    required List<TestCase> testCases,
  }) async {
    if (sourceCode.trim().isEmpty) {
      return const ExecutionResult(
        verdict: 'Compile Error',
        isAccepted: false,
        isLocalDryRun: false,
        runtimeMs: 0,
        caseResults: [],
        summaryMessage: 'Editor is empty. Write your solution before running.',
      );
    }

    final sandbox = _sandboxNames[language];
    if (sandbox == null) {
      return ExecutionResult(
        verdict: 'Unsupported Language',
        isAccepted: false,
        isLocalDryRun: false,
        runtimeMs: 0,
        caseResults: const [],
        summaryMessage: 'Language "$language" is not supported.',
      );
    }

    final fullProgram = _buildProgramWithHarness(
      problemId: problem.id,
      language: language,
      userCode: sourceCode,
      testCases: testCases,
    );

    try {
      final response = await http
          .post(
            Uri.parse(_codapiEndpoint),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'sandbox': sandbox,
              'command': 'run',
              'files': {'': fullProgram},
            }),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return ExecutionResult(
          verdict: 'Sandbox Error',
          isAccepted: false,
          isLocalDryRun: false,
          runtimeMs: 0,
          caseResults: const [],
          summaryMessage:
              'Execution server returned HTTP ${response.statusCode}. Please try again.',
        );
      }

      final Map<String, dynamic> data =
          jsonDecode(response.body) as Map<String, dynamic>;
      final bool ok = (data['ok'] as bool?) ?? false;
      final int durationMs = (data['duration'] as num?)?.toInt() ?? 0;
      final String stdoutText = (data['stdout'] as String?) ?? '';
      final String stderrText = (data['stderr'] as String?) ?? '';

      return _evaluateOutput(
        ok: ok,
        durationMs: durationMs,
        stdoutText: stdoutText,
        stderrText: stderrText,
        testCases: testCases,
      );
    } catch (e) {
      return ExecutionResult(
        verdict: 'Sandbox Unavailable',
        isAccepted: false,
        isLocalDryRun: false,
        runtimeMs: 0,
        caseResults: const [],
        summaryMessage:
            'Could not reach the code execution sandbox ($e). Check your internet connection and retry.',
      );
    }
  }

  /// Parses tagged harness lines (`__DSA_CASE__i__=` / `__DSA_ERR__i__=`)
  /// and strictly compares actual outputs against expected outputs.
  ExecutionResult _evaluateOutput({
    required bool ok,
    required int durationMs,
    required String stdoutText,
    required String stderrText,
    required List<TestCase> testCases,
  }) {
    final Map<int, String> outputs = {};
    final Map<int, String> caseErrors = {};

    for (final rawLine in const LineSplitter().convert(stdoutText)) {
      final resMatch = RegExp(r'^__DSA_CASE__(\d+)__=(.*)$').firstMatch(rawLine);
      if (resMatch != null) {
        final idx = int.parse(resMatch.group(1)!);
        outputs[idx] = resMatch.group(2)!.trim();
        continue;
      }

      final errMatch = RegExp(r'^__DSA_ERR__(\d+)__=(.*)$').firstMatch(rawLine);
      if (errMatch != null) {
        final idx = int.parse(errMatch.group(1)!);
        caseErrors[idx] = errMatch.group(2)!.trim();
      }
    }

    // Compilation failure, syntax error, or process crash before harness ran
    if (!ok || (outputs.isEmpty && caseErrors.isEmpty)) {
      final rawErr = stderrText.trim().isNotEmpty
          ? stderrText.trim()
          : (stdoutText.trim().isNotEmpty
              ? stdoutText.trim()
              : 'Program exited with an error and produced no test output.');

      final bool isCompileOrSyntax = rawErr.contains('SyntaxError') ||
          rawErr.contains('IndentationError') ||
          rawErr.contains('error:') ||
          rawErr.contains('Error:');

      return ExecutionResult(
        verdict: isCompileOrSyntax ? 'Compile / Syntax Error' : 'Runtime Error',
        isAccepted: false,
        isLocalDryRun: false,
        runtimeMs: durationMs,
        caseResults: testCases
            .map(
              (tc) => TestCaseResult(
                testCase: tc,
                passed: false,
                actualOutput: '(execution failed)',
                errorMessage: rawErr,
              ),
            )
            .toList(),
        summaryMessage: rawErr,
      );
    }

    // Evaluate each test case strictly
    final List<TestCaseResult> results = [];
    bool hadRuntimeError = false;

    for (int i = 0; i < testCases.length; i++) {
      final tc = testCases[i];
      if (caseErrors.containsKey(i)) {
        hadRuntimeError = true;
        results.add(
          TestCaseResult(
            testCase: tc,
            passed: false,
            actualOutput: '(runtime error)',
            errorMessage: caseErrors[i],
          ),
        );
      } else if (!outputs.containsKey(i)) {
        hadRuntimeError = true;
        results.add(
          TestCaseResult(
            testCase: tc,
            passed: false,
            actualOutput: '(no output)',
            errorMessage: 'Function did not finish executing this test case.',
          ),
        );
      } else {
        final actual = outputs[i]!;
        final expected = tc.expectedOutput.trim();
        final passed = actual == expected;
        results.add(
          TestCaseResult(
            testCase: tc,
            passed: passed,
            actualOutput: actual.isEmpty ? '(empty)' : actual,
          ),
        );
      }
    }

    final int passedCount = results.where((r) => r.passed).length;
    final bool allPassed = passedCount == results.length;

    final String verdict = allPassed
        ? 'Accepted'
        : (hadRuntimeError ? 'Runtime Error' : 'Wrong Answer');

    final String summary = allPassed
        ? 'All $passedCount/${results.length} test cases passed in $durationMs ms!'
        : (hadRuntimeError
            ? 'Runtime error while running test cases ($passedCount/${results.length} passed).'
            : 'Passed $passedCount/${results.length} test cases. Compare Expected vs. Actual output below.');

    return ExecutionResult(
      verdict: verdict,
      isAccepted: allPassed,
      isLocalDryRun: false,
      runtimeMs: durationMs,
      caseResults: results,
      summaryMessage: summary,
    );
  }

  /// Wraps user code with the appropriate language driver for the problem.
  String _buildProgramWithHarness({
    required String problemId,
    required String language,
    required String userCode,
    required List<TestCase> testCases,
  }) {
    switch (language) {
      case 'python':
        return _buildPythonHarness(problemId, userCode, testCases);
      case 'dart':
        return _buildDartHarness(problemId, userCode, testCases);
      case 'cpp':
        return _buildCppHarness(problemId, userCode, testCases);
      default:
        return userCode;
    }
  }

  // ===========================================================================
  // PYTHON HARNESS
  // ===========================================================================
  String _buildPythonHarness(
    String problemId,
    String userCode,
    List<TestCase> testCases,
  ) {
    final inputsLiteral = jsonEncode(
      jsonEncode(testCases.map((t) => t.input).toList()),
    );

    const String preamble = '''
import json

class Node:
    def __init__(self, val=0, next=None):
        self.val = val
        self.value = val
        self.next = next

ListNode = Node

class TreeNode:
    def __init__(self, val=0, left=None, right=None):
        self.val = val
        self.left = left
        self.right = right
''';

    final String runnerBody = switch (problemId) {
      'two_sum' => '''
    lines = _inp.splitlines()
    nums = list(map(int, lines[0].split())) if lines and lines[0].strip() else []
    target = int(lines[1].strip())
    res = two_sum(nums, target)
    return '' if res is None else ' '.join(map(str, res))
''',
      'reverse_linked_list' => '''
    vals = list(map(int, _inp.split())) if _inp.strip() else []
    dummy = Node(0)
    cur = dummy
    for v in vals:
        cur.next = Node(v)
        cur = cur.next
    res = reverse_list(dummy.next)
    out = []
    steps = 0
    while res is not None and steps < 10000:
        out.append(str(res.val))
        res = res.next
        steps += 1
    if steps >= 10000:
        raise RuntimeError('Cycle detected in reversed linked list')
    return ' '.join(out)
''',
      'valid_parentheses' => '''
    res = is_valid(_inp)
    if isinstance(res, bool):
        return 'true' if res else 'false'
    return str(res)
''',
      'max_depth_bst' => '''
    tokens = _inp.split()
    root = None
    if tokens and tokens[0] != 'null':
        root = TreeNode(int(tokens[0]))
        q = [root]
        idx = 1
        while q and idx < len(tokens):
            node = q.pop(0)
            if idx < len(tokens) and tokens[idx] != 'null':
                node.left = TreeNode(int(tokens[idx]))
                q.append(node.left)
            idx += 1
            if idx < len(tokens) and tokens[idx] != 'null':
                node.right = TreeNode(int(tokens[idx]))
                q.append(node.right)
            idx += 1
    return str(max_depth(root))
''',
      'sort_colors' => '''
    nums = list(map(int, _inp.split())) if _inp.strip() else []
    sort_colors(nums)
    return ' '.join(map(str, nums))
''',
      'binary_search_impl' => '''
    lines = _inp.splitlines()
    nums = list(map(int, lines[0].split())) if lines and lines[0].strip() else []
    target = int(lines[1].strip())
    return str(search(nums, target))
''',
      'number_of_islands' => '''
    lines = _inp.splitlines()
    r, c = map(int, lines[0].split())
    grid = [list(lines[1 + i].strip()) for i in range(r)]
    return str(num_islands(grid))
''',
      'climbing_stairs' => '''
    return str(climb_stairs(int(_inp.strip())))
''',
      _ => "    raise RuntimeError('Unknown problem id: $problemId')\n",
    };

    return '''
$preamble

# --- USER SOLUTION ---
$userCode
# --- END USER SOLUTION ---

def __dsa_run_one(_inp):
$runnerBody

if __name__ == '__main__':
    _cases = json.loads($inputsLiteral)
    for _i, _inp in enumerate(_cases):
        try:
            _out = __dsa_run_one(_inp)
            print(f"__DSA_CASE__{_i}__={_out}")
        except Exception as _e:
            print(f"__DSA_ERR__{_i}__={type(_e).__name__}: {_e}")
''';
  }

  // ===========================================================================
  // DART HARNESS
  // ===========================================================================
  String _dartEscape(String s) => s
      .replaceAll(r'\', r'\\')
      .replaceAll('"', r'\"')
      .replaceAll(r'$', r'\$')
      .replaceAll('\n', r'\n');

  String _buildDartHarness(
    String problemId,
    String userCode,
    List<TestCase> testCases,
  ) {
    final casesList =
        testCases.map((t) => '"${_dartEscape(t.input)}"').join(', ');

    final String helperClasses = switch (problemId) {
      'reverse_linked_list' => '''
class Node {
  int val;
  Node? next;
  int get value => val;
  Node(this.val, [this.next]);
}
''',
      'max_depth_bst' => '''
class TreeNode {
  int val;
  TreeNode? left;
  TreeNode? right;
  TreeNode(this.val, [this.left, this.right]);
}
''',
      _ => '',
    };

    final String runnerBody = switch (problemId) {
      'two_sum' => '''
  final lines = inp.split('\\n');
  final nums = lines[0].trim().isEmpty
      ? <int>[]
      : lines[0].trim().split(RegExp(r'\\s+')).map(int.parse).toList();
  final target = int.parse(lines[1].trim());
  final res = twoSum(nums, target);
  return res.join(' ');
''',
      'reverse_linked_list' => '''
  final tokens = inp.trim().isEmpty
      ? <String>[]
      : inp.trim().split(RegExp(r'\\s+'));
  final dummy = Node(0);
  var cur = dummy;
  for (final t in tokens) {
    cur.next = Node(int.parse(t));
    cur = cur.next!;
  }
  var res = reverseList(dummy.next);
  final out = <String>[];
  var steps = 0;
  while (res != null && steps < 10000) {
    out.add('\${res.val}');
    res = res.next;
    steps++;
  }
  if (steps >= 10000) throw StateError('Cycle detected in reversed linked list');
  return out.join(' ');
''',
      'valid_parentheses' => '''
  return isValid(inp) ? 'true' : 'false';
''',
      'max_depth_bst' => '''
  final tokens = inp.trim().isEmpty
      ? <String>[]
      : inp.trim().split(RegExp(r'\\s+'));
  TreeNode? root;
  if (tokens.isNotEmpty && tokens[0] != 'null') {
    root = TreeNode(int.parse(tokens[0]));
    final q = <TreeNode>[root];
    var idx = 1;
    while (q.isNotEmpty && idx < tokens.length) {
      final node = q.removeAt(0);
      if (idx < tokens.length && tokens[idx] != 'null') {
        node.left = TreeNode(int.parse(tokens[idx]));
        q.add(node.left!);
      }
      idx++;
      if (idx < tokens.length && tokens[idx] != 'null') {
        node.right = TreeNode(int.parse(tokens[idx]));
        q.add(node.right!);
      }
      idx++;
    }
  }
  return '\${maxDepth(root)}';
''',
      'sort_colors' => '''
  final nums = inp.trim().isEmpty
      ? <int>[]
      : inp.trim().split(RegExp(r'\\s+')).map(int.parse).toList();
  sortColors(nums);
  return nums.join(' ');
''',
      'binary_search_impl' => '''
  final lines = inp.split('\\n');
  final nums = lines[0].trim().isEmpty
      ? <int>[]
      : lines[0].trim().split(RegExp(r'\\s+')).map(int.parse).toList();
  final target = int.parse(lines[1].trim());
  return '\${search(nums, target)}';
''',
      'number_of_islands' => '''
  final lines = inp.split('\\n');
  final dims = lines[0].trim().split(RegExp(r'\\s+'));
  final r = int.parse(dims[0]);
  final grid = List.generate(
    r,
    (i) => lines[1 + i].trim().split(''),
  );
  return '\${numIslands(grid)}';
''',
      'climbing_stairs' => '''
  return '\${climbStairs(int.parse(inp.trim()))}';
''',
      _ => "  throw UnsupportedError('Unknown problem id: $problemId');\n",
    };

    return '''
import 'dart:math';

$userCode

$helperClasses

String __dsaRunOne(String inp) {
$runnerBody
}

void main() {
  const cases = <String>[$casesList];
  for (var i = 0; i < cases.length; i++) {
    try {
      final out = __dsaRunOne(cases[i]);
      print('__DSA_CASE__\${i}__=\$out');
    } catch (e) {
      print('__DSA_ERR__\${i}__=\$e');
    }
  }
}
''';
  }

  // ===========================================================================
  // C++ HARNESS
  // ===========================================================================
  String _cppEscape(String s) => s
      .replaceAll(r'\', r'\\')
      .replaceAll('"', r'\"')
      .replaceAll('\n', r'\n');

  String _buildCppHarness(
    String problemId,
    String userCode,
    List<TestCase> testCases,
  ) {
    final casesList =
        testCases.map((t) => '"${_cppEscape(t.input)}"').join(', ');

    final String helperStructs = switch (problemId) {
      'reverse_linked_list' => '''
struct ListNode {
    int val;
    ListNode* next;
    ListNode(int x) : val(x), next(nullptr) {}
};
''',
      'max_depth_bst' => '''
struct TreeNode {
    int val;
    TreeNode* left;
    TreeNode* right;
    TreeNode(int x) : val(x), left(nullptr), right(nullptr) {}
};
''',
      _ => '',
    };

    final String runnerBody = switch (problemId) {
      'two_sum' => '''
    istringstream iss(inp);
    string line1, line2;
    getline(iss, line1);
    getline(iss, line2);
    vector<int> nums;
    istringstream l1(line1);
    int v;
    while (l1 >> v) nums.push_back(v);
    int target = stoi(line2);
    vector<int> res = twoSum(nums, target);
    ostringstream oss;
    for (size_t k = 0; k < res.size(); k++) {
        if (k) oss << " ";
        oss << res[k];
    }
    return oss.str();
''',
      'reverse_linked_list' => '''
    istringstream iss(inp);
    ListNode dummy(0);
    ListNode* cur = &dummy;
    int v;
    while (iss >> v) {
        cur->next = new ListNode(v);
        cur = cur->next;
    }
    ListNode* res = reverseList(dummy.next);
    ostringstream oss;
    int steps = 0;
    while (res != nullptr && steps < 10000) {
        if (steps) oss << " ";
        oss << res->val;
        res = res->next;
        steps++;
    }
    if (steps >= 10000) throw runtime_error("Cycle detected in reversed linked list");
    return oss.str();
''',
      'valid_parentheses' => '''
    return isValid(inp) ? "true" : "false";
''',
      'max_depth_bst' => '''
    istringstream iss(inp);
    vector<string> tokens;
    string tok;
    while (iss >> tok) tokens.push_back(tok);
    TreeNode* root = nullptr;
    if (!tokens.empty() && tokens[0] != "null") {
        root = new TreeNode(stoi(tokens[0]));
        queue<TreeNode*> q;
        q.push(root);
        size_t idx = 1;
        while (!q.empty() && idx < tokens.size()) {
            TreeNode* node = q.front();
            q.pop();
            if (idx < tokens.size() && tokens[idx] != "null") {
                node->left = new TreeNode(stoi(tokens[idx]));
                q.push(node->left);
            }
            idx++;
            if (idx < tokens.size() && tokens[idx] != "null") {
                node->right = new TreeNode(stoi(tokens[idx]));
                q.push(node->right);
            }
            idx++;
        }
    }
    return to_string(maxDepth(root));
''',
      'sort_colors' => '''
    istringstream iss(inp);
    vector<int> nums;
    int v;
    while (iss >> v) nums.push_back(v);
    sortColors(nums);
    ostringstream oss;
    for (size_t k = 0; k < nums.size(); k++) {
        if (k) oss << " ";
        oss << nums[k];
    }
    return oss.str();
''',
      'binary_search_impl' => '''
    istringstream iss(inp);
    string line1, line2;
    getline(iss, line1);
    getline(iss, line2);
    vector<int> nums;
    istringstream l1(line1);
    int v;
    while (l1 >> v) nums.push_back(v);
    int target = stoi(line2);
    return to_string(search(nums, target));
''',
      'number_of_islands' => '''
    istringstream iss(inp);
    int r, c;
    iss >> r >> c;
    vector<vector<char>> grid(r, vector<char>(c));
    for (int i = 0; i < r; i++) {
        string rowStr;
        iss >> rowStr;
        for (int j = 0; j < c; j++) grid[i][j] = rowStr[j];
    }
    return to_string(numIslands(grid));
''',
      'climbing_stairs' => '''
    return to_string(climbStairs(stoi(inp)));
''',
      _ => '    throw runtime_error("Unknown problem id");\n',
    };

    return '''
#include <iostream>
#include <vector>
#include <string>
#include <sstream>
#include <queue>
#include <stack>
#include <unordered_map>
#include <algorithm>
#include <stdexcept>
using namespace std;

$helperStructs

$userCode

string __dsaRunOne(const string& inp) {
$runnerBody
}

int main() {
    vector<string> cases = {$casesList};
    for (size_t i = 0; i < cases.size(); i++) {
        try {
            string out = __dsaRunOne(cases[i]);
            cout << "__DSA_CASE__" << i << "__=" << out << "\\n";
        } catch (const exception& e) {
            cout << "__DSA_ERR__" << i << "__=" << e.what() << "\\n";
        }
    }
    return 0;
}
''';
  }
}