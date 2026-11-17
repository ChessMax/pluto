import 'package:args/command_runner.dart';
import 'package:pluto/commands/swap/swap_step_command.dart';

/// Reorders existing content within a course.
class SwapCommand extends Command<void> {
  @override
  String get name => 'swap';

  @override
  String get description => 'Swaps existing content within the course.';

  SwapCommand() {
    addSubcommand(SwapStepCommand());
  }
}
