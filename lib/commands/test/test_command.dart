import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart';
import 'package:pluto/data/code_step_test_runner.dart';

/// Runs each code step's `step_NN_test.dart` locally, the same way an author
/// would with `dart run` — the cases are checked against the step's reference
/// solution without touching Stepik. Fails (non-zero exit) if any test fails.
class TestCommand extends Command<void> {
  @override
  String get name => 'test';

  @override
  String get description =>
      "Runs each code step's test file locally (dart run step_NN_test.dart).";

  @override
  Future<void> run() async {
    final courseDir = argResults!.rest.isNotEmpty
        ? argResults!.rest[0]
        : Directory.current.path;

    if (!Directory(join(courseDir, 'source')).existsSync()) {
      throw UsageException('No `source/` directory under: $courseDir', usage);
    }

    const runner = CodeStepTestRunner();
    final testFiles = await runner.find(courseDir);

    if (testFiles.isEmpty) {
      print('No code step tests found under ${join(courseDir, 'source')}');
      return;
    }

    var failed = 0;
    for (final path in testFiles) {
      print('\n▶ ${relative(path, from: courseDir)}');
      final result = await runner.run(path);
      stdout.write(result.output);
      if (!result.passed) failed++;
    }

    final passed = testFiles.length - failed;
    print('\n$passed/${testFiles.length} step tests passed');
    if (failed > 0) exitCode = 1;
  }
}
