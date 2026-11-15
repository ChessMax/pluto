import 'package:pluto/domain/step.dart';
import 'package:pluto/extensions/string_extensions.dart';
import 'package:pluto/md/code_section_parser.dart';
import 'package:pluto/md/front_matter.dart';
import 'package:pluto/md/items_parser.dart';
import 'package:pluto/md/md_document.dart';
import 'package:pluto/md/md_parser.dart';
import 'package:pluto/md/options_parser.dart';
import 'package:pluto/md/pairs_parser.dart';

/// The `step_NN.md` format: front matter, the author's markdown, and — by step
/// type — a `## options` section or `samples`/`tests`/`dart` fences.
///
/// Reading goes through [MdParser] rather than [MdDocument] because a step body
/// is the one body with structure in it; writing goes through [MdDocument] so
/// the front matter an author annotated survives.
class StepFormat {
  const StepFormat();

  /// Keys owned by one step type or another. Every write names all of them, so
  /// changing a step's type does not strand a flag that no longer applies.
  static const _typeFields = <String, Object?>{
    'is_always_correct': FrontMatter.absent,
    'preserve_order': FrontMatter.absent,
    'preserve_firsts_order': FrontMatter.absent,
    'is_html_enabled': FrontMatter.absent,
    'manual_scoring': FrontMatter.absent,
    'is_attachments_enabled': FrontMatter.absent,
  };

  Step read(String source, {required int position}) {
    final md = const MdParser().parse(source);
    final fm = md.frontMatter;

    final id = fm['id'] as int?;
    final label = fm['label'] as String?;

    /// The `## options` section, lifted out of the body so the answers are not
    /// rendered as part of the question.
    final choice = const OptionsParser().parse(md.content.trim());

    /// The `## pairs` section, lifted out the same way for matching steps.
    final matching = const PairsParser().parse(md.content.trim());

    /// The `## code` section, lifted out the same way for Parsons steps.
    final parsons = const CodeSectionParser().parse(md.content.trim());

    return switch (fm['type']) {
      'text' => TextStep(
        id: id,
        position: position,
        text: md.content.trim(),
        label: label,
      ),
      'single_choice' || 'multiple_choice' => ChoiceStep(
        id: id,
        position: position,
        text: choice.content,
        label: label,
        isMultipleChoice: fm['type'] == 'multiple_choice',
        isAlwaysCorrect: _bool(fm, 'is_always_correct', or: false),
        preserveOrder: _bool(fm, 'preserve_order', or: false),
        isHtmlEnabled: _bool(fm, 'is_html_enabled', or: true),
        options: choice.options?.map(_toChoiceOption).toList() ?? const [],
      ),
      // A code step's program, starter and cases live in sibling `.dart` files
      // (`step_NN.dart`, `step_NN_starter.dart`, `step_NN_test.dart`), assembled
      // by `SourceRepository`; the `.md` owns only the prose. Read bare here.
      'code' => CodeStep(
        id: id,
        position: position,
        text: md.content.trim(),
        label: label,
        code: '',
        tests: const [],
        samples: const [],
        samplesCount: 0,
      ),
      'sorting' => _readSorting(md.content.trim(), id, position, label),
      'matching' => MatchingStep(
        id: id,
        position: position,
        text: matching.content,
        label: label,
        preserveFirstsOrder: _bool(fm, 'preserve_firsts_order', or: false),
        pairs: matching.pairs?.map(_toMatchPair).toList() ?? const [],
      ),
      'free_answer' => FreeAnswerStep(
        id: id,
        position: position,
        text: md.content.trim(),
        label: label,
        manualScoring: _bool(fm, 'manual_scoring', or: false),
        isAttachmentsEnabled: _bool(fm, 'is_attachments_enabled', or: false),
        isHtmlEnabled: _bool(fm, 'is_html_enabled', or: true),
      ),
      'parsons' => ParsonsStep(
        id: id,
        position: position,
        text: parsons.content,
        label: label,
        code: parsons.code ?? '',
        language: parsons.language,
      ),
      _ => throw 'Unexpected step source type: ${fm['type']}',
    };
  }

  String write(Step step, {MdDocument base = MdDocument.empty}) {
    final label = step.label;

    return base.write({
      'id': step.id,
      'label': label == null || label.isEmpty ? FrontMatter.absent : label,
      'type': switch (step) {
        TextStep() => 'text',
        CodeStep() => 'code',
        ChoiceStep(:final isMultipleChoice) =>
          isMultipleChoice ? 'multiple_choice' : 'single_choice',
        SortingStep() => 'sorting',
        MatchingStep() => 'matching',
        FreeAnswerStep() => 'free_answer',
        ParsonsStep() => 'parsons',
      },
      ..._typeFields,
      ...switch (step) {
        TextStep() ||
        CodeStep() ||
        ParsonsStep() ||
        SortingStep() => const <String, Object?>{},
        ChoiceStep() => {
          'is_always_correct': step.isAlwaysCorrect,
          'preserve_order': step.preserveOrder,
          'is_html_enabled': step.isHtmlEnabled,
        },
        MatchingStep() => {
          'preserve_firsts_order': step.preserveFirstsOrder,
        },
        FreeAnswerStep() => {
          'manual_scoring': step.manualScoring,
          'is_attachments_enabled': step.isAttachmentsEnabled,
          'is_html_enabled': step.isHtmlEnabled,
        },
      },
    }, body: _writeBody(step));
  }

  /// The body: a blank line after the front matter, the author's markdown, then
  /// whatever the step type appends. Each part ends in a newline, so a step with
  /// no text at all does not open with a run of blank lines.
  String _writeBody(Step step) {
    final sb = StringBuffer('\n');
    if (step.text.isNotEmpty) sb.writeln(step.text);

    switch (step) {
      case TextStep():
      case FreeAnswerStep():
      // A code step's `.dart` siblings hold its program and cases; the `.md`
      // body is prose only.
      case CodeStep():
        break;
      case ParsonsStep(:final code, :final language):
        sb.writeln();
        sb.writeln('## code');
        sb.writeln();
        sb.writeln('```${language ?? ''}');
        for (final line in code.splitByLines()) {
          sb.writeln(line);
        }
        sb.writeln('```');
      case SortingStep(:final items):
        sb.writeln('\n## items\n');
        for (final item in items) {
          sb.writeln('- $item');
        }
      case MatchingStep(:final pairs):
        sb.writeln();
        sb.writeln('## pairs');
        sb.writeln();
        for (final pair in pairs) {
          final first = _escapePair(pair.first);
          final second = _escapePair(pair.second);
          final left = first.isEmpty ? '-' : '- $first';
          sb.writeln(second.isEmpty ? '$left =' : '$left = $second');
        }
      case ChoiceStep(:final options):
        sb.writeln();
        sb.writeln('## options');
        sb.writeln();
        for (final option in options) {
          final lines = option.text.splitByLines();
          sb.writeln(
            '- [${option.isCorrect ? 'x' : ' '}] ${lines.firstOrNull ?? ''}',
          );
          // Continuation lines carry the two-space indent that keeps them part
          // of the item; blank lines stay blank so trailing whitespace is not
          // written into the file.
          for (final line in lines.skip(1)) {
            sb.writeln(line.isEmpty ? '' : '  $line');
          }
          for (final line in option.feedback.splitByLines()) {
            sb.writeln('  > $line');
          }
        }
    }

    return sb.toString();
  }

  static SortingStep _readSorting(
    String source,
    int? id,
    int position,
    String? label,
  ) {
    final (text, items) = const ItemsParser().parse(source);
    return SortingStep(
      id: id,
      position: position,
      text: text,
      label: label,
      items: items,
    );
  }

  static ChoiceOption _toChoiceOption(MdOption option) => ChoiceOption(
    text: option.text,
    feedback: option.feedback,
    isCorrect: option.isCorrect,
  );

  static MatchPair _toMatchPair(MdPair pair) =>
      MatchPair(first: pair.first, second: pair.second);

  /// Escapes a ` = ` that would otherwise read as the pair separator, so a
  /// pair whose text contains an equals sign round-trips. Mirrors the `\=`
  /// unescaping in [PairsParser].
  static final _separatorRegExp = RegExp(r'(?<=[ \t])=');

  static String _escapePair(String value) =>
      value.replaceAll(_separatorRegExp, r'\=');

  static bool _bool(dynamic frontMatter, String key, {required bool or}) {
    return switch (frontMatter[key]) {
      true => true,
      false => false,
      null => or,
      final value => throw 'Unexpected step source $key value: $value',
    };
  }
}
