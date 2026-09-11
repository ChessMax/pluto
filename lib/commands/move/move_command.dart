import 'package:args/command_runner.dart';
import 'package:pluto/commands/move/move_step_command.dart';

/// Reorders existing content within a course.
class MoveCommand extends Command<void> {
  @override
  String get name => 'move';

  @override
  String get description => 'Moves existing content within the course.';

  MoveCommand() {
    addSubcommand(MoveStepCommand());
  }
}
