import 'package:args/command_runner.dart';
import 'package:pluto/commands/step_location.dart';
import 'package:pluto/data/source_repository.dart';

/// Moves a step to a new position within its lesson, shifting the steps in
/// between. Local to one lesson: the step keeps its `id`, so a later push
/// reorders it rather than recreating it (which would lose student submissions).
class MoveStepCommand extends Command<void> with StepLocation {
  @override
  String get name => 'step';

  @override
  String get description =>
      'Moves a step to a new position within its lesson '
      '(usage: move step <from> <to>).';

  @override
  String get invocation => 'pluto move step <from> <to>';

  MoveStepCommand() {
    registerStepLocationOptions();
  }

  (int from, int to) _resolveFromTo(int stepCount) {
    final rest = argResults?.rest ?? const [];
    if (rest.length != 2) {
      throw UsageException(
        'Expected exactly two positions: <from> <to>.',
        usage,
      );
    }

    int parse(String raw, String name) {
      final value = int.tryParse(raw);
      if (value == null || value < 1 || value > stepCount) {
        throw UsageException(
          '$name must be between 1 and $stepCount (the lesson has '
          '$stepCount steps).',
          usage,
        );
      }
      return value;
    }

    return (parse(rest[0], 'from'), parse(rest[1], 'to'));
  }

  @override
  Future<void> run() async {
    const sourceRepository = SourceRepository();
    final course = await sourceRepository.readCourse(courseDir);

    final section = resolveSection(course.sections);
    final unit = resolveUnit(section);
    final steps = unit.lesson.steps;

    if (steps.isEmpty) {
      throw UsageException(
        'Unit ${unit.position} in section ${section.position} has no steps.',
        usage,
      );
    }

    final (from, to) = _resolveFromTo(steps.length);
    if (from == to) {
      print('Step $from is already in position; nothing to move.');
      return;
    }

    await sourceRepository.moveStep(
      courseDir,
      sectionPosition: section.position,
      unitPosition: unit.position,
      from: from,
      to: to,
    );
  }
}
