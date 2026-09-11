import 'package:pluto/commands/add/add_step_command.dart';
import 'package:pluto/domain/step.dart';

class AddParsonsCommand extends AddStepCommand {
  @override
  String get name => 'parsons';

  @override
  String get description =>
      'Adds a Parsons (arrange the code lines) quiz step to a lesson.';

  @override
  ParsonsStep buildStep(String text, int position) => ParsonsStep(
    id: null,
    position: position,
    text: text,
    language: 'dart',
    code: "void main() {\n  print('Hello, World!');\n}",
  );
}
