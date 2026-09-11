import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:pluto/domain/section.dart';
import 'package:pluto/domain/unit.dart';

/// Shared option plumbing for commands that act on a step inside a lesson:
/// `--path`, `--section`, `--unit`, and the resolution of each from the course.
///
/// A section or unit defaults to the last one, so the common "work on what I am
/// building" case needs no flags.
mixin StepLocation on Command<void> {
  /// Registers `--path`, `--section` and `--unit`. Call from the constructor.
  void registerStepLocationOptions() {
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
      );
  }

  String get courseDir => argResults?.option('path') ?? Directory.current.path;

  /// Parses a 1-based positive integer option, or null when it is absent.
  int? optionalPosition(String option) {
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

  Section resolveSection(List<Section> sections) {
    if (sections.isEmpty) {
      throw UsageException(
        'Course has no sections; add a section first.',
        usage,
      );
    }
    return switch (optionalPosition('section')) {
      null => sections.last,
      final number =>
        sections.where((s) => s.position == number).firstOrNull ??
            (throw UsageException('No section $number in the course.', usage)),
    };
  }

  Unit resolveUnit(Section section) {
    if (section.units.isEmpty) {
      throw UsageException(
        'Section ${section.position} has no units; add a unit first.',
        usage,
      );
    }
    return switch (optionalPosition('unit')) {
      null => section.units.last,
      final number =>
        section.units.where((u) => u.position == number).firstOrNull ??
            (throw UsageException(
              'No unit $number in section ${section.position}.',
              usage,
            )),
    };
  }
}
