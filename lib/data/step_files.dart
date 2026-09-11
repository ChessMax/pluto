import 'dart:io';

import 'package:path/path.dart';

/// The set of files that make up one step inside a unit directory, addressed by
/// the step's position. This is the single owner of the `step_NN.*` naming
/// convention, so reading, scaffolding and renumbering a step all agree on which
/// files belong to it and what they are called.
///
/// Only [doc] (`step_NN.md`) ever exists for every step; the three `.dart`
/// siblings exist only for a code step. The position lives solely in the file
/// names — nothing inside a step file encodes its number — so renumbering is a
/// pure [renameTo], with no content rewrite.
class StepFiles {
  /// The unit directory that holds the step, e.g. `.../section_01/unit_01`.
  final String unitDir;

  /// The step's 1-based position, which the file names encode.
  final int position;

  const StepFiles({required this.unitDir, required this.position});

  /// Builds the file set for the step whose `step_NN.md` is at [docPath].
  /// Throws if [docPath] is not a step document.
  factory StepFiles.fromDoc(String docPath) {
    final position = positionOf(docPath);
    if (position == null) {
      throw ArgumentError.value(docPath, 'docPath', 'Not a step_NN.md file');
    }
    return StepFiles(unitDir: dirname(docPath), position: position);
  }

  /// Matches a step document file name, capturing its position.
  static final RegExp docPattern = RegExp(r'^step_(\d+)\.md$');

  /// Matches a step's cases file name (`step_NN_test.dart`).
  static final RegExp testPattern = RegExp(r'^step_(\d+)_test\.dart$');

  /// The position encoded in a `step_NN.md` path, or null if [path] is not one.
  static int? positionOf(String path) {
    final match = docPattern.firstMatch(basename(path));
    return match == null ? null : int.parse(match.group(1)!);
  }

  static String pad(int position) => position.toString().padLeft(2, '0');

  String get _base => 'step_${pad(position)}';

  /// The step's Markdown document — the one file that always exists.
  String get doc => join(unitDir, '$_base.md');

  /// The reference solution (code steps only). Local-only; never pushed.
  String get solution => join(unitDir, '$_base.dart');

  /// The student's starter template (code steps only).
  String get starter => join(unitDir, '${_base}_starter.dart');

  /// The cases file, run locally and in collect mode (code steps only).
  String get test => join(unitDir, '${_base}_test.dart');

  /// Every path this step owns, present on disk or not, [doc] first.
  List<String> get all => [doc, solution, starter, test];

  /// Renames every file this step owns that exists on disk to [newPosition],
  /// keeping each file's role suffix, and returns the moved set. Content is
  /// untouched: nothing inside a step file encodes its number.
  ///
  /// Renaming onto an occupied slot would clobber it, so when shifting a run of
  /// steps the caller must free the target slots first — move the tail outward
  /// before the steps behind it.
  Future<StepFiles> renameTo(int newPosition) async {
    final target = StepFiles(unitDir: unitDir, position: newPosition);
    final moves = [
      (doc, target.doc),
      (solution, target.solution),
      (starter, target.starter),
      (test, target.test),
    ];
    for (final (from, to) in moves) {
      final file = File(from);
      if (file.existsSync()) await file.rename(to);
    }
    return target;
  }
}
