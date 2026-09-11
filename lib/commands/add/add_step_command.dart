import 'package:args/args.dart';
import 'package:args/command_runner.dart';
import 'package:pluto/commands/step_location.dart';
import 'package:pluto/data/source_repository.dart';
import 'package:pluto/domain/lesson.dart';
import 'package:pluto/domain/step.dart';

/// Base class for commands that append a single [Step] to a lesson.
abstract class AddStepCommand extends Command<void> with StepLocation {
  AddStepCommand() {
    registerStepLocationOptions();
    argParser
      ..addOption(
        'at',
        abbr: 'a',
        help:
            'Position (1-based) to insert the step at, shifting later steps '
            'down; defaults to appending at the end',
      )
      ..addOption('text', abbr: 't', help: 'Step text');
    registerExtraArgs(argParser);
  }

  /// Registers step-specific options/flags if needed.
  void registerExtraArgs(ArgParser parser) {}

  /// Used when `--text` is omitted.
  String get defaultText => 'Your question here.';

  /// Builds the step to append. Subclasses can read their own flags via [argResults].
  Step buildStep(String text, int position);

  /// Runs after the course has been written. Subclasses whose step needs files
  /// beyond the `.md` (a code step's `.dart` siblings) create them here.
  Future<void> onStepAdded({
    required String courseDir,
    required int sectionPosition,
    required int unitPosition,
    required int position,
  }) async {}

  /// Where the new step lands: `--at` if given (1-based, at most one past the
  /// last step), otherwise the end.
  int _resolvePosition(Lesson lesson) {
    final append = lesson.steps.length + 1;
    return switch (optionalPosition('at')) {
      null => append,
      final at when at <= append => at,
      final at => throw UsageException(
        'Cannot insert at $at: the lesson has ${lesson.steps.length} steps, '
        'so --at must be between 1 and $append.',
        usage,
      ),
    };
  }

  @override
  Future<void> run() async {
    final text = argResults?.option('text') ?? defaultText;

    const sourceRepository = SourceRepository();
    final course = await sourceRepository.readCourse(courseDir);

    final section = resolveSection(course.sections);
    final unit = resolveUnit(section);

    final lesson = unit.lesson;
    if (lesson.steps.length >= maxStepsPerLesson) {
      throw UsageException(
        'Lesson already has the maximum of $maxStepsPerLesson steps.',
        usage,
      );
    }

    final position = _resolvePosition(lesson);
    final step = buildStep(text, position);

    await sourceRepository.insertStep(
      step,
      courseDir,
      sectionPosition: section.position,
      unitPosition: unit.position,
    );

    await onStepAdded(
      courseDir: courseDir,
      sectionPosition: section.position,
      unitPosition: unit.position,
      position: step.position,
    );
  }
}
