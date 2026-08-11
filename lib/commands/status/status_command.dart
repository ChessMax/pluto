import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart';
import 'package:pluto/data/code_step_test_runner.dart';
import 'package:pluto/data/initialize_stepik_client.dart';
import 'package:pluto/data/source_repository.dart';
import 'package:pluto/domain/diff.dart';
import 'package:pluto/domain/link_index.dart';
import 'package:pluto/markdown/render_repository.dart';
import 'package:pluto/domain/stepik_repository.dart';
import 'package:pluto/domain/validation_repository.dart';

class StatusCommand extends Command<void> {
  @override
  String get name => 'status';

  @override
  String get description => 'Shows course status';

  StatusCommand() {
    argParser.addFlag(
      'skip-tests',
      negatable: false,
      help:
          'Skip running code step tests. Use when a change is cosmetic and '
          'does not touch a step\'s solution or cases.',
    );
  }

  @override
  Future<void> run() async {
    final courseDir = argResults!.rest.isNotEmpty
        ? argResults!.rest[0]
        : Directory.current.path;
    final skipTests = argResults!.flag('skip-tests');

    print('Evaluating course status: $courseDir');

    const sourceRepository = SourceRepository();

    final courseSource = await sourceRepository.readCourseSource(courseDir);
    final localCourse = courseSource.course;
    final courseId = localCourse.id;

    final rawApi = (await initializeStepikClient()).rawApi;
    final stepikRepository = StepikRepository(rawApi);

    final remoteCourse = courseId != null
        ? await stepikRepository.readCourse(courseId)
        : null;

    print(switch (remoteCourse?.course) {
      null => 'Publication: not on Stepik yet',
      final course when course.isPublic => 'Publication: PUBLISHED',
      _ => 'Publication: not published',
    });

    final diffs = Diff.create(remoteCourse, localCourse).toList();

    print('Course diff: ');
    diffs.dump();

    // report validation
    //
    // Synthetic ids are allowed: status answers "does this ref name a step that
    // exists", which holds before the course has ever been pushed. Whether the
    // target exists *remotely* is push's concern, and push rebuilds the index
    // without them.
    final links = LinkIndex.build(localCourse, allowSynthetic: true);
    final renderedCourse = const RenderRepository().render(
      localCourse,
      links: links,
    );
    final validation = const ValidationRepository().validate(
      renderedCourse,
      sources: courseSource.files,
      links: links,
    );
    if (validation.isValid) {
      print('HTML validation: OK');
    } else {
      print('HTML validation: ${validation.violations.length} issue(s):');
      for (final violation in validation.violations) {
        print('  - $violation');
      }
    }

    // Not errors here, but worth knowing about ahead of a push: links that only
    // resolve because status allows synthetic ids, and abbreviations declared
    // but never used.
    final warnings = validation.warnings;
    if (warnings.isNotEmpty) {
      print('Warnings: ${warnings.length}:');
      for (final warning in warnings) {
        print('  - $warning');
      }
    }

    // report markers (TODO/FIXME) with precise file:line:column locations.
    final markers = validation.markers;
    if (markers.isEmpty) {
      print('Markers: none');
    } else {
      print('Markers: ${markers.length} found:');
      for (final marker in markers) {
        print('  $marker');
      }
    }

    await _reportCodeTests(courseDir, skip: skipTests);
  }

  /// Runs each code step's test file against its reference solution, so a push
  /// is not made against a step whose own solution no longer passes. Skipped on
  /// `--skip-tests` — the reader has already extracted the cases either way, so
  /// this only adds the (slower) run of each solution.
  Future<void> _reportCodeTests(String courseDir, {required bool skip}) async {
    if (skip) {
      print('Code tests: skipped (--skip-tests)');
      return;
    }

    const runner = CodeStepTestRunner();
    final testFiles = await runner.find(courseDir);
    if (testFiles.isEmpty) {
      print('Code tests: none');
      return;
    }

    final failures = <CodeStepTestResult>[];
    for (final path in testFiles) {
      final result = await runner.run(path);
      if (!result.passed) failures.add(result);
    }

    if (failures.isEmpty) {
      print('Code tests: OK (${testFiles.length} passed)');
      return;
    }

    print('Code tests: ${failures.length}/${testFiles.length} failed:');
    for (final failure in failures) {
      print('  - ${relative(failure.path, from: courseDir)}');
      for (final line in failure.output.trim().split('\n')) {
        print('      $line');
      }
    }
  }
}
