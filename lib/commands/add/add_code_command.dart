import 'package:pluto/commands/add/add_step_command.dart';
import 'package:pluto/data/source_repository.dart';
import 'package:pluto/domain/step.dart';

/// Adds a `code` step and scaffolds its `.dart` siblings — reference solution,
/// student starter and cases file — plus the course-level `_kit.dart` DSL.
class AddCodeCommand extends AddStepCommand {
  @override
  String get name => 'code';

  @override
  String get description =>
      'Adds a code step, scaffolding its solution, starter and test files.';

  @override
  String get defaultText => 'Describe the programming task here.';

  @override
  CodeStep buildStep(String text, int position) => CodeStep(
    id: null,
    position: position,
    text: text,
    code: '',
    tests: const [],
    samples: const [],
    samplesCount: 0,
  );

  @override
  Future<void> onStepAdded({
    required String courseDir,
    required int sectionPosition,
    required int unitPosition,
    required int position,
  }) => const SourceRepository().scaffoldCodeStep(
    courseDir,
    sectionPosition: sectionPosition,
    unitPosition: unitPosition,
    position: position,
  );
}
