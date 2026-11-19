import 'dart:io';

import 'package:path/path.dart';
import 'package:pluto/data/code_step_templates.dart';
import 'package:pluto/data/code_step_test_runner.dart';
import 'package:test/test.dart';

void main() {
  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('pluto_kit_test');
    File(join(dir.path, '_kit.dart')).writeAsStringSync(kitSource);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<CodeStepTestResult> runSolution(
    String solution, {
    String expected = '',
  }) async {
    File(join(dir.path, 'step_01.dart')).writeAsStringSync(solution);
    final testFile = File(join(dir.path, 'step_01_test.dart'));
    testFile.writeAsStringSync('''
import '_kit.dart';
Future<void> main() => codeStep(cases: const [Case('', '$expected')]);
''');
    return const CodeStepTestRunner().run(testFile.path);
  }

  test('accepts successful programs with empty output', () async {
    final result = await runSolution('void main() {}');
    expect(result.passed, isTrue);
    expect(result.output, contains('1/1 passed'));
  });

  test('rejects runtime errors with empty expected output', () async {
    final result = await runSolution(
      "void main() { throw StateError('boom'); }",
    );
    expect(result.passed, isFalse);
    expect(result.output, contains('0/1 passed'));
    expect(result.output, contains('exit code: 255'));
    expect(result.output, contains('boom'));
  });

  test('rejects nonzero exit even when output matches', () async {
    final result = await runSolution(
      "import 'dart:io'; void main() { print('answer'); exitCode = 7; }",
      expected: 'answer',
    );
    expect(result.passed, isFalse);
    expect(result.output, contains('exit code: 7'));
  });

  test('rejects compilation errors with empty expected output', () async {
    final result = await runSolution('void main() { missingFunction(); }');
    expect(result.passed, isFalse);
    expect(result.output, contains('0/1 passed'));
    expect(result.output, contains('missingFunction'));
  });
}
