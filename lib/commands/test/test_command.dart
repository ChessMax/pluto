import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart';

/// Runs each code step's `step_NN_test.dart` locally, the same way an author
/// would with `dart run` — the cases are checked against the step's reference
/// solution without touching Stepik. Fails (non-zero exit) if any test fails.
class TestCommand extends Command<void> {
  @override
  String get name => 'test';

  @override
  String get description =>
      "Runs each code step's test file locally (dart run step_NN_test.dart).";

  static final _testFileRegExp = RegExp(r'^step_\d+_test\.dart$');

  @override
  Future<void> run() async {
    final courseDir = argResults!.rest.isNotEmpty
        ? argResults!.rest[0]
        : Directory.current.path;

    final sourceDir = Directory(join(courseDir, 'source'));
    if (!sourceDir.existsSync()) {
      throw UsageException('No `source/` directory under: $courseDir', usage);
    }

    final testFiles = <String>[];
    await for (final entity in sourceDir.list(recursive: true)) {
      if (entity is File && _testFileRegExp.hasMatch(basename(entity.path))) {
        testFiles.add(entity.path);
      }
    }
    testFiles.sort();

    if (testFiles.isEmpty) {
      print('No code step tests found under ${sourceDir.path}');
      return;
    }

    var failed = 0;
    for (final path in testFiles) {
      print('\n▶ ${relative(path, from: courseDir)}');
      // Inherit stdio so the harness in `_kit.dart` prints each case straight
      // through; the exit code is what tells us whether the step passed.
      final process = await Process.start('dart', [
        'run',
        path,
      ], mode: ProcessStartMode.inheritStdio);
      if (await process.exitCode != 0) failed++;
    }

    final passed = testFiles.length - failed;
    print('\n$passed/${testFiles.length} step tests passed');
    if (failed > 0) exitCode = 1;
  }
}
