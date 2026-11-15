import 'package:args/command_runner.dart';
import 'package:pluto/commands/add/add_sorting_command.dart';
import 'package:pluto/commands/add/add_choice_command.dart';
import 'package:pluto/commands/add/add_code_command.dart';
import 'package:pluto/commands/add/add_free_answer_command.dart';
import 'package:pluto/commands/add/add_matching_command.dart';
import 'package:pluto/commands/add/add_parsons_command.dart';
import 'package:pluto/commands/add/add_section_command.dart';
import 'package:pluto/commands/add/add_text_step_command.dart';
import 'package:pluto/commands/add/add_unit_command.dart';

class AddCommand extends Command<void> {
  @override
  String get name => 'add';

  @override
  String get description =>
      'Adds new lesson, steps, sections to the existing course.';

  AddCommand() {
    addSubcommand(AddSectionCommand());
    addSubcommand(AddUnitCommand());
    addSubcommand(AddTextStepCommand());
    addSubcommand(AddCodeCommand());
    addSubcommand(AddFreeAnswerCommand());
    addSubcommand(AddSingleChoiceCommand());
    addSubcommand(AddMultipleChoiceCommand());
    addSubcommand(AddMatchingCommand());
    addSubcommand(AddSortingCommand());
    addSubcommand(AddParsonsCommand());
  }
}
