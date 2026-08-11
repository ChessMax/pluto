import 'dart:io';

import 'package:path/path.dart';

/// The outcome of running one code step's `step_NN_test.dart`.
class CodeStepTestResult {
  final String path;

  final bool passed;

  /// Combined stdout+stderr — the per-case `ok`/`FAIL` lines the harness in
  /// `_kit.dart` prints, plus any Dart error if the file failed to run.
  final String output;

  const CodeStepTestResult({
    required this.path,
    required this.passed,
    required this.output,
  });
}

/// Finds and runs a course's code step tests. Shared by `pluto test` (which
/// runs them as the command's whole job) and `pluto status` (which runs them as
/// one of its checks).
class CodeStepTestRunner {
  const CodeStepTestRunner();

  static final _testFileRegExp = RegExp(r'^step_\d+_test\.dart$');

  /// Every `step_NN_test.dart` under `<courseDir>/source/`, sorted by path. An
  /// absent `source/` yields no tests rather than an error.
  Future<List<String>> find(String courseDir) async {
    final sourceDir = Directory(join(courseDir, 'source'));
    if (!sourceDir.existsSync()) return const [];

    final files = <String>[];
    await for (final entity in sourceDir.list(recursive: true)) {
      if (entity is File && _testFileRegExp.hasMatch(basename(entity.path))) {
        files.add(entity.path);
      }
    }
    files.sort();
    return files;
  }

  /// Runs one test file with a bare `dart run` (the file and its `_kit.dart`
  /// have no package dependencies, so this needs no `dart pub get`).
  Future<CodeStepTestResult> run(String path) async {
    final result = await Process.run('dart', ['run', path]);
    return CodeStepTestResult(
      path: path,
      passed: result.exitCode == 0,
      output: '${result.stdout}${result.stderr}',
    );
  }
}
