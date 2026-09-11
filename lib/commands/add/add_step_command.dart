import 'dart:io';

import 'package:args/args.dart';
import 'package:args/command_runner.dart';
import 'package:pluto/data/source_repository.dart';
import 'package:pluto/domain/lesson.dart';
import 'package:pluto/domain/section.dart';
import 'package:pluto/domain/step.dart';
import 'package:pluto/domain/unit.dart';

/// Base class for commands that append a single [Step] to a lesson.
abstract class AddStepCommand extends Command<void> {
  AddStepCommand() {
    argParser
      ..addOption('path', abbr: 'p', help: 'Path to course directory')
      ..addOption(
        'section',
        abbr: 's',
        help: 'Section number (1-based); defaults to the last section',
      )
      ..addOption(
        'unit',
        abbr: 'u',
        help: 'Unit number within the section; defaults to the last unit',
      )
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

  int? _optionalPosition(String option) {
    final raw = argResults?.option(option);
    if (raw == null) return null;
    final value = int.tryParse(raw);
    if (value == null || value < 1) {
      throw UsageException(
        'Option --$option must be a positive number.',
        usage,
      );
    }
    return value;
  }

  Section _resolveSection(List<Section> sections) {
    if (sections.isEmpty) {
      throw UsageException(
        'Course has no sections; add a section first.',
        usage,
      );
    }
    return switch (_optionalPosition('section')) {
      null => sections.last,
      final number =>
        sections.where((s) => s.position == number).firstOrNull ??
            (throw UsageException('No section $number in the course.', usage)),
    };
  }

  Unit _resolveUnit(Section section) {
    if (section.units.isEmpty) {
      throw UsageException(
        'Section ${section.position} has no units; add a unit first.',
        usage,
      );
    }
    return switch (_optionalPosition('unit')) {
      null => section.units.last,
      final number =>
        section.units.where((u) => u.position == number).firstOrNull ??
            (throw UsageException(
              'No unit $number in section ${section.position}.',
              usage,
            )),
    };
  }

  /// Where the new step lands: `--at` if given (1-based, at most one past the
  /// last step), otherwise the end.
  int _resolvePosition(Lesson lesson) {
    final append = lesson.steps.length + 1;
    return switch (_optionalPosition('at')) {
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
    final dir = argResults?.option('path') ?? Directory.current.path;
    final text = argResults?.option('text') ?? defaultText;

    const sourceRepository = SourceRepository();
    final course = await sourceRepository.readCourse(dir);

    final section = _resolveSection(course.sections);
    final unit = _resolveUnit(section);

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
      dir,
      sectionPosition: section.position,
      unitPosition: unit.position,
    );

    await onStepAdded(
      courseDir: dir,
      sectionPosition: section.position,
      unitPosition: unit.position,
      position: step.position,
    );
  }
}
