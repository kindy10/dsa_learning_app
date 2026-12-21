import 'package:dsa_learning_app/models/coding_problem.dart';
import 'package:dsa_learning_app/repositories/code_runner_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final runner = CodeRunnerRepository();
  final twoSum = DefaultProblemsRepository.defaultProblems.first;

  test('empty source code fails with Compile Error', () async {
    final result = await runner.execute(
      problem: twoSum,
      language: 'python',
      sourceCode: '   \n\t  ',
      testCases: twoSum.visibleTestCases,
    );

    expect(result.isAccepted, isFalse);
    expect(result.verdict, 'Compile Error');
  });

  test('unsupported languages including dart fail cleanly', () async {
    for (final lang in ['dart', 'rust']) {
      final result = await runner.execute(
        problem: twoSum,
        language: lang,
        sourceCode: 'void main() {}',
        testCases: twoSum.visibleTestCases,
      );

      expect(result.isAccepted, isFalse);
      expect(result.verdict, 'Unsupported Language');
    }
  });
}