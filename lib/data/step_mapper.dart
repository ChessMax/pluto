import 'package:pluto/data/json.dart';
import 'package:pluto/domain/step.dart';

/// Converts a domain [Step] into Stepik's `step-source` payload.
///
/// Everything Stepik requires but an author never writes — `test_archive`,
/// the execution limits, the grader stub — is contained here rather than in
/// the domain model.
JsonObject stepToDto(Step step, int lessonId, [JsonObject? base]) {
  assert(step.position > 0);

  // Key order matters to callers that merge over `base`: 'lesson' stays last.
  return {
    ...?base,
    if (step.id != null) 'id': step.id,
    'position': step.position,
    'block': _blockToDto(step),
    'lesson': lessonId,
  };
}

JsonObject _blockToDto(Step step) {
  return {
    'name': switch (step) {
      TextStep() => 'text',
      ChoiceStep() => 'choice',
      SortingStep() => 'sorting',
      MatchingStep() => 'matching',
      CodeStep() => 'code',
      FreeAnswerStep() => 'free-answer',
      ParsonsStep() => 'parsons',
    },
    'text': step.renderedText ?? (throw 'Rendered text is expected'),
    if (step is QuizStep && step.feedbackCorrect?.isNotEmpty == true)
      'feedback_correct': step.feedbackCorrect,
    if (step is QuizStep && step.feedbackWrong?.isNotEmpty == true)
      'feedback_wrong': step.feedbackWrong,
    'options': _optionsToDto(step),
    'source': _sourceToDto(step),
  };
}

JsonObject _optionsToDto(Step step) {
  return switch (step) {
    TextStep() => const {},
    MatchingStep() || SortingStep() => const {},
    FreeAnswerStep() => const {},
    ParsonsStep(:final language) => {'language': language ?? ''},
    ChoiceStep(:final isMultipleChoice) => {
      'is_multiple_choice': isMultipleChoice,
    },
    CodeStep(:final samples) => {
      'samples': [
        for (final sample in samples) _testCaseToDto(sample),
      ],
    },
  };
}

JsonObject _sourceToDto(Step step) {
  return switch (step) {
    TextStep() => const {},
    ChoiceStep(
      :final isMultipleChoice,
      :final isAlwaysCorrect,
      :final preserveOrder,
      :final isHtmlEnabled,
      :final options,
    ) =>
      {
        'is_multiple_choice': isMultipleChoice,
        'is_always_correct': isAlwaysCorrect,
        'preserve_order': preserveOrder,
        'is_html_enabled': isHtmlEnabled,
        'options': [
          for (final option in options)
            {
              'text': option.text,
              'feedback': option.feedback,
              'is_correct': option.isCorrect,
            },
        ],
        // TODO: it should be able to manipulate this parameter.
        'sample_size': options.length,
        // required params
        'is_options_feedback': false,
      },
    SortingStep(:final items) => {'options': _sortingItems(items)},
    MatchingStep(:final preserveFirstsOrder, :final pairs) => {
      'preserve_firsts_order': preserveFirstsOrder,
      'pairs': [
        for (final pair in pairs)
          {
            'first': pair.first,
            'second': pair.second,
          },
      ],
    },
    ParsonsStep(:final code, :final language) => {
      'lines': _parsonsLines(code),
      // Stepik's fixed display width for one indent level; not authored.
      'indent': 4,
      'language': language ?? '',
    },
    FreeAnswerStep(
      :final manualScoring,
      :final isAttachmentsEnabled,
      :final isHtmlEnabled,
    ) =>
      {
        'manual_scoring': manualScoring,
        'is_attachments_enabled': isAttachmentsEnabled,
        'is_html_enabled': isHtmlEnabled,
      },
    CodeStep(:final tests, :final samplesCount, :final code) => {
      // TODO: when updating? this overrides?
      // required param
      'test_archive': const <int>[],
      'is_time_limit_scaled': true,
      'is_memory_limit_scaled': true,
      'manual_time_limits': const <int>[],
      'manual_memory_limits': const <int>[],
      'execution_time_limit': 5,
      'execution_memory_limit': 256,
      'code':
          'def generate():\n    return []\n\ndef check(reply, clue):\n    return reply.strip() == clue.strip()',
      // end required param
      'templates_data': _templatesData(code),
      'samples_count': samplesCount,
      'test_cases': [
        for (final test in tests) _testCaseToDto(test),
      ],
    },
  };
}

List<String> _testCaseToDto(TestCase testCase) => [
  testCase.input,
  testCase.output,
];

List<JsonObject> _parsonsLines(String code) {
  final lines = code.split('\n');
  while (lines.isNotEmpty && lines.last.trim().isEmpty) {
    lines.removeLast();
  }

  final indents = [
    for (final line in lines)
      if (line.trim().isNotEmpty) _leadingSpaces(line),
  ];
  final unit = indents.where((i) => i > 0).fold<int>(0, (min, i) {
    return min == 0 || i < min ? i : min;
  });

  return [
    for (final line in lines)
      {
        'text': line.trimLeft(),
        'level': line.trim().isEmpty ? 0 : _level(_leadingSpaces(line), unit),
      },
  ];
}

int _leadingSpaces(String line) {
  var count = 0;
  for (final unit in line.codeUnits) {
    if (unit == 0x20) {
      count++;
    } else if (unit == 0x09) {
      throw 'Parsons code must be indented with spaces, not tabs: `$line`.';
    } else {
      break;
    }
  }
  return count;
}

int _level(int spaces, int unit) {
  if (unit == 0 || spaces == 0) return 0;
  if (spaces % unit != 0) {
    throw 'Parsons line indent of $spaces is not a multiple of the $unit-space '
        'unit; keep nesting regular and avoid wrapped lines.';
  }
  return spaces ~/ unit;
}

/// Stepik encodes per-language editor templates in one string, each template
/// preceded by a `::<lang>` marker line and parsed with `^::\s*(lang)\s*$`
/// (MULTILINE). Only Dart is emitted for now; an empty starter yields an empty
/// template, matching the previous behaviour.
///
/// See `code_templates` in
/// https://github.com/StepicOrg/stepik-plugins/blob/master/stepic_plugins/quizzes/code/__init__.py
String _templatesData(String code) => '::dart\n$code\n';

List<String> _sortingItems(List<String> items) {
  if (items.isEmpty || items.any((item) => item.trim().isEmpty)) {
    throw 'Sorting requires nonempty items in the correct order.';
  }
  if (items.toSet().length != items.length) {
    throw 'Sorting items must be unique; repeated items make the answer ambiguous.';
  }
  return items;
}
