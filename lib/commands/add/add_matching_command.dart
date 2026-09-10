import 'package:args/args.dart';
import 'package:pluto/commands/add/add_step_command.dart';
import 'package:pluto/domain/step.dart';

class AddMatchingCommand extends AddStepCommand {
  @override
  String get name => 'matching';

  @override
  String get description => 'Adds a matching (pairs) quiz step to a lesson.';

  @override
  void registerExtraArgs(ArgParser parser) {
    parser.addFlag(
      'preserve-firsts-order',
      help:
          'Keep the left column in the authored order (Stepik shuffles it '
          'by default).',
      defaultsTo: false,
    );
  }

  List<MatchPair> _templatePairs() {
    return const [
      MatchPair(first: 'First 1', second: 'Second 1'),
      MatchPair(first: 'First 2', second: 'Second 2'),
      MatchPair(first: 'First 3', second: 'Second 3'),
    ];
  }

  @override
  MatchingStep buildStep(String text, int position) {
    final preserveFirstsOrder =
        argResults?.flag('preserve-firsts-order') ?? false;
    return MatchingStep(
      id: null,
      position: position,
      text: text,
      preserveFirstsOrder: preserveFirstsOrder,
      pairs: _templatePairs(),
    );
  }
}
