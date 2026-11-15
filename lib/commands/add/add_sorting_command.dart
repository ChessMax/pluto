import 'package:pluto/commands/add/add_step_command.dart';
import 'package:pluto/domain/step.dart';

class AddSortingCommand extends AddStepCommand {
  @override
  String get name => 'sorting';

  @override
  String get description =>
      'Adds a sorting (order the items) quiz step to a lesson.';

  @override
  SortingStep buildStep(String text, int position) => SortingStep(
    id: null,
    position: position,
    text: text,
    items: const ['First item', 'Second item', 'Third item'],
  );
}
